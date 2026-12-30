import {
  Injectable,
  NotFoundException,
  BadRequestException,
  ConflictException,
  OnModuleInit,
  Logger,
} from '@nestjs/common';
import { Cron } from '@nestjs/schedule';
import { Prisma } from '@prisma/client';
import { PrismaService } from '../../prisma/prisma.service';
import { AuditLogService } from '../../common/audit/audit-log.service';
import { NotificationsService } from '../notifications/notifications.service';
import { RequestChangeDto } from './dto/request-change.dto';
import { AdminSubscriptionQueryDto } from './dto/admin-subscription-query.dto';
import { RejectPaymentDto } from './dto/reject-payment.dto';
import { ChangePlanDto } from './dto/change-plan.dto';
import { ExtendSubscriptionDto } from './dto/extend-subscription.dto';
import { SetDiscountDto } from './dto/set-discount.dto';
import { AdminManualPaymentDto } from './dto/admin-manual-payment.dto';
import * as Sentry from '@sentry/nestjs';
import { paymentDetails } from './payment-details';
import { PLAN_FEATURE_FLAGS, discountedPrice, toPlanView } from './plan-view';

const PLAN_HIERARCHY: Record<string, number> = {
  START: 1,
  BUSINESS: 2,
  PREMIUM: 3,
};

@Injectable()
export class SubscriptionsService implements OnModuleInit {
  private readonly logger = new Logger(SubscriptionsService.name);

  constructor(
    private prisma: PrismaService,
    private notificationsService: NotificationsService,
    private audit: AuditLogService,
  ) {}

  // ─── Seed plan configs on startup ───────────────────────────────────────────

  async onModuleInit() {
    await this.seedPlanConfigs();
  }

  private async seedPlanConfigs() {
    const plans = [
      {
        // hasBatchProfitability deliberately omitted (not `false`) — same
        // reasoning as hasEcommerceIntegration below: forcing it explicitly
        // would make the self-heal below clobber an admin's manual
        // override of this flag on START via the plan-config editor.
        // hasEcommerceIntegration deliberately omitted (not `false`) — see
        // the update: clause below.
        plan: 'START' as const,
        price: 200,
        maxProducts: 500,
        maxStaff: 2,
        maxDiscounts: 0,
        hasReportsAll: false,
        hasExport: false,
        hasTelegram: false,
        hasAllPush: false,
        hasDelivery: false,
        hasInventory: false,
        hasZakat: false,
        hasInvestments: false,
      },
      {
        // hasEcommerceIntegration deliberately omitted (not `false`) — see
        // the update: clause below.
        plan: 'BUSINESS' as const,
        price: 400,
        maxProducts: 2000,
        maxStaff: 10,
        maxDiscounts: 5,
        hasReportsAll: true,
        hasExport: false,
        hasTelegram: true,
        hasAllPush: true,
        hasDelivery: true,
        hasInventory: true,
        hasZakat: true,
        hasInvestments: true,
        hasLoyalty: true,
        hasBatchProfitability: true,
      },
      {
        plan: 'PREMIUM' as const,
        price: 600,
        maxProducts: -1,
        maxStaff: -1,
        maxDiscounts: -1,
        hasReportsAll: true,
        hasExport: true,
        hasTelegram: true,
        hasAllPush: true,
        hasDelivery: true,
        hasInventory: true,
        hasZakat: true,
        hasInvestments: true,
        hasLoyalty: true,
        hasBatchProfitability: true,
        hasEcommerceIntegration: true,
      },
    ];

    // update: {} previously meant existing rows in a running DB never
    // picked up newly-added flags; patch the field explicitly so
    // existing rows self-heal on next server boot.
    //
    // hasEcommerceIntegration is only set on the PREMIUM literal above
    // (omitted, not `false`, on START/BUSINESS), and hasBatchProfitability
    // is only set as `true` on BUSINESS/PREMIUM (omitted on START) — so
    // both resolve to `undefined` for the plans where forcing a write
    // isn't needed to fix a missing "should be true" default. Prisma
    // treats `undefined` as "field not provided" and skips the write,
    // so this self-heal can correct a plan missing its true value but
    // can never clobber an admin's manual override toward `false` on
    // START via the plan-config editor.
    //
    // hasZakat/hasInvestments/hasLoyalty are NOT listed here at all —
    // unlike hasEcommerceIntegration, all three already have their own
    // one-time backfill migrations from when their columns were added
    // (20260516000000_g2_zakat_tier_flag, 20260516160000_investments_hardening,
    // 20260706000001_loyalty_plan_flags), so there's no live data gap
    // for them to self-heal. This update: block is an ad-hoc list of
    // fields that specifically needed this treatment, not a general
    // policy — don't add a new flag here without checking whether it
    // actually has the same gap first.
    //
    // That reasoning holds only because each of the three is ALSO set on the
    // plan literals above, so a fresh database gets it right at create time
    // and the migration covers rows that predate the column. hasLoyalty was
    // set in neither until 2026-10: its backfill UPDATE matches zero rows on
    // an empty table, the create literal omitted it so Prisma's
    // @default(false) won, and nothing revisited it — leaving BUSINESS and
    // PREMIUM permanently without loyalty on any fresh CI, staging or
    // restored environment. Invisible until the flag began reaching the app.
    // A backfill migration is not a substitute for the literal; it is the
    // other half of it.
    for (const config of plans) {
      const update = {
        hasBatchProfitability: config.hasBatchProfitability,
        hasEcommerceIntegration: config.hasEcommerceIntegration,
      };
      try {
        await this.prisma.subscriptionPlanConfig.upsert({
          where: { plan: config.plan },
          create: config,
          update,
        });
      } catch (err) {
        // Multiple app instances can run this hook concurrently against
        // the same database (e.g. each e2e test file boots its own full
        // AppModule against a shared test DB) — two upserts for the same
        // `plan` can race between their existence check and insert, and
        // the loser hits the unique constraint on `plan` instead of
        // taking the update path. Treat that specific case as "someone
        // else just created this row" and fall back to a plain update so
        // the self-heal above still applies rather than crashing boot.
        if (
          err instanceof Prisma.PrismaClientKnownRequestError &&
          err.code === 'P2002'
        ) {
          await this.prisma.subscriptionPlanConfig.update({
            where: { plan: config.plan },
            data: update,
          });
        } else {
          throw err;
        }
      }
    }

    this.logger.log('Subscription plan configs seeded');
  }

