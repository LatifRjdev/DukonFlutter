import { Test } from '@nestjs/testing';
import { INestApplication } from '@nestjs/common';
import { PrismaService } from '../src/prisma/prisma.service';
import { SubscriptionsService } from '../src/modules/subscriptions/subscriptions.service';
import { AppModule } from '../src/app.module';

// Two defects, same money: a duplicate PENDING request can be approved twice
// (Task 2), and the plan a payment buys lived only in a free-text note that
// approval recovered with a regex — missing for every manually typed note
// (Task 3).
describe('Payment integrity (e2e)', () => {
  let app: INestApplication;
  let prisma: PrismaService;
  let subs: SubscriptionsService;

  // Initialised to '' rather than undefined: Prisma drops an undefined filter
  // field, so deleteMany({ where: { id: undefined } }) empties the table.
  let storeId = '';
  let userId = '';
  let subscriptionId = '';

  beforeAll(async () => {
    const moduleRef = await Test.createTestingModule({
      imports: [AppModule],
    }).compile();

    app = moduleRef.createNestApplication();
    await app.init();
    prisma = app.get(PrismaService);
    subs = app.get(SubscriptionsService);

    const user = await prisma.user.create({
      data: {
        phone: `+99291${Date.now().toString().slice(-7)}`,
        password: 'x',
        name: 'payment integrity e2e',
      },
    });
    userId = user.id;

    const store = await prisma.store.create({
      data: {
        name: 'payment integrity e2e store',
        ownerId: userId,
        category: 'OTHER',
      },
    });
    storeId = store.id;

    const sub = await prisma.subscription.create({
      data: {
        storeId,
        plan: 'START',
        status: 'ACTIVE',
        currentPeriodStart: new Date(),
        currentPeriodEnd: new Date(Date.now() + 30 * 86400000),
      },
    });
    subscriptionId = sub.id;
  });

  // Each test must clean up its own payments: the duplicate-pending guard
  // means a PENDING row left over from one test breaks the next.
  afterEach(async () => {
    await prisma.payment.deleteMany({ where: { subscriptionId } });
  });

  afterAll(async () => {
    await prisma.payment.deleteMany({ where: { subscriptionId } });
    await prisma.subscription.deleteMany({ where: { storeId } });
    // adminApprovePayment's sendPush writes a Notification row (FK on
    // storeId/userId) — delete it before the store/user or the deletes
    // below fail on the foreign key constraint.
    await prisma.notification.deleteMany({ where: { storeId } });
    await prisma.store.deleteMany({ where: { id: storeId } });
    await prisma.user.deleteMany({ where: { id: userId } });
    await app.close();
  });

  it('should refuse a second request while one is still pending', async () => {
    await subs.requestChange(storeId, {
      plan: 'BUSINESS',
      paymentMethod: 'CASH',
    } as any);

    await expect(
      subs.requestChange(storeId, {
        plan: 'PREMIUM',
        paymentMethod: 'CASH',
      } as any),
    ).rejects.toThrow();

    // The row count, not just the exception: a guard that throws AFTER
    // creating the row would pass an exception-only assertion while leaving
    // exactly the duplicate it exists to prevent.
    const pending = await prisma.payment.count({
      where: { subscriptionId, status: 'PENDING' },
    });
    expect(pending).toBe(1);
  });

  it('should allow a new request once the pending one is settled', async () => {
    const first = await subs.requestChange(storeId, {
      plan: 'BUSINESS',
      paymentMethod: 'CASH',
    } as any);
    await prisma.payment.update({
      where: { id: first.id },
      data: { status: 'REJECTED' },
    });

    const second = await subs.requestChange(storeId, {
      plan: 'PREMIUM',
      paymentMethod: 'CASH',
    } as any);
    expect(second.id).not.toBe(first.id);
  });

  it('should record the requested plan in the column, not only the note', async () => {
    const payment = await subs.requestChange(storeId, {
      plan: 'PREMIUM',
      paymentMethod: 'CASH',
    } as any);
    expect(payment.requestedPlan).toBe('PREMIUM');
  });

  it('should take the plan from the column even when the note disagrees', async () => {
    // A disagreeing fixture is the only way to prove the regex is gone rather
    // than merely unused: with both saying PREMIUM, either implementation
    // passes.
    const payment = await prisma.payment.create({
      data: {
        subscriptionId,
        amount: 600,
        currency: 'TJS',
        method: 'CASH',
        status: 'PENDING',
        note: 'Plan change request to BUSINESS',
        requestedPlan: 'PREMIUM',
      },
    });

    await subs.adminApprovePayment(subscriptionId, payment.id, 'admin-e2e');

    const sub = await prisma.subscription.findUnique({
      where: { id: subscriptionId },
    });
    expect(sub!.plan).toBe('PREMIUM');
  });

  it('should extend the period without changing the plan when no plan was requested', async () => {
    const before = await prisma.subscription.findUnique({
      where: { id: subscriptionId },
    });
    const payment = await prisma.payment.create({
      data: {
        subscriptionId,
        amount: 400,
        currency: 'TJS',
        method: 'CASH',
        status: 'PENDING',
        note: 'Оплата за тариф Бизнес',
      },
    });

    await subs.adminApprovePayment(subscriptionId, payment.id, 'admin-e2e');

    const after = await prisma.subscription.findUnique({
      where: { id: subscriptionId },
    });
    expect(after!.plan).toBe(before!.plan);
    expect(after!.currentPeriodEnd.getTime()).toBeGreaterThan(
      before!.currentPeriodEnd.getTime(),
    );
  });

  it('should extend the period only once when two admins approve the same payment at once', async () => {
    // This test used to insert two PENDING rows for one subscription and
    // approve one. The partial unique index from
    // 20261015120000_one_pending_payment makes that state impossible: the
    // index cannot even be created while duplicates exist, so no such rows
    // survive the migration. The race that is still open is on ONE payment:
    // the status check runs before the transaction, so two simultaneous
    // approvals both see PENDING and both extend the period.
    const payment = await prisma.payment.create({
      data: {
        subscriptionId,
        amount: 400,
        currency: 'TJS',
        method: 'CASH',
        status: 'PENDING',
        requestedPlan: 'BUSINESS',
      },
    });

    const before = await prisma.subscription.findUnique({
      where: { id: subscriptionId },
    });

    const results = await Promise.allSettled([
      subs.adminApprovePayment(subscriptionId, payment.id, 'admin-a'),
      subs.adminApprovePayment(subscriptionId, payment.id, 'admin-b'),
    ]);

    // Exactly one approval wins. The loser must be refused, not report
    // success while quietly extending a second time.
    expect(results.filter((r) => r.status === 'fulfilled')).toHaveLength(1);

    const after = await prisma.subscription.findUnique({
      where: { id: subscriptionId },
    });
    const days =
      (after!.currentPeriodEnd.getTime() - before!.currentPeriodEnd.getTime()) /
      86400000;
    // THIRTY, not sixty. The status counts alone would not catch a double
    // extension, which is the failure that costs money.
    expect(Math.round(days)).toBe(30);
  });

  it('should refuse to reject a payment that was already approved', async () => {
    // adminRejectPayment wrote REJECTED over whatever status it found. An
    // approved payment could be flipped to rejected after the period had
    // already been extended for it, and the owner was told their money was
    // refused when it had been credited.
    const payment = await prisma.payment.create({
      data: {
        subscriptionId,
        amount: 400,
        currency: 'TJS',
        method: 'CASH',
        status: 'PENDING',
        requestedPlan: 'BUSINESS',
      },
    });
    await subs.adminApprovePayment(subscriptionId, payment.id, 'admin-a');

    await expect(
      subs.adminRejectPayment(
        subscriptionId,
        payment.id,
        { reason: 'late click' },
        'admin-b',
      ),
    ).rejects.toThrow();

    const after = await prisma.payment.findUnique({
      where: { id: payment.id },
    });
    expect(after!.status).toBe('APPROVED');
    expect(after!.rejectionReason).toBeNull();
  });

  it('should keep both extensions when an extend and a manual payment land at once', async () => {
    // Three admin paths move currentPeriodEnd: approval, adminExtend and
    // adminCreateManualPayment. Each read the end date, added its days and
    // wrote the result back. Two of them at once both read the same end
    // date, and whichever wrote second erased the other's days.
    const before = await prisma.subscription.findUnique({
      where: { id: subscriptionId },
    });

    await Promise.all([
      subs.adminExtend(subscriptionId, { days: 10 }, 'admin-a'),
      subs.adminCreateManualPayment(
        subscriptionId,
        { amount: 400, method: 'CASH', periodDays: 20 },
        'admin-b',
      ),
    ]);

    const after = await prisma.subscription.findUnique({
      where: { id: subscriptionId },
    });
    const days =
      (after!.currentPeriodEnd.getTime() - before!.currentPeriodEnd.getTime()) /
      86400000;
    expect(Math.round(days)).toBe(30);
  });

  it('should keep both extensions when an approval and an extend land at once', async () => {
    const payment = await prisma.payment.create({
      data: {
        subscriptionId,
        amount: 400,
        currency: 'TJS',
        method: 'CASH',
        status: 'PENDING',
        requestedPlan: 'BUSINESS',
      },
    });
    const before = await prisma.subscription.findUnique({
      where: { id: subscriptionId },
    });

    await Promise.all([
      subs.adminApprovePayment(subscriptionId, payment.id, 'admin-a'),
      subs.adminExtend(subscriptionId, { days: 10 }, 'admin-b'),
    ]);

    const after = await prisma.subscription.findUnique({
      where: { id: subscriptionId },
    });
    const days =
      (after!.currentPeriodEnd.getTime() - before!.currentPeriodEnd.getTime()) /
      86400000;
    expect(Math.round(days)).toBe(40);
  });

  it('should not create two pending payments when two requests race', async () => {
    // The guard is check-then-act: findFirst, then create, with nothing
    // between them. Sequential callers are stopped; simultaneous ones are
    // not, and two pending rows are the precondition for two approvals.
    //
    // A bare Promise.allSettled([a(), b()]) is not enough to prove that on
    // its own: Prisma batches the two findUnique reads requestChange does
    // first (subscription, then plan config) into one shared round trip per
    // step and resolves the waiters in call order, and even once both
    // callers reach the findFirst check, real query latency can let the
    // first caller's create commit before the second caller's own findFirst
    // query actually executes on the connection — so either step can
    // resolve the "race" sequentially by accident, making the guard look
    // safe when the check and the act are still two un-synchronized
    // statements. To prove the defect regardless of that scheduling noise,
    // stub findFirst so both callers deterministically pass the check (as
    // two genuinely concurrent callers would, since neither has created
    // anything yet), then hold both at the real create call until both have
    // arrived and release them together — that is the actual contested
    // statement the missing constraint must arbitrate.
    let arrivals = 0;
    let releaseBoth!: () => void;
    const bothArrived = new Promise<void>((resolve) => {
      releaseBoth = resolve;
    });
    const findFirstSpy = jest
      .spyOn(prisma.payment, 'findFirst')
      .mockResolvedValue(null as any);
    const originalCreate = prisma.payment.create.bind(prisma.payment);
    const createSpy = jest.spyOn(prisma.payment, 'create').mockImplementation(((
      ...args: unknown[]
    ) => {
      arrivals += 1;
      if (arrivals === 2) releaseBoth();
      return bothArrived.then(() =>
        (originalCreate as (...a: unknown[]) => unknown)(...args),
      );
    }) as typeof prisma.payment.create);

    try {
      const results = await Promise.allSettled([
        subs.requestChange(storeId, {
          plan: 'BUSINESS',
          paymentMethod: 'CASH',
        } as any),
        subs.requestChange(storeId, {
          plan: 'PREMIUM',
          paymentMethod: 'CASH',
        } as any),
      ]);

      const created = results.filter((r) => r.status === 'fulfilled').length;
      expect(created).toBe(1);

      // On the row count too: an exception thrown after the insert would
      // satisfy the count above while leaving exactly the duplicate it
      // exists to prevent.
      const pending = await prisma.payment.count({
        where: { subscriptionId, status: 'PENDING' },
      });
      expect(pending).toBe(1);
    } finally {
      findFirstSpy.mockRestore();
      createSpy.mockRestore();
    }
  });
});
