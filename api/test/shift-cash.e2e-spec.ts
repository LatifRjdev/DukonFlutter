import { Test } from '@nestjs/testing';
import { INestApplication } from '@nestjs/common';
import { PrismaService } from '../src/prisma/prisma.service';
import { SalesService } from '../src/modules/sales/sales.service';
import { ShiftsService } from '../src/modules/shifts/shifts.service';
import { PayrollService } from '../src/modules/payroll/payroll.service';
import { CustomersService } from '../src/modules/customers/customers.service';
import { EcommerceOrdersService } from '../src/modules/ecommerce/ecommerce-orders.service';
import { AppModule } from '../src/app.module';

// The mobile client never sends shiftId or staffId with a sale, so every
// shift closed at zero sales, every Z-report was empty and every commission
// was 0. And a refunded cash sale was subtracted from a drawer it had never
// been added to. Real rows and real row locks: none of this is visible to the
// unit specs, whose fakes hand-write the shiftId the client does not send.
describe('Shift cash, refunds and sale attribution (e2e)', () => {
  let app: INestApplication;
  let prisma: PrismaService;
  let sales: SalesService;
  let shifts: ShiftsService;

  // '' rather than undefined: Prisma drops undefined filter fields, which
  // would turn the cleanup deletes into deletes of the whole table.
  let storeId = '';
  let userId = '';
  let staffId = '';
  let productId = '';
  let customerId = '';

  beforeAll(async () => {
    const moduleRef = await Test.createTestingModule({
      imports: [AppModule],
    }).compile();
    app = moduleRef.createNestApplication();
    await app.init();
    prisma = app.get(PrismaService);
    sales = app.get(SalesService);
    shifts = app.get(ShiftsService);
  });

  beforeEach(async () => {
    const user = await prisma.user.create({
      data: {
        phone: `+99293${Date.now().toString().slice(-7)}`,
        password: 'x',
        name: 'shift cash e2e',
      },
    });
    userId = user.id;
    const store = await prisma.store.create({
      data: { name: 'shift cash e2e', ownerId: userId, category: 'OTHER' },
    });
    storeId = store.id;
    const staff = await prisma.staff.create({
      data: { storeId, userId, role: 'OWNER', commission: 10 },
    });
    staffId = staff.id;
    const product = await prisma.product.create({
      data: { storeId, name: 'probe', sellPrice: 10, quantity: 100 },
    });
    productId = product.id;
    const customer = await prisma.customer.create({
      data: { storeId, name: 'probe customer' },
    });
    customerId = customer.id;
  });

  // The user row cascades to the store and everything beneath it.
  afterEach(async () => {
    if (userId) await prisma.user.deleteMany({ where: { id: userId } });
    userId = '';
  });

  afterAll(async () => {
    if (app) await app.close();
  });

  const open = () =>
    shifts.openShift(storeId, userId, { openingCash: 100 } as any);
  const close = (shiftId: string, closingCash: number) =>
    shifts.closeShift(storeId, shiftId, userId, { closingCash } as any);
  /** A sale exactly as the mobile client posts it: no shiftId, no staffId. */
  const sell = (quantity: number, extra: object = {}) =>
    sales.create(
      storeId,
      {
        items: [{ productId, quantity }],
        paymentType: 'CASH',
        paidAmount: quantity * 10,
        ...extra,
      } as any,
      userId,
    );
  const refund = (sale: any, quantity: number) =>
    sales.refund(
      storeId,
      sale.id,
      { items: [{ saleItemId: sale.items[0].id, quantity }] },
      userId,
    );

  const pause = (ms = 150) => new Promise((done) => setTimeout(done, ms));

  /**
   * Starts each call while this test holds the sale's row, so they pile up on
   * it in order and have all read what they are going to read before any can
   * write. Firing them with Promise.all alone is not enough: they usually miss
   * each other, and the test passes with the lock removed.
   */
  const race = async (saleId: string, calls: (() => Promise<unknown>)[]) => {
    const running: Promise<unknown>[] = [];
    await prisma.$transaction(async (tx) => {
      await tx.$queryRaw`SELECT id FROM sales WHERE id = ${saleId} FOR UPDATE`;
      for (const call of calls) {
        const p = call();
        p.catch(() => undefined);
        running.push(p);
        await pause();
      }
    });
    return Promise.allSettled(running);
  };

  it('should attribute a sale to the seller and their open shift when the client sends neither', async () => {
    const shift = await open();
    const sale = await sell(3);

    expect(sale.staffId).toBe(staffId);
    expect(sale.shiftId).toBe(shift.id);

    const closed = await close(shift.id, 130);
    expect(Number(closed.salesTotal)).toBe(30);
    expect(closed.salesCount).toBe(1);
    expect(Number(closed.expectedCash)).toBe(130);
    expect(Number(closed.difference)).toBe(0);
  });

  it('should leave the shift empty when the seller has none open', async () => {
    const sale = await sell(1);
    expect(sale.staffId).toBe(staffId);
    expect(sale.shiftId).toBeNull();
  });

  it('should keep the drawer unchanged when a cash sale is fully refunded', async () => {
    const shift = await open();
    await refund(await sell(3), 3);

    const closed = await close(shift.id, 100);
    // 30 in, 30 out. This used to read 70: the refund was subtracted from
    // takings that excluded the sale.
    expect(Number(closed.expectedCash)).toBe(100);
    expect(Number(closed.difference)).toBe(0);
    expect(Number(closed.returnsTotal)).toBe(30);
  });

  it('should take only the refunded part out of the drawer when a sale is partly refunded', async () => {
    const shift = await open();
    await refund(await sell(10), 1);

    const closed = await close(shift.id, 190);
    expect(Number(closed.returnsTotal)).toBe(10);
    expect(Number(closed.expectedCash)).toBe(190);
  });

  it('should leave the drawer alone when a card sale is refunded', async () => {
    const shift = await open();
    await refund(await sell(3, { paymentType: 'CARD' }), 3);

    const closed = await close(shift.id, 100);
    expect(Number(closed.expectedCash)).toBe(100);
  });

  it('should count only the cash part of a sale made partly on credit', async () => {
    const shift = await open();
    const sale = await sell(5, {
      paymentType: 'MIXED',
      paidAmount: 20,
      customerId,
    });
    // 10 of the 30 owed is cancelled by the refund; no cash moves.
    await refund(sale, 1);

    const closed = await close(shift.id, 120);
    expect(Number(closed.cashSales)).toBe(20);
    expect(Number(closed.debtSales)).toBe(30);
    expect(Number(closed.expectedCash)).toBe(120);
  });

  it('should report the figures the shift closed with when a sale is refunded afterwards', async () => {
    const shift = await open();
    const sale = await sell(3);
    await close(shift.id, 130);
    await refund(sale, 3);

    const z = await shifts.getZReport(storeId, shift.id);
    expect(Number(z.sales.total)).toBe(30);
    expect(Number(z.returns.total)).toBe(0);
    expect(Number(z.cashDrawer.expected)).toBe(130);
    expect(Number(z.cashDrawer.difference)).toBe(0);
  });

  it('should show cash returns on the Z-report so its rows add up', async () => {
    const shift = await open();
    await refund(await sell(10), 4);
    await close(shift.id, 160);

    const d = (await shifts.getZReport(storeId, shift.id)).cashDrawer;
    expect(Number(d.cashSales)).toBe(100);
    expect(Number(d.cashReturns)).toBe(40);
    expect(
      Number(d.opening) +
        Number(d.cashSales) -
        Number(d.cashReturns) -
        Number(d.withdrawals),
    ).toBe(Number(d.expected));
  });

  it('should add an offline sale to the shift it was made in when it syncs after closing', async () => {
    const shift = await open();
    const occurredAt = new Date().toISOString();
    await new Promise((r) => setTimeout(r, 20));
    // The cashier counted the offline takings too: 130 in the drawer.
    const closed = await close(shift.id, 130);
    expect(Number(closed.difference)).toBe(30);

    const sale = await sell(3, { occurredAt });
    expect(sale.shiftId).toBe(shift.id);

    const after = await prisma.shift.findUniqueOrThrow({
      where: { id: shift.id },
    });
    expect(Number(after.salesTotal)).toBe(30);
    expect(Number(after.difference)).toBe(0);
  });

  it('should count a sale that is being written while its shift closes', async () => {
    const shift = await open();
    // Stock is decremented after the sale row is written, so holding the
    // product stops the sale mid-transaction, invisible to everyone else.
    let selling: Promise<unknown> = Promise.resolve();
    let closing: Promise<unknown> = Promise.resolve();
    await prisma.$transaction(async (tx) => {
      await tx.$queryRaw`SELECT id FROM products WHERE id = ${productId} FOR UPDATE`;
      selling = sell(3);
      await pause();
      closing = close(shift.id, 130);
      await pause();
    });
    await Promise.all([selling, closing]);

    const after = await prisma.shift.findUniqueOrThrow({
      where: { id: shift.id },
    });
    expect(Number(after.salesTotal)).toBe(30);
    expect(Number(after.difference)).toBe(0);
  });

  it('should refund a unit once when two refunds of it arrive together', async () => {
    const sale = await sell(1);
    const results = await race(sale.id, [
      () => refund(sale, 1),
      () => refund(sale, 1),
    ]);

    expect(results.filter((r) => r.status === 'fulfilled')).toHaveLength(1);
    const product = await prisma.product.findUniqueOrThrow({
      where: { id: productId },
    });
    expect(Number(product.quantity)).toBe(100);
  });

  it('should complete both when a debt payment and a refund arrive together', async () => {
    const customers = app.get(CustomersService);
    const sale = await sell(3, {
      paymentType: 'DEBT',
      paidAmount: 0,
      customerId,
    });
    const results = await race(sale.id, [
      () =>
        customers.addPayment(storeId, customerId, {
          saleId: sale.id,
          amount: 30,
          method: 'CASH',
        } as any),
      () => refund(sale, 3),
    ]);
    // They take the sale and customer rows in opposite orders, so without the
    // shared lock Postgres kills one of them as a deadlock.
    expect(results.map((r) => r.status)).toEqual(['fulfilled', 'fulfilled']);

    const after = await prisma.sale.findUniqueOrThrow({
      where: { id: sale.id },
    });
    const customer = await prisma.customer.findUniqueOrThrow({
      where: { id: customerId },
    });
    expect(Number(after.debtAmount)).toBe(0);
    expect(Number(customer.debt)).toBe(0);
  });

  it('should still list what a customer owes when part of the sale was returned', async () => {
    const sale = await sell(3, {
      paymentType: 'DEBT',
      paidAmount: 0,
      customerId,
    });
    await refund(sale, 1);

    const debts = await app.get(CustomersService).getDebts(storeId, customerId);
    expect(Number(debts.totalDebt)).toBe(20);
    expect(debts.sales.map((s) => Number(s.debtAmount))).toEqual([20]);
  });

  it('should refund exactly the total when it is returned in uneven parts', async () => {
    // 3 units for 100 after a discount do not divide: 33.33 x 3 = 99.99.
    await prisma.product.update({
      where: { id: productId },
      data: { sellPrice: 40 },
    });
    const sale = await sell(3, {
      paidAmount: 100,
      discount: 20,
      discountType: 'FIXED',
      customerId,
    });
    for (let i = 0; i < 3; i++) await refund(sale, 1);

    const after = await prisma.sale.findUniqueOrThrow({
      where: { id: sale.id },
    });
    const customer = await prisma.customer.findUniqueOrThrow({
      where: { id: customerId },
    });
    expect(Number(after.refundedAmount)).toBe(100);
    expect(Number(customer.totalSpent)).toBe(0);
  });

  it('should pay commission on what the customer kept when a sale is refunded', async () => {
    await sell(10);
    await refund(await sell(10), 10);
    await refund(await sell(10), 4);

    const now = new Date();
    const period = await app.get(PayrollService).calculate(storeId, {
      month: now.getMonth() + 1,
      year: now.getFullYear(),
    });
    const row = period.payrolls[0];
    expect(Number(row.salesTotal)).toBe(160);
    expect(Number(row.commission)).toBe(16);
  });

  it('should not restock units already returned when an online order is cancelled', async () => {
    const sale = await sell(5);
    await prisma.sale.update({
      where: { id: sale.id },
      data: { externalOrderId: 'ext-1', channel: 'ONLINE' },
    });
    await refund(sale, 2);

    const orders = app.get(EcommerceOrdersService) as any;
    await race(sale.id, [
      () => orders.cancelOrder(storeId, 'ext-1'),
      () => orders.cancelOrder(storeId, 'ext-1'),
    ]);

    const product = await prisma.product.findUniqueOrThrow({
      where: { id: productId },
    });
    expect(Number(product.quantity)).toBe(100);
  });

  it('should show what an open shift has sold so far', async () => {
    const shift = await open();
    await sell(3);
    await sell(2, { paymentType: 'CARD' });

    const current = await shifts.findCurrent(storeId, userId);
    const listed = (await shifts.findAll(storeId)).data[0];
    const one = await shifts.findOne(storeId, shift.id);

    for (const seen of [current, listed, one]) {
      expect(Number(seen.salesTotal)).toBe(50);
      expect(seen.salesCount).toBe(2);
      expect(Number(seen.cashSales)).toBe(30);
      expect(Number(seen.expectedCash)).toBe(130);
    }
  });

  it('should count debt collected in cash towards the drawer', async () => {
    const shift = await open();
    const owed = await sell(5, {
      paymentType: 'DEBT',
      paidAmount: 0,
      customerId,
    });
    const customers = app.get(CustomersService);
    const pay = (amount: number, method: string) =>
      customers.addPayment(
        storeId,
        customerId,
        { saleId: owed.id, amount, method } as any,
        userId,
      );
    await pay(20, 'CASH');
    await pay(10, 'CARD'); // never touches the drawer

    const open_ = await shifts.getZReport(storeId, shift.id);
    expect(Number(open_.cashDrawer.debtCollected)).toBe(20);
    expect(Number(open_.cashDrawer.expected)).toBe(120);

    const closed = await close(shift.id, 120);
    expect(Number(closed.debtCollected)).toBe(20);
    expect(Number(closed.difference)).toBe(0);

    // Paid once the drawer was counted: not part of that count.
    await pay(5, 'CASH');
    const report = await shifts.getZReport(storeId, shift.id);
    expect(Number(report.cashDrawer.debtCollected)).toBe(20);
    expect(Number(report.cashDrawer.cashReturns)).toBe(0);
    expect(Number(report.cashDrawer.expected)).toBe(120);
  });

  it('should take cash handed over during the shift off the drawer', async () => {
    const shift = await open();
    await sell(3);

    const closed = await shifts.closeShift(storeId, shift.id, userId, {
      closingCash: 80,
      cashWithdrawals: 50,
    } as any);

    expect(Number(closed.cashWithdrawals)).toBe(50);
    expect(Number(closed.expectedCash)).toBe(80);
    expect(Number(closed.difference)).toBe(0);
  });
});