  // ─── Public (user) endpoints ─────────────────────────────────────────────────

  async getPlans() {
    return this.prisma.subscriptionPlanConfig.findMany({
      orderBy: { price: 'asc' },
    });
  }

  async getSubscription(storeId: string) {
    const subscription = await this.prisma.subscription.findUnique({
      where: { storeId },
      include: { store: { select: { name: true } } },
    });

    if (!subscription) {
      throw new NotFoundException('Subscription not found for this store');
    }

    const configs = await this.prisma.subscriptionPlanConfig.findMany({
      orderBy: { price: 'asc' },
    });
    const planConfig =
      configs.find((c) => c.plan === subscription.plan) ?? null;

    // adminDiscount is a Prisma Decimal, not a number — toPlanView /
    // discountedPrice take number | null | undefined.
    const discount = subscription.adminDiscount
      ? Number(subscription.adminDiscount)
      : null;

    // Every plan, priced for THIS merchant. The app renders its cards from
    // this: it used to hardcode 49/149/299 in translation strings while the
    // config charged 200/400/600, so tapping a card reading 49 created a
    // payment for 200.
    const availablePlans = configs.map((c) => toPlanView(c, discount));

    const currentView = planConfig ? toPlanView(planConfig, discount) : null;

    // `features` and `limits` keep their names — the app reads them — but are
    // derived rather than typed out. `features` grows from seven keys to
    // eleven; adding keys cannot break a reader, and the four that were
    // missing are the whole defect.
    const features = currentView ? currentView.features : undefined;
    const limits = currentView
      ? {
          maxProducts: currentView.maxProducts,
          maxStaff: currentView.maxStaff,
          maxDiscounts: currentView.maxDiscounts,
        }
      : undefined;

    return {
      ...subscription,
      planConfig,
      features,
      limits,
      availablePlans,
      calculatedPrice: currentView ? currentView.price : 0,
      paymentDetails: paymentDetails(),
    };
  }

