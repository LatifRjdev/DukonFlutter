import 'reflect-metadata';
import { Test } from '@nestjs/testing';
import { FinancesService } from './finances.service';
import { PrismaService } from '../../prisma/prisma.service';
import { BalancePeriod } from './dto/balance-query.dto';

// Map-backed Prisma fake: financial aggregations must respect storeId
// (no cross-store leakage) and date-range bounds (gte/lte). The fake mimics
// Prisma's where filters precisely so we test the SERVICE behavior, not the
// shape of mock arguments.
function makePrismaFake() {
  type Sale = {
    id: string;
    storeId: string;
    status: string;
    total: number;
    paymentType: string;
    receiptNo: string;
    createdAt: Date;
    customer?: { name: string } | null;
  };
  type Expense = {
    id: string;
    storeId: string;
    category: string;
    amount: number;
    description?: string | null;
    date: Date;
  };
  type Customer = {
    id: string;
    storeId: string;
    name: string;
    phone?: string | null;
    debt: number;
    totalSpent: number;
  };
  type Supplier = {
    id: string;
    storeId: string;
    name: string;
    phone?: string | null;
    debt: number;
  };

  const sales = new Map<string, Sale>();
  const expenses = new Map<string, Expense>();
  const customers = new Map<string, Customer>();
  const suppliers = new Map<string, Supplier>();

  const inRange = (d: Date, gte?: Date, lte?: Date) => {
    const t = d.getTime();
    if (gte && t < gte.getTime()) return false;
    if (lte && t > lte.getTime()) return false;
    return true;
  };

  const filterSales = (where: any = {}) =>
    Array.from(sales.values()).filter((s) => {
      if (where.storeId && s.storeId !== where.storeId) return false;
      if (where.status?.in && !where.status.in.includes(s.status)) return false;
      if (
        where.createdAt &&
        !inRange(s.createdAt, where.createdAt.gte, where.createdAt.lte)
      )
        return false;
      return true;
    });

  const filterExpenses = (where: any = {}) =>
    Array.from(expenses.values()).filter((e) => {
      if (where.storeId && e.storeId !== where.storeId) return false;
      if (where.date && !inRange(e.date, where.date.gte, where.date.lte))
        return false;
      return true;
    });

  return {
    _sales: sales,
    _expenses: expenses,
    _customers: customers,
    _suppliers: suppliers,
    sale: {
      aggregate: jest.fn(async ({ where, _sum, _avg }: any = {}) => {
        const matched = filterSales(where);
        const totalSum = matched.reduce((s, x) => s + Number(x.total), 0);
        const avg = matched.length ? totalSum / matched.length : 0;
        return {
          _sum: { total: _sum?.total ? totalSum : 0, refundedAmount: 0 },
          _avg: _avg?.total ? { total: avg } : { total: 0 },
          _count: matched.length,
        };
      }),
      count: jest.fn(async ({ where }: any = {}) => filterSales(where).length),
      findMany: jest.fn(async ({ where, take = 5 }: any = {}) => {
        const matched = filterSales(where).sort(
          (a, b) => b.createdAt.getTime() - a.createdAt.getTime(),
        );
        return matched.slice(0, take);
      }),
    },
    expense: {
      aggregate: jest.fn(async ({ where }: any = {}) => {
        const matched = filterExpenses(where);
        const sum = matched.reduce((s, x) => s + Number(x.amount), 0);
        return { _sum: { amount: sum }, _count: matched.length };
      }),
      groupBy: jest.fn(async ({ where }: any = {}) => {
        const matched = filterExpenses(where);
        const byCat = new Map<string, { sum: number; count: number }>();
        for (const e of matched) {
          const slot = byCat.get(e.category) ?? { sum: 0, count: 0 };
          slot.sum += Number(e.amount);
          slot.count += 1;
          byCat.set(e.category, slot);
        }
        return Array.from(byCat.entries()).map(([category, v]) => ({
          category,
          _sum: { amount: v.sum },
          _count: v.count,
        }));
      }),
      findMany: jest.fn(async ({ where, take = 10 }: any = {}) => {
        const matched = filterExpenses(where).sort(
          (a, b) => b.date.getTime() - a.date.getTime(),
        );
        return matched.slice(0, take);
      }),
    },
    product: {
      count: jest.fn(async () => 0),
    },
    customer: {
      findMany: jest.fn(async ({ where }: any = {}) =>
        Array.from(customers.values()).filter(
          (c) =>
            c.storeId === where.storeId &&
            c.debt > (where.debt?.gt ?? -Infinity),
        ),
      ),
      aggregate: jest.fn(async ({ where }: any = {}) => {
        const matched = Array.from(customers.values()).filter(
          (c) =>
            c.storeId === where.storeId &&
            c.debt > (where.debt?.gt ?? -Infinity),
        );
        return {
          _sum: { debt: matched.reduce((s, c) => s + c.debt, 0) },
          _count: matched.length,
        };
      }),
    },
    supplier: {
      findMany: jest.fn(async ({ where }: any = {}) =>
        Array.from(suppliers.values()).filter(
          (s) =>
            s.storeId === where.storeId &&
            s.debt > (where.debt?.gt ?? -Infinity),
        ),
      ),
      aggregate: jest.fn(async ({ where }: any = {}) => {
        const matched = Array.from(suppliers.values()).filter(
          (s) =>
            s.storeId === where.storeId &&
            s.debt > (where.debt?.gt ?? -Infinity),
        );
        return {
          _sum: { debt: matched.reduce((sum, s) => sum + s.debt, 0) },
          _count: matched.length,
        };
      }),
    },
    saleItem: {
      groupBy: jest.fn(async () => []),
    },
    // getCreditsSummary reads the most recent payment per counterparty. No
    // seeded payments, so every counterparty reports null — which is the case
    // the UI has to render anyway.
    supplierPayment: {
      groupBy: jest.fn(async () => []),
    },
    // getSummary / getBalance use $queryRaw — return empty rows; tests below
    // focus on aggregate-driven fields rather than raw-query output.
    $queryRaw: jest.fn(async () => []),
  };
}

