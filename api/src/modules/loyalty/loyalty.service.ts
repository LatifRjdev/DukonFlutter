import { Injectable, Logger } from '@nestjs/common';
import { Cron } from '@nestjs/schedule';
import { Prisma } from '@prisma/client';
import { PrismaService } from '../../prisma/prisma.service';
import { TelegramService } from '../telegram/telegram.service';
import { NotificationsService } from '../notifications/notifications.service';
import { UpdateLoyaltySettingsDto } from './dto/update-loyalty-settings.dto';

export function isBirthday(birthday: Date): boolean {
  const today = new Date();
  return (
    birthday.getUTCMonth() === today.getUTCMonth() &&
    birthday.getUTCDate() === today.getUTCDate()
  );
}

export function addDays(date: Date, days: number): Date {
  const d = new Date(date);
  d.setUTCDate(d.getUTCDate() + days);
  return d;
}

/**
 * What `points` take off `payable`. Points beyond what the amount can absorb
 * are left with the customer rather than burned for nothing.
 */
export function redemptionFor(
  points: number,
  pointValue: Prisma.Decimal,
  payable: Prisma.Decimal,
): { points: number; value: Prisma.Decimal } {
  const none = { points: 0, value: new Prisma.Decimal(0) };
  const rate = new Prisma.Decimal(pointValue);
  if (points <= 0 || rate.lte(0) || payable.lte(0)) return none;

  const value = rate.mul(points).toDecimalPlaces(2);
  if (value.lte(payable)) return { points, value };
  return {
    points: Math.min(points, payable.div(rate).ceil().toNumber()),
    value: payable,
  };
}

type PrismaTx = Omit<
  PrismaService,
  '$connect' | '$disconnect' | '$on' | '$transaction' | '$use' | '$extends'
>;

const LOW_BALANCE_THRESHOLD = 50;

@Injectable()
export class LoyaltyService {
  private readonly logger = new Logger(LoyaltyService.name);

  constructor(
    private prisma: PrismaService,
    private telegram: TelegramService,
    private notifications: NotificationsService,
  ) {}

  async getSettings(storeId: string) {
    return this.prisma.loyaltySettings.upsert({
      where: { storeId },
      update: {},
      create: {
        storeId,
        isEnabled: false,
        pointsPerAmount: 1,
        amountForPoints: new Prisma.Decimal(100),
        pointValue: new Prisma.Decimal('0.01'),
        welcomePoints: 0,
      },
    });
  }

  async updateSettings(storeId: string, dto: UpdateLoyaltySettingsDto) {
    await this.getSettings(storeId);
    return this.prisma.loyaltySettings.update({
      where: { storeId },
      data: {
        ...(dto.isEnabled !== undefined && { isEnabled: dto.isEnabled }),
        ...(dto.pointsPerAmount !== undefined && {
          pointsPerAmount: dto.pointsPerAmount,
        }),
        ...(dto.amountForPoints !== undefined && {
          amountForPoints: new Prisma.Decimal(dto.amountForPoints),
        }),
        ...(dto.pointValue !== undefined && {
          pointValue: new Prisma.Decimal(dto.pointValue),
        }),
        ...(dto.welcomePoints !== undefined && {
          welcomePoints: dto.welcomePoints,
        }),
        ...('birthdayDiscount' in dto && {
          birthdayDiscount:
            dto.birthdayDiscount != null
              ? new Prisma.Decimal(dto.birthdayDiscount)
              : null,
        }),
        ...('pointsExpireDays' in dto && {
          pointsExpireDays: dto.pointsExpireDays ?? null,
        }),
      },
    });
  }

  async getCustomerBalance(storeId: string, customerId: string) {
    const [customer, transactions] = await Promise.all([
      this.prisma.customer.findFirst({
        where: { id: customerId, storeId },
        select: { loyaltyPoints: true },
      }),
      this.prisma.loyaltyTransaction.findMany({
        // Zero-point rows only mark an earn as expired with nothing left of it.
        where: { customerId, storeId, points: { not: 0 } },
        orderBy: { createdAt: 'desc' },
        take: 20,
      }),
    ]);
    return {
      points: customer?.loyaltyPoints ?? 0,
      transactions,
    };
  }