  async requestChange(storeId: string, dto: RequestChangeDto) {
    const subscription = await this.prisma.subscription.findUnique({
      where: { storeId },
    });

    if (!subscription) {
      throw new NotFoundException('Subscription not found');
    }

    const planConfig = await this.prisma.subscriptionPlanConfig.findUnique({
      where: { plan: dto.plan as any },
    });

    if (!planConfig) {
      throw new BadRequestException('Invalid plan');
    }

    // One pending request at a time. Nothing used to stop a second, and
    // adminApprovePayment has no cross-payment guard either, so an admin
    // working the queue approved both and the subscription gained two periods
    // for one payment's money. A double submit is the ordinary way this
    // happened: the receipt flow reported failure after creating the request
    // until the branch two steps below this one fixed it.
    const existingPending = await this.prisma.payment.findFirst({
      where: { subscriptionId: subscription.id, status: 'PENDING' },
      orderBy: { createdAt: 'desc' },
    });
    if (existingPending) {
      throw new ConflictException(
        'A payment request is already awaiting review',
      );
    }

    // Same helper the card's price came from, so the merchant is charged the
    // number they were shown. These were two separate expressions with
    // different rounding.
    const amount = discountedPrice(
      Number(planConfig.price),
      subscription.adminDiscount ? Number(subscription.adminDiscount) : null,
    );

    try {
      const payment = await this.prisma.payment.create({
        data: {
          subscriptionId: subscription.id,
          amount,
          currency: 'TJS',
          method: dto.paymentMethod as any,
          status: 'PENDING',
          note: `Plan change request to ${dto.plan}`,
          // The note stays as prose; THIS is the data. Reading the plan back
          // out of the note with a regex is what made a manual payment
          // silently fail to change anything.
          requestedPlan: dto.plan as any,
        },
      });

      return payment;
    } catch (err) {
      // The findFirst check above is check-then-act: it stops the ordinary
      // sequential double-submit with a good message, but two callers that
      // both pass it before either inserts both reach this create — and the
      // partial unique index (payments_one_pending_per_subscription_idx)
      // is what actually stops the second insert, surfacing here as P2002.
      // Give the racing caller the same answer the sequential one gets
      // instead of letting a raw constraint violation escape.
      if (
        err instanceof Prisma.PrismaClientKnownRequestError &&
        err.code === 'P2002'
      ) {
        throw new ConflictException(
          'A payment request is already awaiting review',
        );
      }
      throw err;
    }
  }

  async uploadReceipt(storeId: string, paymentId: string, filePath: string) {
    const subscription = await this.prisma.subscription.findUnique({
      where: { storeId },
    });

    if (!subscription) {
      throw new NotFoundException('Subscription not found');
    }

    const payment = await this.prisma.payment.findFirst({
      where: { id: paymentId, subscriptionId: subscription.id },
    });

    if (!payment) {
      throw new NotFoundException('Payment not found');
    }

    return this.prisma.payment.update({
      where: { id: paymentId },
      data: { receiptImage: filePath },
    });
  }

  /**
   * The stored path of a payment's receipt, for the store that owns it.
   *
   * The ownership check is the point. These are merchants' payment documents
   * and the filenames are a timestamp plus a random number — obscurity, not
   * access control — so the route must prove the caller owns the payment
   * rather than trusting that an id is hard to guess.
   *
   * Mirrors uploadReceipt's check exactly: same subscription lookup, same
   * findFirst scoped by subscriptionId. A payment from another store is "not
   * found", not "forbidden" — a 403 would confirm the id exists.
   */
  async getReceiptPath(storeId: string, paymentId: string): Promise<string> {
    const subscription = await this.prisma.subscription.findUnique({
      where: { storeId },
    });
    if (!subscription) {
      throw new NotFoundException('Subscription not found');
    }

    const payment = await this.prisma.payment.findFirst({
      where: { id: paymentId, subscriptionId: subscription.id },
    });
    if (!payment?.receiptImage) {
      throw new NotFoundException('Receipt not found');
    }

    return payment.receiptImage;
  }