describe('FinancesService', () => {
  let service: FinancesService;
  let prisma: ReturnType<typeof makePrismaFake>;

  beforeEach(async () => {
    prisma = makePrismaFake();
    const moduleRef = await Test.createTestingModule({
      providers: [
        FinancesService,
        { provide: PrismaService, useValue: prisma },
      ],
    }).compile();
    service = moduleRef.get(FinancesService);
  });

  const seedSale = (s: Partial<any> = {}) => {
    const sale = {
      id: s.id ?? `sale-${prisma._sales.size + 1}`,
      storeId: 'store-A',
      status: 'COMPLETED',
      total: 100,
      paymentType: 'CASH',
      receiptNo: 'R-001',
      createdAt: new Date('2026-04-15T12:00:00Z'),
      customer: null,
      ...s,
    };
    prisma._sales.set(sale.id, sale as any);
    return sale;
  };

  const seedExpense = (e: Partial<any> = {}) => {
    const expense = {
      id: e.id ?? `exp-${prisma._expenses.size + 1}`,
      storeId: 'store-A',
      category: 'OTHER',
      amount: 50,
      description: null,
      date: new Date('2026-04-15T00:00:00Z'),
      ...e,
    };
    prisma._expenses.set(expense.id, expense as any);
    return expense;
  };

  describe('getOverview', () => {
    it('should include sales from earlier in the week when period=week, not just today (2026-09-22 dashboard bug: period selector had no effect)', async () => {
      const threeDaysAgo = new Date();
      threeDaysAgo.setDate(threeDaysAgo.getDate() - 3);
      seedSale({
        id: 'earlier-this-week',
        total: 400,
        createdAt: threeDaysAgo,
      });

      const result = await service.getOverview('store-A', {
        period: 'week',
      } as any);

      expect(result.todayRevenue).toBe(400);
      expect(result.todaySalesCount).toBe(1);
    });

    it('should include sales from earlier in the month when period=month, not just today', async () => {
      const twoWeeksAgo = new Date();
      twoWeeksAgo.setDate(twoWeeksAgo.getDate() - 14);
      seedSale({
        id: 'earlier-this-month',
        total: 250,
        createdAt: twoWeeksAgo,
      });

      const result = await service.getOverview('store-A', {
        period: 'month',
      } as any);

      expect(result.todayRevenue).toBe(250);
      expect(result.todaySalesCount).toBe(1);
    });

    it('should exclude a sale from 3 days ago when period=today (or omitted)', async () => {
      const threeDaysAgo = new Date();
      threeDaysAgo.setDate(threeDaysAgo.getDate() - 3);
      seedSale({
        id: 'earlier-this-week',
        total: 400,
        createdAt: threeDaysAgo,
      });

      const result = await service.getOverview('store-A', {
        period: 'today',
      } as any);

      expect(result.todayRevenue).toBe(0);
      expect(result.todaySalesCount).toBe(0);
    });

    it('should default to today when no period is given, matching prior behavior', async () => {
      const now = new Date();
      seedSale({ id: 'right-now', total: 75, createdAt: now });
      const threeDaysAgo = new Date();
      threeDaysAgo.setDate(threeDaysAgo.getDate() - 3);
      seedSale({
        id: 'earlier-this-week',
        total: 400,
        createdAt: threeDaysAgo,
      });

      const result = await service.getOverview('store-A', {} as any);

      expect(result.todayRevenue).toBe(75);
      expect(result.todaySalesCount).toBe(1);
    });

    it('should exclude sales from other stores', async () => {
      seedSale({
        id: 'a1',
        storeId: 'store-A',
        total: 100,
        createdAt: new Date(),
      });
      seedSale({
        id: 'b1',
        storeId: 'store-B',
        total: 9999,
        createdAt: new Date(),
      });

      const result = await service.getOverview('store-A', {
        period: 'month',
      } as any);

      expect(result.todayRevenue).toBe(100);
    });
  });

  describe('getDashboard', () => {
    it('should exclude sales from other stores when computing totalRevenue', async () => {
      seedSale({ id: 'a1', storeId: 'store-A', total: 100 });
      seedSale({ id: 'b1', storeId: 'store-B', total: 9999 });

      const result = await service.getDashboard('store-A', {
        startDate: '2026-04-01',
        endDate: '2026-04-30',
      } as any);

      expect(result.totalRevenue).toBe(100);
      expect(result.salesCount).toBe(1);
    });

    it('should compute profit as totalRevenue minus totalExpenses with decimal precision', async () => {
      seedSale({ total: 199.99 });
      seedSale({ total: 0.02 });
      seedExpense({ amount: 50.5 });
      seedExpense({ amount: 0.01 });

      const result = await service.getDashboard('store-A', {
        startDate: '2026-04-01',
        endDate: '2026-04-30',
      } as any);

      // 200.01 - 50.51 = 149.50 (allow tiny float epsilon)
      expect(result.totalRevenue).toBeCloseTo(200.01, 2);
      expect(result.totalExpenses).toBeCloseTo(50.51, 2);
      expect(result.profit).toBeCloseTo(149.5, 2);
    });

    it('should respect startDate/endDate filters when aggregating sales', async () => {
      seedSale({
        id: 'before',
        total: 1000,
        createdAt: new Date('2026-03-31T23:59:59Z'),
      });
      seedSale({
        id: 'inrange',
        total: 200,
        createdAt: new Date('2026-04-15T12:00:00Z'),
      });
      seedSale({
        id: 'after',
        total: 5000,
        createdAt: new Date('2026-05-01T00:00:01Z'),
      });

      const result = await service.getDashboard('store-A', {
        startDate: '2026-04-01T00:00:00Z',
        endDate: '2026-04-30T23:59:59Z',
      } as any);

      expect(result.totalRevenue).toBe(200);
    });

    it('should exclude non-COMPLETED sales when computing revenue', async () => {
      seedSale({ id: 'paid', total: 300, status: 'COMPLETED' });
      seedSale({ id: 'cancelled', total: 999, status: 'CANCELLED' });

      const result = await service.getDashboard('store-A', {
        startDate: '2026-04-01',
        endDate: '2026-04-30',
      } as any);

      expect(result.totalRevenue).toBe(300);
      expect(result.salesCount).toBe(1);
    });
  });

  describe('getCreditsSummary', () => {
    it('should exclude debts from other stores when computing receivables and payables', async () => {
      prisma._customers.set('c1', {
        id: 'c1',
        storeId: 'store-A',
        name: 'Alice',
        debt: 100,
        totalSpent: 0,
      } as any);
      prisma._customers.set('c2', {
        id: 'c2',
        storeId: 'store-B',
        name: 'Bob',
        debt: 5000,
        totalSpent: 0,
      } as any);
      prisma._suppliers.set('s1', {
        id: 's1',
        storeId: 'store-A',
        name: 'Sup A',
        debt: 40,
      } as any);
      prisma._suppliers.set('s2', {
        id: 's2',
        storeId: 'store-B',
        name: 'Sup B',
        debt: 9999,
      } as any);

      const result = await service.getCreditsSummary('store-A');

      expect(result.receivables.totalAmount).toBe(100);
      expect(result.receivables.count).toBe(1);
      expect(result.payables.totalAmount).toBe(40);
      expect(result.payables.count).toBe(1);
      expect(result.netPosition).toBe(60); // 100 - 40
    });
  });

  describe('getBalance', () => {
    it('should compute income, expenses, and profit for the month period when given store data', async () => {
      const recent = new Date();
      recent.setDate(recent.getDate() - 5);
      seedSale({ total: 500, createdAt: recent });
      seedExpense({ amount: 200, date: recent });

      const result = await service.getBalance('store-A', {
        period: BalancePeriod.MONTH,
      } as any);

      expect(result.income).toBe(500);
      expect(result.expenses).toBe(200);
      expect(result.profit).toBe(300);
      expect(result.currentBalance).toBe(300);
    });
  });
});