  async earnPoints(
    tx: PrismaTx,
    opts: {
      customerId: string;
      storeId: string;
      saleId: string;
      points: number;
      expiresAt: Date | null;
    },
  ): Promise<void> {
    if (opts.points <= 0) return;
    await tx.loyaltyTransaction.create({
      data: {
        customerId: opts.customerId,
        storeId: opts.storeId,
        type: 'EARN',
        points: opts.points,
        saleId: opts.saleId,
        expiresAt: opts.expiresAt,
      },
    });
    await tx.customer.update({
      where: { id: opts.customerId },
      data: { loyaltyPoints: { increment: opts.points } },
    });

    // Fire-and-forget Telegram notifications — never throw
    const customer = await this.prisma.customer.findUnique({
      where: { id: opts.customerId },
      select: { telegramChatId: true, name: true, loyaltyPoints: true },
    });
    if (customer?.telegramChatId) {
      this.telegram
        .sendMessage(
          customer.telegramChatId,
          `+${opts.points} баллов начислено за покупку. Баланс: ${customer.loyaltyPoints} баллов 🎉`,
        )
        .catch(() => {});
    }
    this.telegram
      .getStoreChatId(opts.storeId)
      .then((storeChatId) => {
        if (storeChatId && customer) {
          this.telegram
            .sendMessage(
              storeChatId,
              `Клиент ${customer.name} получил +${opts.points} баллов`,
            )
            .catch(() => {});
        }
      })
      .catch(() => {});
  }

  async redeemPoints(
    tx: PrismaTx,
    opts: {
      customerId: string;
      storeId: string;
      saleId: string;
      points: number;
    },
  ): Promise<void> {
    if (opts.points <= 0) return;
    await tx.loyaltyTransaction.create({
      data: {
        customerId: opts.customerId,
        storeId: opts.storeId,
        type: 'REDEEM',
        points: -opts.points,
        saleId: opts.saleId,
      },
    });
    await tx.customer.update({
      where: { id: opts.customerId },
      data: { loyaltyPoints: { decrement: opts.points } },
    });
  }

  async getAnalytics(storeId: string, from: Date, to: Date) {
    const dateFilter = { gte: from, lte: to };

    const [earned, redeemed, expired, participants, topCustomers, settings] =
      await Promise.all([
        this.prisma.loyaltyTransaction.aggregate({
          where: { storeId, type: 'EARN', createdAt: dateFilter },
          _sum: { points: true },
        }),
        this.prisma.loyaltyTransaction.aggregate({
          where: { storeId, type: 'REDEEM', createdAt: dateFilter },
          _sum: { points: true },
        }),
        this.prisma.loyaltyTransaction.aggregate({
          where: { storeId, type: 'EXPIRE', createdAt: dateFilter },
          _sum: { points: true },
        }),
        this.prisma.customer.count({
          where: { storeId, loyaltyPoints: { gt: 0 } },
        }),
        this.prisma.customer.findMany({
          where: { storeId, loyaltyPoints: { gt: 0 } },
          orderBy: { loyaltyPoints: 'desc' },
          take: 10,
          select: { id: true, name: true, loyaltyPoints: true },
        }),
        this.prisma.loyaltySettings.findUnique({ where: { storeId } }),
      ]);

    const totalEarned = earned._sum.points ?? 0;
    const totalRedeemed = Math.abs(redeemed._sum.points ?? 0);
    const totalExpired = Math.abs(expired._sum.points ?? 0);
    const pointValue = Number(settings?.pointValue ?? 0);

    const earnedPerCustomer =
      topCustomers.length > 0
        ? await this.prisma.loyaltyTransaction.groupBy({
            by: ['customerId'],
            where: {
              storeId,
              customerId: { in: topCustomers.map((c) => c.id) },
              type: 'EARN',
            },
            _sum: { points: true },
          })
        : [];

    const earnMap = new Map(
      (earnedPerCustomer as any[]).map((r) => [
        r.customerId,
        r._sum.points ?? 0,
      ]),
    );

    return {
      period: { from: from.toISOString(), to: to.toISOString() },
      totalEarned,
      totalRedeemed,
      totalExpired,
      discountValue: totalRedeemed * pointValue,
      activeParticipants: participants,
      topCustomers: topCustomers.map((c) => ({
        customerId: c.id,
        name: c.name,
        balance: c.loyaltyPoints,
        totalEarned: earnMap.get(c.id) ?? 0,
      })),
    };
  }

  @Cron('0 9 * * *')
  async sendBirthdayPushes(): Promise<void> {
    const enabledStores = await this.prisma.loyaltySettings.findMany({
      where: { isEnabled: true, birthdayDiscount: { not: null } },
      select: { storeId: true, birthdayDiscount: true },
    });

    for (const setting of enabledStores) {
      const allCustomers = await this.prisma.customer.findMany({
        where: { storeId: setting.storeId, birthday: { not: null } },
        select: { id: true, name: true, birthday: true },
      });
      const birthdayCustomers = allCustomers.filter((c) =>
        isBirthday(c.birthday!),
      );
      for (const c of birthdayCustomers) {
        void this.notifications.sendToStoreUsers(
          setting.storeId,
          '🎂 День рождения',
          `${c.name} — скидка ${setting.birthdayDiscount}%`,
          'LOYALTY_BIRTHDAY',
        );
      }
    }
  }