  async getPaymentHistory(storeId: string) {
    const subscription = await this.prisma.subscription.findUnique({
      where: { storeId },
    });

    if (!subscription) {
      throw new NotFoundException('Subscription not found');
    }

    return this.prisma.payment.findMany({
      where: { subscriptionId: subscription.id },
      orderBy: { createdAt: 'desc' },
    });
  }

  // ─── Admin endpoints ──────────────────────────────────────────────────────────

  async adminGetAll(query: AdminSubscriptionQueryDto) {
    const where: any = {};

    if (query.status) {
      where.status = query.status;
    }

    if (query.plan) {
      where.plan = query.plan;
    }

    if (query.search) {
      where.store = {
        name: { contains: query.search, mode: 'insensitive' },
      };
    }

    return this.prisma.subscription.findMany({
      where,
      include: {
        store: { select: { id: true, name: true } },
        payments: { orderBy: { createdAt: 'desc' }, take: 1 },
      },
      orderBy: { createdAt: 'desc' },
    });
  }

  async adminGetPendingPayments() {
    return this.prisma.payment.findMany({
      where: { status: 'PENDING' },
      include: {
        subscription: {
          include: { store: { select: { id: true, name: true } } },
        },
      },
      orderBy: { createdAt: 'asc' },
    });
  }

  /**
   * Locks one subscription row for the rest of the transaction and returns
   * it as it stands under that lock.
   *
   * Every path that moves currentPeriodEnd (approval, manual payment,
   * extend) must take this before reading the end date. They compute the
   * new end from the old one, so two of them running at once without a
   * shared lock both read the same value, and the one that writes second
   * silently erases the other's days. The lock only works if every writer
   * takes it: one path that skips it reopens the race for all of them.
   */
  private async lockSubscription(
    tx: Prisma.TransactionClient,
    subscriptionId: string,
  ) {
    await tx.$queryRaw`SELECT id FROM subscriptions WHERE id = ${subscriptionId} FOR UPDATE`;
    return tx.subscription.findUniqueOrThrow({ where: { id: subscriptionId } });
  }

