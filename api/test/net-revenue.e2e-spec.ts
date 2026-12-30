import { Test } from '@nestjs/testing';
import { INestApplication } from '@nestjs/common';
import { PrismaService } from '../src/prisma/prisma.service';
import { FinancesService } from '../src/modules/finances/finances.service';
import { ReportsService } from '../src/modules/reports/reports.service';
import { SalesService } from '../src/modules/sales/sales.service';
import { StaffService } from '../src/modules/staff/staff.service';
import { AppModule } from '../src/app.module';

// One returned loaf used to take the whole receipt out of revenue. Every
// screen has to show what was kept: the sale less what was handed back.
describe('Revenue net of returns (e2e)', () => {
  let app: INestApplication;
  let prisma: PrismaService;
  let finances: FinancesService;
  let reports: ReportsService;
  let sales: SalesService;
  let staffService: StaffService;

  // '' rather than undefined: Prisma drops undefined filter fields.
  let storeId = '';
  let userId = '';
  let staffId = '';
  let bread = '';
  let milk = '';

  beforeAll(async () => {
    const moduleRef = await Test.createTestingModule({
      imports: [AppModule],
    }).compile();
    app = moduleRef.createNestApplication();
    await app.init();
    prisma = app.get(PrismaService);
    finances = app.get(FinancesService);
    reports = app.get(ReportsService);
    sales = app.get(SalesService);
    staffService = app.get(StaffService);
  });

  beforeEach(async () => {
    const user = await prisma.user.create({
      data: {
        phone: `+99293${Date.now().toString().slice(-7)}`,
        password: 'x',
        name: 'net revenue e2e',
      },
    });
    userId = user.id;
    const store = await prisma.store.create({
      data: { name: 'net revenue e2e', ownerId: userId, category: 'OTHER' },
    });
    storeId = store.id;
    const staff = await prisma.staff.create({
      data: { storeId, userId, role: 'CASHIER' },
    });
    staffId = staff.id;
    const make = async (name: string, costPrice: number, sellPrice: number) =>
      (
        await prisma.product.create({
          data: { storeId, name, costPrice, sellPrice, quantity: 100 },
        })
      ).id;
    bread = await make('bread', 4, 10);
    milk = await make('milk', 5, 20);

    // 3 x 10 + 1 x 20 = 50, less 10% = 45. One loaf back: 9 refunded.
    const partial = await sell(
      [
        { productId: bread, quantity: 3 },
        { productId: milk, quantity: 1 },
      ],
      { paidAmount: 45, discount: 10, discountType: 'PERCENTAGE' },
    );
    await refund(partial, bread, 1);
    // Untouched: 2 x 20 = 40.
    await sell([{ productId: milk, quantity: 2 }], { paidAmount: 40 });
    // Returned in full: must count for nothing at all.
    const full = await sell([{ productId: bread, quantity: 5 }], {
      paidAmount: 50,
    });
    await refund(full, bread, 5);
  });

  // The user row cascades to the store and everything beneath it.
  afterEach(async () => {
    if (userId) await prisma.user.deleteMany({ where: { id: userId } });
    storeId = '';
    userId = '';
  });

  afterAll(async () => {
    if (app) await app.close();
  });

  const sell = (items: object[], extra: object) =>
    sales.create(storeId, {
      items,
      staffId,
      paymentType: 'CASH',
      ...extra,
    } as any);
  const refund = (sale: any, productId: string, quantity: number) =>
    sales.refund(storeId, sale.id, {
      items: [
        {
          saleItemId: sale.items.find((i: any) => i.productId === productId).id,
          quantity,
        },
      ],
    } as any);

  // (45 - 9) + 40, from two receipts
  const REVENUE = 76;
  // two loaves at 4, three milks at 5
  const COGS = 23;

  it('should keep the unreturned part on the home and finance screens', async () => {
    const overview = await finances.getOverview(storeId);
    expect(overview.todayRevenue).toBe(REVENUE);
    expect(overview.todayCost).toBe(COGS);
    expect(overview.todayProfit).toBe(REVENUE - COGS);
    expect(overview.todaySalesCount).toBe(2);

    const dashboard = await finances.getDashboard(storeId, {});
    expect(dashboard.totalRevenue).toBe(REVENUE);
    expect(dashboard.cogs).toBe(COGS);
    expect(dashboard.salesCount).toBe(2);
    expect(dashboard.averageCheck).toBe(REVENUE / 2);
    expect(dashboard.topProducts).toEqual([
      expect.objectContaining({ productId: milk, totalQuantity: 3 }),
      expect.objectContaining({
        productId: bread,
        totalQuantity: 2,
        // Two loaves at 10 on a receipt with 10% off.
        totalRevenue: 18,
      }),
    ]);
    // What the products brought in is what the shop took: no more, no less.
    expect(
      dashboard.topProducts.reduce((sum, p) => sum + p.totalRevenue, 0),
    ).toBe(REVENUE);

    const summary = (await finances.getSummary(storeId, {})) as any;
    expect(summary.salesByDay).toEqual([
      expect.objectContaining({ count: 2, revenue: REVENUE }),
    ]);

    const balance = (await finances.getBalance(storeId, {})) as any;
    expect(balance.income).toBe(REVENUE);
    expect(balance.profit).toBe(REVENUE - COGS);
    expect(
      balance.chartData.reduce((s: number, d: any) => s + Number(d.income), 0),
    ).toBe(REVENUE);
    expect(
      balance.recentTransactions.reduce((s: number, t: any) => s + t.amount, 0),
    ).toBe(REVENUE);
  });

  it('should say how much of a recent sale came back', async () => {
    const { recentSales } = await finances.getOverview(storeId);
    const rows = recentSales.map((s) => [
      s.status,
      s.total,
      (s as { refundedAmount?: number }).refundedAmount,
    ]);
    expect(rows).toEqual(
      expect.arrayContaining([
        ['PARTIALLY_RETURNED', 45, 9],
        ['COMPLETED', 40, 0],
        ['RETURNED', 50, 50],
      ]),
    );
  });

  // The app puts this answer in place of the row it had on screen.
  it('should name the customer and the cashier when a sale is refunded', async () => {
    const customer = await prisma.customer.create({
      data: { storeId, name: 'Firuz' },
    });
    const sale = await sell([{ productId: milk, quantity: 2 }], {
      paidAmount: 40,
      customerId: customer.id,
    });
    expect(await refund(sale, milk, 1)).toMatchObject({
      customer: { name: 'Firuz' },
      staff: { user: { name: expect.any(String) } },
    });
  });

  it('should show the same figures in every report', async () => {
    const report = await reports.getSalesReport(storeId, {});
    expect(report.totalRevenue).toBe(REVENUE);
    expect(report.totalCount).toBe(2);
    expect(report.avgCheck).toBe(REVENUE / 2);
    expect(report.byDate).toEqual([
      expect.objectContaining({ count: 2, revenue: REVENUE, avgCheck: 38 }),
    ]);
    expect(report.channelBreakdown).toEqual([
      { channel: 'IN_STORE', revenue: REVENUE, count: 2 },
    ]);
    expect(report.topProducts.map((p) => [p.productId, p.totalQty])).toEqual([
      [milk, 3],
      [bread, 2],
    ]);

    const profit = await reports.getProfitReport(storeId, {});
    expect(profit.income).toBe(REVENUE);
    expect(profit.cogs).toBe(COGS);

    const products = await reports.getProductsReport(storeId, {});
    expect(products.topByRevenue).toEqual([
      expect.objectContaining({ productId: milk, totalRevenue: 58 }),
      expect.objectContaining({ productId: bread, totalRevenue: 18 }),
    ]);
    expect(products.deadStock).toEqual([]);

    const byStaff = await reports.getStaffReport(storeId, {});
    expect(byStaff.byStaff).toEqual([
      expect.objectContaining({
        staffId,
        salesCount: 2,
        totalRevenue: REVENUE,
        avgCheck: REVENUE / 2,
      }),
    ]);
  });

  it('should show the cashier what they really sold today', async () => {
    const [me] = await staffService.findAll(storeId);
    expect(me.todaySalesTotal).toBe(REVENUE);
    expect(me.todaySalesCount).toBe(2);
  });

  it('should not list a product whose every unit came back', async () => {
    const tea = await prisma.product.create({
      data: { storeId, name: 'tea', sellPrice: 500, quantity: 5 },
    });
    const sale = await sell(
      [
        { productId: tea.id, quantity: 1 },
        { productId: milk, quantity: 1 },
      ],
      { paidAmount: 520 },
    );
    await refund(sale, tea.id, 1);

    const report = await reports.getSalesReport(storeId, {});
    expect(report.topProducts.map((p) => p.productId)).toEqual([milk, bread]);
  });
});