// The dashboard reads todayCost and todayExpenses; the API sent neither, so
// both cards rendered 0 for every store, always. With real expenses of 420 the
// card showed 0 — and the same screen showed a profit that already had those
// 420 deducted, so its own numbers did not add up.
//
// These cases pin exact figures rather than filter behavior, so they use a
// fixed-return fake instead of the map-backed one above: COGS comes from a
// $queryRaw aggregate, which the map-backed fake deliberately stubs as empty.
function makeFigurePrisma(opts: {
  revenue: number;
  expenses: number;
  cogs: number;
}) {
  return {
    sale: {
      aggregate: jest.fn(async () => ({
        _sum: { total: opts.revenue },
        _count: 3,
        _avg: { total: opts.revenue / 3 },
      })),
      count: jest.fn(async () => 3),
      findMany: jest.fn(async () => []),
    },
    expense: {
      aggregate: jest.fn(async () => ({ _sum: { amount: opts.expenses } })),
      groupBy: jest.fn(async () => []),
    },
    product: { count: jest.fn(async () => 10) },
    customer: { aggregate: jest.fn(async () => ({ _sum: { debt: 18 } })) },
    supplier: { aggregate: jest.fn(async () => ({ _sum: { debt: null } })) },
    saleItem: {
      groupBy: jest.fn(async () => []),
    },
    // One return serves every raw query the finance path issues: the low-stock
    // count, the by-day breakdowns (passed through untouched) and computeCogs.
    $queryRaw: jest.fn(async () => [
      { count: BigInt(0), cogs: String(opts.cogs) },
    ]),
  };
}

