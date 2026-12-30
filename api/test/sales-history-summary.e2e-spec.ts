import { Test } from '@nestjs/testing';
import { INestApplication } from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { plainToInstance } from 'class-transformer';
import { PrismaService } from '../src/prisma/prisma.service';
import { FinancesService } from '../src/modules/finances/finances.service';
import { SalesService } from '../src/modules/sales/sales.service';
import { SaleQueryDto } from '../src/modules/sales/dto/sale-query.dto';
import { AppModule } from '../src/app.module';

// The history header used to add up only the rows the app had loaded, so a
// shop with more than one page of sales saw a fraction of its period.
describe('Sales history totals (e2e)', () => {
  let app: INestApplication;
  let prisma: PrismaService;
  let sales: SalesService;
  let finances: FinancesService;

  // '' rather than undefined: Prisma drops undefined filter fields.
  let storeId = '';
  let userId = '';

  const JUNE = {
    dateFrom: '2026-06-01T00:00:00.000Z',
    dateTo: '2026-06-30T23:59:59.999Z',
  };

  beforeAll(async () => {
    const moduleRef = await Test.createTestingModule({
      imports: [AppModule],
    }).compile();
    app = moduleRef.createNestApplication();
    await app.init();
    prisma = app.get(PrismaService);
    sales = app.get(SalesService);
    finances = app.get(FinancesService);
  });

  let seq = 0;
  const row = (
    over: Partial<Prisma.SaleCreateManyInput> = {},
  ): Prisma.SaleCreateManyInput => ({
    storeId,
    receiptNo: `H-${++seq}`,
    subtotal: 10.1,
    total: 10.1,
    paidAmount: 10.1,
    paymentType: 'CASH',
    // All at one moment: paging must not depend on distinct timestamps.
    createdAt: new Date('2026-06-15T09:00:00.000Z'),
    ...over,
  });

  beforeEach(async () => {
    const user = await prisma.user.create({
      data: {
        phone: `+99294${Date.now().toString().slice(-7)}`,
        password: 'x',
        name: 'history totals e2e',
      },
    });
    userId = user.id;
    const store = await prisma.store.create({
      data: { name: 'history totals e2e', ownerId: userId, category: 'OTHER' },
    });
    storeId = store.id;

    await prisma.sale.createMany({
      data: [
        ...Array.from({ length: 22 }, () => row()),
        row({
          total: 76.95,
          refundedAmount: 30.78,
          status: 'PARTIALLY_RETURNED',
          paymentType: 'CARD',
        }),
        row({ total: 50, refundedAmount: 50, status: 'RETURNED' }),
        row({ total: 20, status: 'CANCELLED' }),
        // Outside the period.
        row({ total: 1000, createdAt: new Date('2026-05-15T09:00:00.000Z') }),
      ],
    });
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

  const history = (query: object) =>
    sales.findAll(storeId, plainToInstance(SaleQueryDto, query));

  it('should sum the whole period on every page when it spans several', async () => {
    // 22 x 10.10 + (76.95 - 30.78)
    const whole = { count: 23, netRevenue: 268.37 };
    const first = await history(JUNE);
    const second = await history({ ...JUNE, page: 2 });

    expect(first.data).toHaveLength(20);
    expect(first.summary).toEqual(whole);
    expect(second.summary).toEqual(whole);
    // Still every receipt, returned ones included: the app pages by it.
    expect(first.total).toBe(25);
  });

  it('should list every sale exactly once across pages when timestamps are equal', async () => {
    const pages = await Promise.all(
      [1, 2, 3, 4, 5].map((page) => history({ ...JUNE, page, limit: 5 })),
    );
    const ids = pages.flatMap((p) => p.data.map((s) => s.id));
    expect(new Set(ids).size).toBe(25);
    expect(pages[0].data.map((s) => s.id)).toEqual(
      [...ids].sort().reverse().slice(0, 5),
    );
  });

  it('should sum only the matching sales when filtered', async () => {
    const card = await history({ ...JUNE, paymentType: 'CARD' });
    expect(card.summary).toEqual({ count: 1, netRevenue: 46.17 });

    const partly = await history({ ...JUNE, status: 'PARTIALLY_RETURNED' });
    expect(partly.summary).toEqual({ count: 1, netRevenue: 46.17 });

    // Listed, but nothing of it was kept.
    const returned = await history({ ...JUNE, status: 'RETURNED' });
    expect(returned.data).toHaveLength(1);
    expect(returned.summary).toEqual({ count: 0, netRevenue: 0 });

    const either = await history({
      ...JUNE,
      status: 'RETURNED,PARTIALLY_RETURNED',
    });
    expect(either.data).toHaveLength(2);
    expect(either.summary).toEqual({ count: 1, netRevenue: 46.17 });

    const none = await history({ ...JUNE, customerId: 'nobody' });
    expect(none.summary).toEqual({ count: 0, netRevenue: 0 });
  });

  it('should match the home page for the same period', async () => {
    const home = await finances.getDashboard(storeId, {
      startDate: JUNE.dateFrom,
      endDate: JUNE.dateTo,
    });
    const { summary } = await history(JUNE);
    expect(summary).toEqual({
      count: home.salesCount,
      netRevenue: home.totalRevenue,
    });
  });
});