  @Cron('0 2 * * *')
  async expireOverduePoints(): Promise<{
    expired: number;
    customersAffected: number;
  }> {
    const now = new Date();

    // NOT EXISTS rather than a list of handled ids: the list grows for ever,
    // and a query can only carry so many parameters.
    const candidates = await this.prisma.$queryRaw<
      { customerId: string; storeId: string }[]
    >`
      SELECT DISTINCT e."customerId", e."storeId"
      FROM loyalty_transactions e
      WHERE e.type = 'EARN'
        AND e."expiresAt" < ${now}::timestamptz AT TIME ZONE 'UTC'
        AND NOT EXISTS (
          SELECT 1 FROM loyalty_transactions x WHERE x."sourceEarnId" = e.id
        )`;

    let expired = 0;
    let customersAffected = 0;
    const affectedPerStore = new Map<string, number>();
    for (const { customerId, storeId } of candidates) {
      try {
        const rows = await this.expireForCustomer(customerId, storeId, now);
        if (rows === 0) continue;
        expired += rows;
        customersAffected += 1;
        affectedPerStore.set(storeId, (affectedPerStore.get(storeId) ?? 0) + 1);
      } catch (err) {
        // One bad customer must not keep everyone else's points alive.
        this.logger.error(`points expiry failed for ${customerId}`, err);
      }
    }

    for (const [sid, count] of affectedPerStore) {
      void this.notifications.sendToStoreUsers(
        sid,
        '⏳ Баллы истекли',
        `У ${count} клиентов истекли баллы лояльности`,
        'LOYALTY_EXPIRY',
      );
    }

    return { expired, customersAffected };
  }

  /**
   * Expires what is left of a customer's overdue earns and returns how many of
   * them still had points to lose.
   *
   * Spending is not tied to a particular earn, so it is charged to the oldest
   * points first. Whatever the balance holds beyond the points still valid is
   * therefore what remains of the overdue ones. Deducting each earn in full
   * took spent points away a second time and drove balances below zero.
   */
  private expireForCustomer(
    customerId: string,
    storeId: string,
    now: Date,
  ): Promise<number> {
    return this.prisma.$transaction(async (tx) => {
      const [customer] = await tx.$queryRaw<{ loyaltyPoints: number }[]>`
        SELECT "loyaltyPoints" FROM customers
        WHERE id = ${customerId} FOR UPDATE`;
      if (!customer) return 0;

      // Re-read under the lock: another instance may have just done this.
      const overdue = await tx.$queryRaw<
        { id: string; points: number; createdAt: Date }[]
      >`
        SELECT e.id, e.points, e."createdAt"
        FROM loyalty_transactions e
        WHERE e."customerId" = ${customerId}
          AND e.type = 'EARN'
          AND e."expiresAt" < ${now}::timestamptz AT TIME ZONE 'UTC'
          AND NOT EXISTS (
            SELECT 1 FROM loyalty_transactions x WHERE x."sourceEarnId" = e.id
          )
        ORDER BY e."expiresAt" DESC, e."createdAt" DESC`;
      if (overdue.length === 0) return 0;

      const valid = await tx.loyaltyTransaction.aggregate({
        where: {
          customerId,
          type: 'EARN',
          OR: [{ expiresAt: null }, { expiresAt: { gte: now } }],
        },
        _sum: { points: true },
      });

      let left = Math.max(0, customer.loyaltyPoints - (valid._sum.points ?? 0));
      let lost = 0;
      let rows = 0;
      const expiries: Prisma.LoyaltyTransactionCreateManyInput[] = [];
      // Newest first, because the oldest were spent first.
      for (const earn of overdue) {
        const points = Math.min(earn.points, left);
        left -= points;
        lost += points;
        if (points > 0) rows += 1;
        // Written even at zero: the row is what marks the earn as handled.
        expiries.push({
          customerId,
          storeId,
          type: 'EXPIRE',
          points: points === 0 ? 0 : -points,
          sourceEarnId: earn.id,
          note: `Points from ${earn.createdAt.toISOString()} expired`,
        });
      }
      await tx.loyaltyTransaction.createMany({ data: expiries });
      if (lost > 0) {
        await tx.customer.update({
          where: { id: customerId },
          data: { loyaltyPoints: { decrement: lost } },
        });
      }
      return rows;
    });
  }

  async notifyLowBalanceIfNeeded(
    customerId: string,
    storeId: string,
  ): Promise<void> {
    try {
      const customer = await this.prisma.customer.findUnique({
        where: { id: customerId },
        select: { loyaltyPoints: true, name: true },
      });
      if (!customer) return;
      if (customer.loyaltyPoints >= LOW_BALANCE_THRESHOLD) return;
      void this.notifications.sendToStoreUsers(
        storeId,
        '📉 Низкий баланс',
        `${customer.name}: ${customer.loyaltyPoints} баллов`,
        'LOYALTY_LOW_BALANCE',
      );
    } catch (err) {
      this.logger.error(
        `notifyLowBalanceIfNeeded failed for customer ${customerId}`,
        err,
      );
    }
  }
}