async function buildWithFigures(prisma: any): Promise<FinancesService> {
  const ref = await Test.createTestingModule({
    providers: [FinancesService, { provide: PrismaService, useValue: prisma }],
  }).compile();
  return ref.get(FinancesService);
}

describe('FinancesService.getOverview', () => {
  it('returns todayCost and todayExpenses, which the dashboard needs', async () => {
    const prisma = makeFigurePrisma({ revenue: 575, expenses: 420, cogs: 230 });
    const service = await buildWithFigures(prisma);

    const r: any = await service.getOverview('store-1', {
      period: 'today',
    } as any);

    expect(r.todayRevenue).toBe(575);
    expect(r.todayCost).toBe(230);
    expect(r.todayExpenses).toBe(420);
  });

  it('should send the debt totals the dashboard tiles read', async () => {
    const prisma = makeFigurePrisma({ revenue: 0, expenses: 0, cogs: 0 });
    const service = await buildWithFigures(prisma);

    const r: any = await service.getOverview('store-1', {
      period: 'today',
    } as any);

    // Field names are the app's: DashboardRemoteDatasource.
    expect(r.customerDebtsTotal).toBe(18);
    expect(r.supplierDebtsTotal).toBe(0);
  });

  it('reports profit net of BOTH cost of goods and expenses', async () => {
    // Previously todayProfit was revenue - expenses, ignoring COGS entirely.
    // The dashboard shows revenue above three cards (profit / cost / expenses),
    // so the numbers have to add up: 575 - 230 - 420 = -75.
    const prisma = makeFigurePrisma({ revenue: 575, expenses: 420, cogs: 230 });
    const service = await buildWithFigures(prisma);

    const r: any = await service.getOverview('store-1', {
      period: 'today',
    } as any);

    expect(r.todayProfit).toBe(-75);
    expect(r.todayRevenue - r.todayCost - r.todayExpenses).toBe(r.todayProfit);
  });
});