  async adminApprovePayment(
    subscriptionId: string,
    paymentId: string,
    reviewedBy: string,
  ) {
    Sentry.addBreadcrumb({
      category: 'subscriptions',
      message: 'subscription.approve',
      data: { subId: subscriptionId, payId: paymentId, approvedBy: reviewedBy },
    });

    const subscription = await this.prisma.subscription.findUnique({
      where: { id: subscriptionId },
      include: { payments: { where: { id: paymentId } } },
    });

    if (!subscription) {
      throw new NotFoundException('Subscription not found');
    }

    const payment = subscription.payments[0];
    if (!payment) {
      throw new NotFoundException('Payment not found');
    }

    if (payment.status === 'APPROVED') {
      return { payment, subscription };
    }

    if (payment.status === 'REJECTED') {
      throw new BadRequestException(
        'Cannot approve a payment that was previously rejected',
      );
    }

    const now = new Date();

    // Everything below runs in one interactive transaction, and the checks
    // above are only for the better message in the ordinary case. They read
    // outside any lock, so two simultaneous approvals of the same payment
    // both used to pass them, and both extended the period and notified the
    // owner. Three things close that:
    //   1. the subscription row is locked first, so its period is computed
    //      from a value no other transaction can be changing;
    //   2. the subscription is re-read under that lock;
    //   3. the payment is claimed conditionally (status still PENDING), and
    //      the loser of the race gets a ConflictException, not a success.
    const { updatedPayment, updatedSubscription, newPlan, newPeriodEnd } =
      await this.prisma.$transaction(async (tx) => {
        const current = await this.lockSubscription(tx, subscriptionId);

        const claimed = await tx.payment.updateMany({
          where: { id: paymentId, subscriptionId, status: 'PENDING' },
          data: { status: 'APPROVED', reviewedAt: now, reviewedBy },
        });
        if (claimed.count !== 1) {
          throw new ConflictException('This payment has already been resolved');
        }

        // From the column, not from the note. The regex this replaces silently
        // left the plan unchanged whenever it failed to match — which it does
        // for every manual payment, since the admin writes that note freely.
        // A null requestedPlan means extend the period and leave the plan alone.
        const plan = payment.requestedPlan ?? current.plan;

        // Extend from currentPeriodEnd if still in future, else from now
        const base =
          current.currentPeriodEnd > now ? current.currentPeriodEnd : now;
        const periodEnd = new Date(base);
        // Plans are sold monthly. adminCreateManualPayment takes periodDays
        // from the admin instead, deliberately — that path exists for
        // non-standard grants, and the difference between the two is
        // intentional, not a bug.
        const planPeriodDays = 30;
        periodEnd.setDate(periodEnd.getDate() + planPeriodDays);

        const sub = await tx.subscription.update({
          where: { id: subscriptionId },
          data: {
            status: 'ACTIVE',
            plan,
            currentPeriodEnd: periodEnd,
            currentPeriodStart: now,
          },
        });

        // Unreachable since the one-pending-payment index, kept as a
        // backstop: if a second PENDING row ever exists, it must not stay
        // approvable after this one wins.
        await tx.payment.updateMany({
          where: {
            subscriptionId,
            status: 'PENDING',
            id: { not: paymentId },
          },
          data: {
            status: 'REJECTED',
            reviewedAt: now,
            reviewedBy,
            rejectionReason: `Superseded by approved payment ${paymentId}`,
          },
        });

        const pay = await tx.payment.findUniqueOrThrow({
          where: { id: paymentId },
        });

        return {
          updatedPayment: pay,
          updatedSubscription: sub,
          newPlan: plan,
          newPeriodEnd: periodEnd,
        };
      });

    // Notify store owner
    const store = await this.prisma.store.findUnique({
      where: { id: updatedSubscription.storeId },
      select: { ownerId: true, name: true },
    });

    if (store) {
      await this.notificationsService.sendPush(
        store.ownerId,
        'Подписка активирована',
        `Ваш платёж подтверждён. Подписка ${newPlan} активна до ${newPeriodEnd.toLocaleDateString('ru-RU')}.`,
        'SUBSCRIPTION_APPROVED',
        updatedSubscription.storeId,
      );
    }

    // Deferred #2: audit subscription approval.
    void this.audit.record(
      reviewedBy,
      'subscription.approve',
      'subscription',
      updatedSubscription.id,
      {
        paymentId: updatedPayment.id,
        plan: updatedSubscription.plan,
        newPeriodEnd: updatedSubscription.currentPeriodEnd,
      },
    );

    return { payment: updatedPayment, subscription: updatedSubscription };
  }

  async adminCreateManualPayment(
    subscriptionId: string,
    dto: AdminManualPaymentDto,
    reviewedBy: string,
  ) {
    Sentry.addBreadcrumb({
      category: 'subscriptions',
      message: 'subscription.manual-payment',
      data: { subId: subscriptionId, recordedBy: reviewedBy },
    });

    const subscription = await this.prisma.subscription.findUnique({
      where: { id: subscriptionId },
    });

    if (!subscription) {
      throw new NotFoundException('Subscription not found');
    }

    const now = new Date();

    const { payment, updatedSubscription, newPeriodEnd } =
      await this.prisma.$transaction(async (tx) => {
        const current = await this.lockSubscription(tx, subscriptionId);

        // Extend from currentPeriodEnd if still in future, else from now
        const base =
          current.currentPeriodEnd > now ? current.currentPeriodEnd : now;
        const periodEnd = new Date(base);
        periodEnd.setDate(periodEnd.getDate() + dto.periodDays);

        const pay = await tx.payment.create({
          data: {
            subscriptionId,
            amount: dto.amount,
            currency: 'TJS',
            method: dto.method,
            status: 'APPROVED',
            note: dto.notes,
            reviewedAt: now,
            reviewedBy,
          },
        });
        const sub = await tx.subscription.update({
          where: { id: subscriptionId },
          data: {
            status: 'ACTIVE',
            currentPeriodEnd: periodEnd,
            currentPeriodStart: now,
          },
        });
        return {
          payment: pay,
          updatedSubscription: sub,
          newPeriodEnd: periodEnd,
        };
      });

    // Notify store owner
    const store = await this.prisma.store.findUnique({
      where: { id: updatedSubscription.storeId },
      select: { ownerId: true, name: true },
    });

    if (store) {
      await this.notificationsService.sendPush(
        store.ownerId,
        'Подписка продлена',
        `Платёж внесён администратором. Подписка активна до ${newPeriodEnd.toLocaleDateString('ru-RU')}.`,
        'SUBSCRIPTION_MANUAL_PAYMENT',
        updatedSubscription.storeId,
      );
    }

    void this.audit.record(
      reviewedBy,
      'subscription.manual-payment',
      'subscription',
      updatedSubscription.id,
      {
        paymentId: payment.id,
        amount: dto.amount,
        periodDays: dto.periodDays,
      },
    );

    return { payment, subscription: updatedSubscription };
  }

