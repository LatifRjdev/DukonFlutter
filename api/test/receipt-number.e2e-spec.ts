import { Test } from '@nestjs/testing';
import { INestApplication } from '@nestjs/common';
import { PrismaService } from '../src/prisma/prisma.service';
import { SalesService } from '../src/modules/sales/sales.service';
import { AppModule } from '../src/app.module';

// Receipt numbers used to come from a Redis counter. A wiped Redis started
// again at 1, colliding with @@unique([storeId, receiptNo]) on every sale until
// it caught up; an unreachable one held each sale past its transaction timeout.
describe('Receipt numbers (e2e)', () => {
  let app: INestApplication;
  let prisma: PrismaService;
  let sales: SalesService;

  // '' rather than undefined: Prisma drops undefined filter fields, which
  // would turn the cleanup deletes into deletes of the whole table.
  let storeId = '';
  let userId = '';
  let productId = '';

  beforeAll(async () => {
    // Nothing listens here. Selling must not depend on it.
    process.env.REDIS_URL = 'redis://127.0.0.1:1';
    const moduleRef = await Test.createTestingModule({
      imports: [AppModule],
    }).compile();
    app = moduleRef.createNestApplication();
    await app.init();
    prisma = app.get(PrismaService);
    sales = app.get(SalesService);
  });

  beforeEach(async () => {
    const user = await prisma.user.create({
      data: {
        phone: `+99295${Date.now().toString().slice(-7)}`,
        password: 'x',
        name: 'receipt e2e',
      },
    });
    userId = user.id;
    const store = await prisma.store.create({
      data: { name: 'receipt e2e', ownerId: userId, category: 'OTHER' },
    });
    storeId = store.id;
    const product = await prisma.product.create({
      data: { storeId, name: 'probe', sellPrice: 10, quantity: 100 },
    });
    productId = product.id;
  });

  // The user row cascades to the store and everything beneath it.
  afterEach(async () => {
    if (userId) await prisma.user.deleteMany({ where: { id: userId } });
    userId = '';
  });

  afterAll(async () => {
    if (app) await app.close();
  });

  const sell = (quantity = 1) =>
    sales.create(storeId, {
      items: [{ productId, quantity }],
      paymentType: 'CASH',
      paidAmount: quantity * 10,
    } as any);

  it('should number sales in order when Redis is unreachable', async () => {
    expect((await sell()).receiptNo).toBe('R-000001');
    expect((await sell()).receiptNo).toBe('R-000002');
  });

  it('should give the number back when a sale fails after taking it', async () => {
    await sell();

    // Both sales want all 99 that are left. Holding the counter lets both see
    // the stock before either sells it, so the loser fails only once it has
    // its number.
    const running: Promise<unknown>[] = [];
    await prisma.$transaction(async (tx) => {
      await tx.$queryRaw`SELECT 1 FROM receipt_counters WHERE "storeId" = ${storeId} FOR UPDATE`;
      running.push(sell(99), sell(99));
      running.forEach((p) => p.catch(() => undefined));
      await new Promise((done) => setTimeout(done, 300));
    });
    const results = await Promise.allSettled(running);
    const failed = results.filter((r) => r.status === 'rejected');
    expect(failed).toHaveLength(1);
    expect(String(failed[0].reason)).toMatch(/just claimed the last units/);

    await prisma.product.update({
      where: { id: productId },
      data: { quantity: 1 },
    });
    expect((await sell()).receiptNo).toBe('R-000003');
  });

  it('should give simultaneous sales different numbers', async () => {
    const made = await Promise.all(Array.from({ length: 8 }, () => sell()));
    expect(made.map((s) => s.receiptNo).sort()).toEqual(
      Array.from({ length: 8 }, (_, i) => `R-00000${i + 1}`),
    );
  });
});