describe('FinancesService.getSummary', () => {
  it('returns cogs so the finance screen can show real gross profit', async () => {
    // The screen's «Валовая прибыль» rendered revenue - expenses because COGS
    // was absent from the whole finance path. Gross profit is revenue - COGS.
    const prisma = makeFigurePrisma({ revenue: 575, expenses: 420, cogs: 230 });
    const service = await buildWithFigures(prisma);

    const r: any = await service.getSummary('store-1', {
      period: 'month',
    } as any);

    expect(r.cogs).toBe(230);
  });
});

describe('FinancesService.getDashboard', () => {
  it('also returns cogs, since the finance screen loads from here first', async () => {
    // FinanceBloc calls getDashboard on open and getSummary on a period tap.
    // If only one carries cogs, gross profit is wrong on open and right after
    // a tap — which looks like a rendering glitch rather than a missing field.
    const prisma = makeFigurePrisma({ revenue: 575, expenses: 420, cogs: 230 });
    const service = await buildWithFigures(prisma);

    const r: any = await service.getDashboard('store-1', {
      period: 'month',
    } as any);

    expect(r.cogs).toBe(230);
  });

  // These assert the SQL the service SENDS, not what a database makes of it:
  // the fake stubs $queryRaw with a canned row. The behaviour of that SQL —
  // the join, the status filter, the refund term, the NULL-costPrice path — is
  // covered against a real Postgres in test/cogs.e2e-spec.ts. Keep both: these
  // run in the fast suite and catch the query losing its scoping; those catch
  // it computing the wrong number.
  const cogsQuery = (prisma: { $queryRaw: jest.Mock }) => {
    const call = prisma.$queryRaw.mock.calls.find((args: unknown[]) =>
      (args[0] as string[]).join('?').includes('costPrice'),
    );
    if (!call) throw new Error('no cost-of-goods query was issued');
    return {
      sql: (call[0] as string[]).join('?').replace(/\s+/g, ' '),
      params: call.slice(1),
    };
  };

  it('should report balance profit net of cost of goods, and the cash position gross of it', async () => {
    // Баланс used to show 655 where Главная showed 225 for the same store and
    // period — it computed income - expenses and ignored cost entirely.
    // currentBalance stays gross on purpose: the stock was paid for when it
    // was bought, so netting it off here would double-count the outflow.
    const prisma: any = makeFigurePrisma({
      revenue: 1075,
      expenses: 420,
      cogs: 430,
    });
    prisma.expense.findMany = jest.fn(async () => []);
    const service = await buildWithFigures(prisma);

    const r: any = await service.getBalance('store-1', {
      period: 'month',
    } as any);

    expect(r.income).toBe(1075);
    expect(r.expenses).toBe(420);
    expect(r.cogs).toBe(430);
    expect(r.profit).toBe(225);
    expect(r.currentBalance).toBe(655);
  });

  it('should use the same window for the balance screen as for the dashboard', async () => {
    // Баланс built its own range and zeroed the hours while getDateRange did
    // not, so its "month" started up to a day earlier than every other finance
    // screen's and the two could disagree at the edge of a period.
    const capture = (prisma: any) =>
      prisma.sale.aggregate.mock.calls[0][0].where.createdAt as {
        gte: Date;
        lte: Date;
      };

    const a: any = makeFigurePrisma({ revenue: 1, expenses: 0, cogs: 0 });
    a.expense.findMany = jest.fn(async () => []);
    await (await buildWithFigures(a)).getBalance('store-1', {
      period: 'month',
    } as any);

    const b: any = makeFigurePrisma({ revenue: 1, expenses: 0, cogs: 0 });
    await (await buildWithFigures(b)).getDashboard('store-1', {
      period: 'month',
    } as any);

    expect(capture(a).gte.getTime()).toBe(capture(b).gte.getTime());
  });

  // The app's "6 мес". Unknown here, it was answered with a month.
  it('should go back half a year when period=half_year', async () => {
    jest.useFakeTimers().setSystemTime(new Date(2026, 11, 30, 15));
    try {
      const service = await buildWithFigures(
        makeFigurePrisma({ revenue: 1, expenses: 0, cogs: 0 }),
      );
      const { startDate } = await service.getSummary('store-1', {
        period: 'half_year',
      });
      expect(startDate).toEqual(new Date(2026, 5, 30));
    } finally {
      jest.useRealTimers();
    }
  });

  it('should start every relative period at midnight', async () => {
    // A window that slides through the day drops a sale from exactly a month
    // ago as the clock advances.
    const prisma: any = makeFigurePrisma({ revenue: 1, expenses: 0, cogs: 0 });
    const service = await buildWithFigures(prisma);

    for (const period of ['week', 'month', 'half_year', 'year']) {
      prisma.sale.aggregate.mockClear();
      await service.getDashboard('store-1', { period } as any);
      const { gte } = prisma.sale.aggregate.mock.calls[0][0].where
        .createdAt as { gte: Date };
      expect([gte.getHours(), gte.getMinutes(), gte.getSeconds()]).toEqual([
        0, 0, 0,
      ]);
    }
  });

  it('should scope the cost of goods to one store when computing it', async () => {
    const prisma = makeFigurePrisma({ revenue: 575, expenses: 420, cogs: 230 });
    const service = await buildWithFigures(prisma);

    await service.getOverview('store-1', { period: 'today' } as any);

    const { sql, params } = cogsQuery(prisma);
    expect(sql).toContain('FROM sale_items si');
    expect(sql).toContain('JOIN sales s ON s.id = si."saleId"');
    expect(sql).toContain('s."storeId" = ?');
    expect(params[0]).toBe('store-1');
  });

  it('should exclude non-completed sales when computing the cost of goods', async () => {
    // Revenue uses the same filter. If one drifts, margins go wrong silently.
    const prisma = makeFigurePrisma({ revenue: 575, expenses: 420, cogs: 230 });
    const service = await buildWithFigures(prisma);

    await service.getOverview('store-1', { period: 'today' } as any);

    expect(cogsQuery(prisma).sql).toContain('s."status" IN ?');
  });

  it('should net refunded units out of the cost of goods', async () => {
    const prisma = makeFigurePrisma({ revenue: 575, expenses: 420, cogs: 230 });
    const service = await buildWithFigures(prisma);

    await service.getOverview('store-1', { period: 'today' } as any);

    expect(cogsQuery(prisma).sql).toContain(
      'SUM((si."quantity" - si."refundedQuantity") * si."costPrice")',
    );
  });

  it('should report zero cost of goods when no sale item carries a cost', async () => {
    // SUM over all-NULL costPrice returns NULL; COALESCE is what keeps the
    // response a number instead of null reaching the dashboard.
    const prisma = makeFigurePrisma({ revenue: 575, expenses: 420, cogs: 230 });
    prisma.$queryRaw = jest.fn(async () => [
      { count: BigInt(0), cogs: null },
    ]) as any;
    const service = await buildWithFigures(prisma);

    const r: any = await service.getOverview('store-1', {
      period: 'today',
    } as any);

    expect(r.todayCost).toBe(0);
  });
});