  async adminRejectPayment(
    subscriptionId: string,
    paymentId: string,
    dto: RejectPaymentDto,
    reviewedBy: string,
  ) {
    Sentry.addBreadcrumb({
      category: 'subscriptions',
      message: 'subscription.reject',
      data: { subId: subscriptionId, payId: paymentId, rejectedBy: reviewedBy },
    });

    const subscription = await this.prisma.subscription.findUnique({
      where: { id: subscriptionId },
      include: { payments: { where: { id: paymentId } } },
    });

    if (!subscription) {
      throw new NotFoundException('Subscription not found');
    }

    if (!subscription.payments[0]) {
      throw new NotFoundException('Payment not found');
    }

    const now = new Date();

    // Only a PENDING payment can be rejected. This used to write REJECTED
    // over whatever it found, so an approved payment, whose period had
    // already been extended, could be flipped, and the owner told their
    // money was refused. Conditional, like the claim in adminApprovePayment,
    // so it also loses cleanly to an approval racing it.
    const claimed = await this.prisma.payment.updateMany({
      where: { id: paymentId, subscriptionId, status: 'PENDING' },
      data: {
        status: 'REJECTED',
        // F2.5: write the rejection reason to its own column so the
        // original `note` (e.g. "Plan change request to BUSINESS")
        // survives in the audit trail.
        rejectionReason: dto.reason,
        reviewedAt: now,
        reviewedBy,
      },
    });
    if (claimed.count !== 1) {
      throw new ConflictException('This payment has already been resolved');
    }
    const updatedPayment = await this.prisma.payment.findUniqueOrThrow({
      where: { id: paymentId },
    });

    // Notify store owner
    const store = await this.prisma.store.findUnique({
      where: { id: subscription.storeId },
      select: { ownerId: true },
    });

    if (store) {
      await this.notificationsService.sendPush(
        store.ownerId,
        'Платёж отклонён',
        `Ваш платёж был отклонён. Причина: ${dto.reason}`,
        'SUBSCRIPTION_REJECTED',
        subscription.storeId,
      );
    }

    // Deferred #2: audit subscription rejection.
    void this.audit.record(
      reviewedBy,
      'subscription.reject',
      'subscription_payment',
      paymentId,
      { subscriptionId, reason: dto.reason },
    );

    return updatedPayment;
  }

  async adminExtend(
    subscriptionId: string,
    dto: ExtendSubscriptionDto,
    adminUserId: string,
  ) {
    const subscription = await this.prisma.subscription.findUnique({
      where: { id: subscriptionId },
    });

    if (!subscription) {
      throw new NotFoundException('Subscription not found');
    }

    const { updated, newEnd } = await this.prisma.$transaction(async (tx) => {
      const current = await this.lockSubscription(tx, subscriptionId);
      const end = new Date(current.currentPeriodEnd);
      end.setDate(end.getDate() + dto.days);
      const sub = await tx.subscription.update({
        where: { id: subscriptionId },
        data: { currentPeriodEnd: end },
      });
      return { updated: sub, newEnd: end };
    });

    void this.audit.record(
      adminUserId,
      'subscription.extend',
      'subscription',
      subscriptionId,
      { days: dto.days, newPeriodEnd: newEnd },
    );

    return updated;
  }

