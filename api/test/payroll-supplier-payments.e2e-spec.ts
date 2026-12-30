import { Test } from '@nestjs/testing';
import { INestApplication } from '@nestjs/common';
import { PrismaService } from '../src/prisma/prisma.service';
import { PayrollService } from '../src/modules/payroll/payroll.service';
import { SuppliersService } from '../src/modules/suppliers/suppliers.service';
import { AppModule } from '../src/app.module';

// Money that has left the shop is a record, not a calculation: recalculating a
// month used to rewrite salaries already handed over, and two payments made at
// once could each settle the same debt.
describe('Payroll and supplier payments (e2e)', () => {
  let app: INestApplication;
  let prisma: PrismaService;
  let payroll: PayrollService;
  let suppliers: SuppliersService;

  // '' rather than undefined: Prisma drops undefined filter fields, which
  // would turn the cleanup deletes into deletes of the whole table.
  let storeId = '';
  let userId = '';
  let otherUserId = '';
  let staffId = '';

  const MONTH = { month: 3, year: 2026 };
  const pause = (ms = 200) => new Promise((done) => setTimeout(done, ms));

  beforeAll(async () => {
    const moduleRef = await Test.createTestingModule({
      imports: [AppModule],
    }).compile();
    app = moduleRef.createNestApplication();
    await app.init();
    prisma = app.get(PrismaService);
    payroll = app.get(PayrollService);
    suppliers = app.get(SuppliersService);
  });

  beforeEach(async () => {
    const stamp = Date.now().toString().slice(-7);
    const user = await prisma.user.create({
      data: { phone: `+99296${stamp}`, password: 'x', name: 'payroll e2e' },
    });
    userId = user.id;
    const other = await prisma.user.create({
      data: { phone: `+99297${stamp}`, password: 'x', name: 'payroll e2e 2' },
    });
    otherUserId = other.id;
    const store = await prisma.store.create({
      data: { name: 'payroll e2e', ownerId: userId, category: 'OTHER' },
    });
    storeId = store.id;
    const staff = await prisma.staff.create({
      data: { storeId, userId, role: 'OWNER', salary: 1000 },
    });
    staffId = staff.id;
  });

  // The user rows cascade to the store and everything beneath it.
  afterEach(async () => {
    const ids = [userId, otherUserId].filter(Boolean);
    if (ids.length)
      await prisma.user.deleteMany({ where: { id: { in: ids } } });
    userId = otherUserId = '';
  });

  afterAll(async () => {
    if (app) await app.close();
  });

  const addStaff = () =>
    prisma.staff.create({
      data: { storeId, userId: otherUserId, role: 'CASHIER', salary: 500 },
    });
  const raise = (salary: number) =>
    prisma.staff.update({ where: { id: staffId }, data: { salary } });
  const of = (period: any, id = staffId) =>
    period.payrolls.find((p: any) => p.staffId === id);

  describe('payroll', () => {
    /**
     * Holds the period while the calls start, so each has read what it reads
     * early before any of them can write.
     */
    const race = async (id: string, calls: (() => Promise<unknown>)[]) => {
      const running: Promise<unknown>[] = [];
      await prisma.$transaction(async (tx) => {
        await tx.$queryRaw`SELECT id FROM payroll_periods WHERE id = ${id} FOR UPDATE`;
        for (const call of calls) {
          const p = call();
          p.catch(() => undefined);
          running.push(p);
          await pause();
        }
      });
      return Promise.allSettled(running);
    };

    it('should keep a paid salary when the month is recalculated', async () => {
      const period = await payroll.calculate(storeId, MONTH);
      await payroll.payOne(storeId, period.id, of(period).id);
      await raise(3000);

      const again = await payroll.calculate(storeId, MONTH);

      expect(Number(of(again).totalAmount)).toBe(1000);
      expect(Number(of(again).baseSalary)).toBe(1000);
      expect(again.status).toBe('PAID');
      expect(Number(again.paidAmount)).toBe(1000);
    });

    it('should recalculate only the unpaid salaries', async () => {
      const cashier = await addStaff();
      const period = await payroll.calculate(storeId, MONTH);
      await payroll.payOne(storeId, period.id, of(period).id);
      await raise(3000);
      await prisma.staff.update({
        where: { id: cashier.id },
        data: { salary: 700 },
      });

      const again = await payroll.calculate(storeId, MONTH);

      expect(Number(of(again).totalAmount)).toBe(1000);
      expect(Number(of(again, cashier.id).totalAmount)).toBe(700);
      expect(again.status).toBe('PARTIALLY_PAID');
      expect(Number(again.totalAmount)).toBe(1700);
      expect(Number(again.paidAmount)).toBe(1000);
    });

    it('should not let a recalculation overwrite a salary paid meanwhile', async () => {
      const period = await payroll.calculate(storeId, MONTH);
      const { id } = of(period);
      await raise(3000);

      await race(period.id, [
        () => payroll.payOne(storeId, period.id, id),
        () => payroll.calculate(storeId, MONTH),
      ]);

      const row = await prisma.payroll.findUniqueOrThrow({ where: { id } });
      expect(Number(row.totalAmount)).toBe(1000);
    });

    it('should refuse an adjustment to a paid salary', async () => {
      const period = await payroll.calculate(storeId, MONTH);
      const bonus = { type: 'BONUS', amount: 100, description: 'b' } as any;
      const early = (await payroll.addAdjustment(storeId, period.id, {
        ...bonus,
        staffId,
      })) as any;
      await payroll.payOne(storeId, period.id, of(period).id);

      await expect(
        payroll.addAdjustment(storeId, period.id, { ...bonus, staffId }),
      ).rejects.toThrow(/already paid/i);
      await expect(
        payroll.addAdjustment(storeId, period.id, bonus),
      ).rejects.toThrow(/already paid/i);
      await expect(
        payroll.removeAdjustment(storeId, period.id, early.id),
      ).rejects.toThrow(/already paid/i);

      const after = await payroll.findOne(storeId, period.id);
      expect(Number(of(after).totalAmount)).toBe(1100);
      expect(of(after).adjustments).toHaveLength(1);
    });

    it('should adjust everyone still unpaid when no one is named', async () => {
      const cashier = await addStaff();
      const period = await payroll.calculate(storeId, MONTH);
      await payroll.payOne(storeId, period.id, of(period).id);

      await payroll.addAdjustment(storeId, period.id, {
        type: 'BONUS',
        amount: 100,
        description: 'b',
      } as any);

      const after = await payroll.findOne(storeId, period.id);
      expect(Number(of(after).totalAmount)).toBe(1000);
      expect(Number(of(after, cashier.id).totalAmount)).toBe(600);
    });

    it('should count both adjustments when two are added together', async () => {
      const period = await payroll.calculate(storeId, MONTH);
      const { id } = of(period);
      const add = () =>
        payroll.addAdjustment(storeId, period.id, {
          staffId,
          type: 'BONUS',
          amount: 100,
          description: 'b',
        } as any);

      await race(period.id, [add, add]);

      const after = await payroll.findOne(storeId, period.id);
      expect(Number(of(after).totalAmount)).toBe(1200);
      expect(Number(after.totalAmount)).toBe(1200);
    });

    it('should pay a salary once when it is paid twice together', async () => {
      const period = await payroll.calculate(storeId, MONTH);
      const { id } = of(period);

      const pay = () => payroll.payOne(storeId, period.id, id);
      const results = await race(period.id, [pay, pay]);

      expect(results.map((r) => r.status).sort()).toEqual([
        'fulfilled',
        'rejected',
      ]);
    });
  });

  describe('salaries as expenses', () => {
    const expenses = () =>
      prisma.expense.findMany({
        where: { storeId },
        orderBy: { amount: 'asc' },
      });

    it('should enter a paid salary among the expenses, once', async () => {
      const period = await payroll.calculate(storeId, MONTH);
      await payroll.payOne(storeId, period.id, of(period).id);
      await payroll.payAll(storeId, period.id); // nothing left to pay

      const rows = await expenses();
      expect(rows.map((e) => [e.category, Number(e.amount)])).toEqual([
        ['SALARY', 1000],
      ]);
      expect(rows[0].description).toBe('Зарплата за 03.2026');
    });

    it('should enter one sum, without names, when everyone is paid', async () => {
      await addStaff();
      const period = await payroll.calculate(storeId, MONTH);
      await payroll.payAll(storeId, period.id);

      const [expense, ...rest] = await expenses();
      expect(rest).toEqual([]);
      expect(Number(expense.amount)).toBe(1500);
      expect(expense.description).not.toContain('e2e');
    });

    it('should not enter an expense of nothing', async () => {
      await raise(0);
      const period = await payroll.calculate(storeId, MONTH);
      await payroll.payAll(storeId, period.id);

      expect(await expenses()).toEqual([]);
    });
  });

  describe('supplier debt', () => {
    let supplierId = '';
    beforeEach(async () => {
      const supplier = await prisma.supplier.create({
        data: { storeId, name: 'probe', debt: 100 },
      });
      supplierId = supplier.id;
    });

    const pay = (amount: number, localId?: string) =>
      suppliers.addPayment(storeId, supplierId, {
        amount,
        method: 'CASH',
        localId,
      } as any);
    const race = async (calls: (() => Promise<unknown>)[]) => {
      const running: Promise<unknown>[] = [];
      await prisma.$transaction(async (tx) => {
        await tx.$queryRaw`SELECT id FROM suppliers WHERE id = ${supplierId} FOR UPDATE`;
        for (const call of calls) {
          const p = call();
          p.catch(() => undefined);
          running.push(p);
          await pause();
        }
      });
      return Promise.allSettled(running);
    };

    it('should refuse a payment another one has just made unnecessary', async () => {
      const results = await race([() => pay(80), () => pay(80)]);

      expect(results.map((r) => r.status)).toEqual(['fulfilled', 'rejected']);
      const supplier = await prisma.supplier.findUniqueOrThrow({
        where: { id: supplierId },
        include: { supplierPayments: true },
      });
      expect(Number(supplier.debt)).toBe(20);
      expect(supplier.supplierPayments).toHaveLength(1);
    });

    it('should accept two payments the debt covers', async () => {
      const results = await race([() => pay(40), () => pay(60)]);

      expect(results.every((r) => r.status === 'fulfilled')).toBe(true);
      const supplier = await prisma.supplier.findUniqueOrThrow({
        where: { id: supplierId },
      });
      expect(Number(supplier.debt)).toBe(0);
    });
  });
});
