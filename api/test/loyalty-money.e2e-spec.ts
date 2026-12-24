import { Test } from '@nestjs/testing';
import { INestApplication } from '@nestjs/common';
import { PrismaService } from '../src/prisma/prisma.service';
import { SalesService } from '../src/modules/sales/sales.service';
import { LoyaltyService } from '../src/modules/loyalty/loyalty.service';
import { NotificationsService } from '../src/modules/notifications/notifications.service';
import { AppModule } from '../src/app.module';

// The client takes the value of redeemed points off the total and sends the
// reduced amount as paid. The server used to ignore the points when it worked
// out the total, so a cash sale was refused and a credit sale put the discount
// on the customer's debt.
describe('Loyalty points as money (e2e)', () => {
  let app: INestApplication;
  let prisma: PrismaService;
  let sales: SalesService;
  let loyalty: LoyaltyService;

  // '' rather than undefined: Prisma drops undefined filter fields, which
  // would turn the cleanup deletes into deletes of the whole table.
  let storeId = '';
  let userId = '';
  let productId = '';
  let customerId = '';

  const DAY = 86_400_000;

  beforeAll(async () => {
    const moduleRef = await Test.createTestingModule({
      imports: [AppModule],
    }).compile();
    app = moduleRef.createNestApplication();
    await app.init();
    prisma = app.get(PrismaService);
    sales = app.get(SalesService);
    loyalty = app.get(LoyaltyService);
  });

  beforeEach(async () => {
    const user = await prisma.user.create({
      data: {
        phone: `+99294${Date.now().toString().slice(-7)}`,
        password: 'x',
        name: 'loyalty e2e',
      },
    });
    userId = user.id;
    const store = await prisma.store.create({
      data: {
        name: 'loyalty e2e',
        ownerId: userId,
        category: 'OTHER',
        subscription: {
          create: {
            plan: 'BUSINESS',
            currentPeriodStart: new Date(),
            currentPeriodEnd: new Date(Date.now() + 30 * DAY),
          },
        },
      },
    });
    storeId = store.id;
    // No relation to stores, so no cascade either: removed in afterEach.
    await prisma.loyaltySettings.create({
      data: {
        storeId,
        isEnabled: true,
        pointsPerAmount: 1,
        amountForPoints: 10,
        pointValue: '0.05',
      },
    });
    const product = await prisma.product.create({
      data: { storeId, name: 'probe', sellPrice: 10, quantity: 100 },
    });
    productId = product.id;
    // totalSpent > 0 keeps the welcome bonus out of the arithmetic.
    const customer = await prisma.customer.create({
      data: { storeId, name: 'probe', loyaltyPoints: 1000, totalSpent: 1 },
    });
    customerId = customer.id;
  });

  // The user row cascades to the store and everything beneath it.
  afterEach(async () => {
    if (storeId)
      await prisma.loyaltySettings.deleteMany({ where: { storeId } });
    if (userId) await prisma.user.deleteMany({ where: { id: userId } });
    storeId = '';
    userId = '';
  });

  afterAll(async () => {
    if (app) await app.close();
  });

  const sell = (extra: object) =>
    sales.create(storeId, {
      items: [{ productId, quantity: 10 }],
      customerId,
      ...extra,
    } as any);
  const customer = () =>
    prisma.customer.findUniqueOrThrow({ where: { id: customerId } });

  it('should accept a cash sale paid net of the redeemed points', async () => {
    const sale = await sell({
      paymentType: 'CASH',
      paidAmount: 95,
      redemptionPoints: 100,
    });

    expect(Number(sale.total)).toBe(95);
    expect(Number(sale.discount)).toBe(5);
    expect(Number(sale.change)).toBe(0);
    const after = await customer();
    // 1000 - 100 redeemed + 9 earned on the 95 actually paid
    expect(after.loyaltyPoints).toBe(909);
    expect(Number(after.totalSpent)).toBe(96);
  });

  it('should not put the value of redeemed points on the debt', async () => {
    const sale = await sell({
      paymentType: 'DEBT',
      paidAmount: 0,
      redemptionPoints: 100,
    });

    expect(Number(sale.debtAmount)).toBe(95);
    expect(Number((await customer()).debt)).toBe(95);
  });

  it('should add the points to an existing discount', async () => {
    const sale = await sell({
      paymentType: 'CASH',
      paidAmount: 85,
      discount: 10,
      discountType: 'PERCENTAGE',
      redemptionPoints: 100,
    });

    expect(Number(sale.total)).toBe(85);
    expect(Number(sale.discount)).toBe(15);
  });

  it('should spend only the points the total can absorb', async () => {
    await prisma.customer.update({
      where: { id: customerId },
      data: { loyaltyPoints: 5000 },
    });

    const sale = await sell({
      paymentType: 'CASH',
      paidAmount: 0,
      redemptionPoints: 5000,
    });

    expect(Number(sale.total)).toBe(0);
    // 100 TJS at 0.05 a point is 2000 points; the other 3000 stay.
    expect((await customer()).loyaltyPoints).toBe(3000);
  });

  it('should charge the full total when loyalty is switched off', async () => {
    await prisma.loyaltySettings.update({
      where: { storeId },
      data: { isEnabled: false },
    });

    await expect(
      sell({ paymentType: 'CASH', paidAmount: 95, redemptionPoints: 100 }),
    ).rejects.toThrow(/must cover the full total/);
    expect((await customer()).loyaltyPoints).toBe(1000);
  });

  it('should refund what was paid, not the value before points', async () => {
    const sale = await sell({
      paymentType: 'CASH',
      paidAmount: 95,
      redemptionPoints: 100,
    });

    await sales.refund(
      storeId,
      sale.id,
      { items: [{ saleItemId: sale.items[0].id, quantity: 10 }] } as any,
      userId,
    );

    // totalSpent returns to where it started: 95 went in, 95 came out.
    expect(Number((await customer()).totalSpent)).toBe(1);
  });

  it('should round a percentage discount to whole cents', async () => {
    await prisma.product.update({
      where: { id: productId },
      data: { sellPrice: '9.99' },
    });

    // 99.90 less 3.33% is 96.57333; the till can only take 96.57.
    const sale = await sell({
      paymentType: 'CASH',
      paidAmount: 96.57,
      discount: 3.33,
      discountType: 'PERCENTAGE',
    });

    expect(Number(sale.total)).toBe(96.57);
  });

  describe('expiry', () => {
    const earn = (points: number, expiresInDays: number | null) =>
      prisma.loyaltyTransaction.create({
        data: {
          customerId,
          storeId,
          type: 'EARN',
          points,
          expiresAt:
            expiresInDays === null
              ? null
              : new Date(Date.now() + expiresInDays * DAY),
        },
      });
    const redeem = (points: number) =>
      prisma.loyaltyTransaction.create({
        data: { customerId, storeId, type: 'REDEEM', points: -points },
      });
    const balance = (loyaltyPoints: number) =>
      prisma.customer.update({
        where: { id: customerId },
        data: { loyaltyPoints },
      });
    const expired = async () =>
      (
        await prisma.loyaltyTransaction.findMany({
          where: { customerId, type: 'EXPIRE' },
        })
      ).reduce((sum, t) => sum + t.points, 0);

    it('should expire untouched points once', async () => {
      const row = await earn(100, -1);
      await balance(100);

      await loyalty.expireOverduePoints();
      expect((await customer()).loyaltyPoints).toBe(0);
      await loyalty.expireOverduePoints();

      expect((await customer()).loyaltyPoints).toBe(0);
      const rows = await prisma.loyaltyTransaction.findMany({
        where: { customerId, type: 'EXPIRE' },
      });
      expect(rows).toHaveLength(1);
      expect(rows[0]).toMatchObject({ points: -100, sourceEarnId: row.id });
    });

    it('should not expire points that were already spent', async () => {
      await earn(100, -1);
      await redeem(80);
      await balance(20);

      await loyalty.expireOverduePoints();

      expect((await customer()).loyaltyPoints).toBe(0);
      expect(await expired()).toBe(-20);
    });

    it('should leave points that are still valid', async () => {
      await earn(100, -1);
      await earn(50, 30);
      await earn(10, null);
      await redeem(100);
      await balance(60);

      await loyalty.expireOverduePoints();

      expect((await customer()).loyaltyPoints).toBe(60);
      // Nothing was lost, so the history has nothing to show.
      const { transactions } = await loyalty.getCustomerBalance(
        storeId,
        customerId,
      );
      expect(transactions.filter((t) => t.type === 'EXPIRE')).toHaveLength(0);
    });

    it('should work through more than a hundred overdue rows in one run', async () => {
      await prisma.loyaltyTransaction.createMany({
        data: Array.from({ length: 150 }, () => ({
          customerId,
          storeId,
          type: 'EARN' as const,
          points: 1,
          expiresAt: new Date(Date.now() - DAY),
        })),
      });
      await balance(150);

      await loyalty.expireOverduePoints();

      expect((await customer()).loyaltyPoints).toBe(0);
    });

    it('should expire once when two instances run the job together', async () => {
      await earn(100, -1);
      await earn(50, 30);
      await balance(150);

      const running: Promise<unknown>[] = [];
      // Hold the customer so both runs have picked their work before either
      // can write.
      await prisma.$transaction(async (tx) => {
        await tx.$queryRaw`SELECT id FROM customers WHERE id = ${customerId} FOR UPDATE`;
        for (let i = 0; i < 2; i++) {
          running.push(loyalty.expireOverduePoints());
          await new Promise((done) => setTimeout(done, 150));
        }
      });
      await Promise.all(running);

      expect((await customer()).loyaltyPoints).toBe(50);
      expect(await expired()).toBe(-100);
    });

    it('should tell the store about points lost, and only those', async () => {
      const push = jest
        .spyOn(app.get(NotificationsService), 'sendToStoreUsers')
        .mockResolvedValue(undefined as any);
      const pushes = () =>
        push.mock.calls.filter(
          ([sid, , , type]) => sid === storeId && type === 'LOYALTY_EXPIRY',
        );
      try {
        await earn(100, -1);
        await balance(0);
        await loyalty.expireOverduePoints();
        expect(pushes()).toHaveLength(0);

        await earn(40, -1);
        await balance(40);
        await loyalty.expireOverduePoints();
        expect(pushes()).toHaveLength(1);
      } finally {
        push.mockRestore();
      }
    });
  });
});