  async adminChangePlan(
    subscriptionId: string,
    dto: ChangePlanDto,
    adminUserId: string,
  ) {
    const subscription = await this.prisma.subscription.findUnique({
      where: { id: subscriptionId },
    });

    if (!subscription) {
      throw new NotFoundException('Subscription not found');
    }

    const updated = await this.prisma.subscription.update({
      where: { id: subscriptionId },
      data: { plan: dto.plan as any },
    });

    // Deferred #2: audit plan changes — both upgrades (revenue
    // implication) and downgrades (which silently lose access to
    // premium features under the F.2 fixed guard).
    void this.audit.record(
      adminUserId,
      'subscription.plan_change',
      'subscription',
      subscriptionId,
      { from: subscription.plan, to: dto.plan },
    );

    return updated;
  }

  async adminSetDiscount(subscriptionId: string, dto: SetDiscountDto) {
    const subscription = await this.prisma.subscription.findUnique({
      where: { id: subscriptionId },
    });

    if (!subscription) {
      throw new NotFoundException('Subscription not found');
    }

    return this.prisma.subscription.update({
      where: { id: subscriptionId },
      data: {
        adminDiscount: dto.percent === 0 ? null : dto.percent,
      },
    });
  }

  async adminCancel(subscriptionId: string) {
    const subscription = await this.prisma.subscription.findUnique({
      where: { id: subscriptionId },
    });

    if (!subscription) {
      throw new NotFoundException('Subscription not found');
    }

    return this.prisma.subscription.update({
      where: { id: subscriptionId },
      data: { status: 'CANCELLED' },
    });
  }

  // ─── Cron jobs ────────────────────────────────────────────────────────────────

  @Cron('0 0 * * *')
  async checkExpiredSubscriptions() {
    const now = new Date();
    this.logger.log('Running checkExpiredSubscriptions cron');

    const expired = await this.prisma.subscription.findMany({
      where: {
        status: { in: ['ACTIVE', 'TRIAL'] },
        currentPeriodEnd: { lt: now },
      },
      include: {
        store: { select: { ownerId: true, id: true, name: true } },
      },
    });

    if (expired.length > 0) {
      // D.4: was N+1 (one update per expired sub). Single updateMany
      // batches the status flip. The push notifications still fire
      // per-subscription because each owner gets their own message.
      await this.prisma.subscription.updateMany({
        where: { id: { in: expired.map((s) => s.id) } },
        data: { status: 'EXPIRED' },
      });

      for (const sub of expired) {
        await this.notificationsService.sendPush(
          sub.store.ownerId,
          'Подписка истекла',
          `Ваша подписка для магазина "${sub.store.name}" истекла. Обновите подписку для продолжения работы.`,
          'SUBSCRIPTION_EXPIRED',
          sub.store.id,
        );
        this.logger.log(`Subscription ${sub.id} marked as EXPIRED`);
      }
    }
  }

  @Cron('0 9 * * *')
  async sendExpiryReminders() {
    const now = new Date();
    const in3Days = new Date(now);
    in3Days.setDate(in3Days.getDate() + 3);

    this.logger.log('Running sendExpiryReminders cron');

    const expiringSoon = await this.prisma.subscription.findMany({
      where: {
        status: 'ACTIVE',
        currentPeriodEnd: {
          gte: now,
          lte: in3Days,
        },
      },
      include: {
        store: { select: { ownerId: true, id: true, name: true } },
      },
    });

    for (const sub of expiringSoon) {
      const msLeft = sub.currentPeriodEnd.getTime() - now.getTime();
      const daysLeft = Math.ceil(msLeft / (1000 * 60 * 60 * 24));

      await this.notificationsService.sendPush(
        sub.store.ownerId,
        'Подписка заканчивается',
        `Подписка заканчивается через ${daysLeft} дн. Продлите её, чтобы не потерять доступ.`,
        'SUBSCRIPTION_EXPIRY_REMINDER',
        sub.store.id,
      );

      this.logger.log(
        `Expiry reminder sent for subscription ${sub.id} (${daysLeft} days left)`,
      );
    }
  }
}
