import { Test } from '@nestjs/testing';
import { INestApplication } from '@nestjs/common';
import { PrismaService } from '../src/prisma/prisma.service';
import { InventoryCountsService } from '../src/modules/inventory-counts/inventory-counts.service';
import { SalesService } from '../src/modules/sales/sales.service';
import { AppModule } from '../src/app.module';

// The shop stays open while the shelves are counted. Applying used to write
// the counted number over the stock, so everything sold meanwhile came back.
describe('Inventory count while selling (e2e)', () => {
  let app: INestApplication;
  let prisma: PrismaService;
  let counts: InventoryCountsService;
  let sales: SalesService;

  // '' rather than undefined: Prisma drops undefined filter fields.
  let storeId = '';
  let userId = '';
  let bread = '';
  let milk = '';

  beforeAll(async () => {
    const moduleRef = await Test.createTestingModule({
      imports: [AppModule],
    }).compile();
    app = moduleRef.createNestApplication();
    await app.init();
    prisma = app.get(PrismaService);
    counts = app.get(InventoryCountsService);
    sales = app.get(SalesService);
  });

  beforeEach(async () => {
    const user = await prisma.user.create({
      data: {
        phone: `+99291${Date.now().toString().slice(-7)}`,
        password: 'x',
        name: 'inventory e2e',
      },
    });
    userId = user.id;
    storeId = (
      await prisma.store.create({
        data: { name: 'inventory e2e', ownerId: userId, category: 'OTHER' },
      })
    ).id;
    const make = async (name: string) =>
      (
        await prisma.product.create({
          data: { storeId, name, sellPrice: 10, quantity: 10 },
        })
      ).id;
    bread = await make('bread');
    milk = await make('milk');
  });

  // The user row cascades to the store and everything beneath it.
  afterEach(async () => {
    if (userId) await prisma.user.deleteMany({ where: { id: userId } });
    userId = '';
    storeId = '';
  });

  afterAll(async () => {
    if (app) await app.close();
  });

  const sell = (productId: string, quantity: number) =>
    sales.create(storeId, {
      items: [{ productId, quantity }],
      paymentType: 'CASH',
      paidAmount: 10 * quantity,
    } as any);
  const count = (id: string, productId: string, actualQty: number) =>
    counts.updateItems(storeId, id, { items: [{ productId, actualQty }] });
  const stock = async (id: string) =>
    Number(
      (await prisma.product.findUniqueOrThrow({ where: { id } })).quantity,
    );

  it('should keep a sale made after the shelf was counted', async () => {
    const { id } = await counts.create(storeId);
    await count(id, bread, 8); // two are missing
    await sell(bread, 3);
    await counts.apply(storeId, id);

    expect(await stock(bread)).toBe(5);
  });

  it('should not subtract a sale made before the shelf was counted', async () => {
    const { id } = await counts.create(storeId);
    await sell(bread, 3);
    const updated = await count(id, bread, 7); // exactly what is left
    expect(
      Number(updated.items.find((i) => i.productId === bread)?.expectedQty),
    ).toBe(7);
    await counts.apply(storeId, id);

    expect(await stock(bread)).toBe(7);
  });

  it('should not move the starting point when the same number is sent again', async () => {
    const { id } = await counts.create(storeId);
    await count(id, bread, 8);
    await sell(bread, 3);
    await count(id, bread, 8); // a retry, not a recount
    await counts.apply(storeId, id);

    expect(await stock(bread)).toBe(5);
  });

  it('should leave products nobody counted alone', async () => {
    const { id } = await counts.create(storeId);
    await count(id, bread, 9);
    await sell(milk, 4);
    await counts.apply(storeId, id);

    expect(await stock(milk)).toBe(6);
  });

  it('should apply the difference once when two people press the button', async () => {
    const { id } = await counts.create(storeId);
    await count(id, bread, 8);
    const results = await Promise.allSettled([
      counts.apply(storeId, id),
      counts.apply(storeId, id),
    ]);

    expect(results.filter((r) => r.status === 'fulfilled')).toHaveLength(1);
    expect(await stock(bread)).toBe(8);
  });

  it('should stop at zero rather than go below it', async () => {
    const { id } = await counts.create(storeId);
    await count(id, bread, 1); // nine are missing
    await sell(bread, 5);
    await counts.apply(storeId, id);

    expect(await stock(bread)).toBe(0);
  });

  it('should leave a trace of the correction in the product history', async () => {
    const { id } = await counts.create(storeId);
    await count(id, bread, 8); // two are missing
    await count(id, milk, 13); // three too many
    await counts.apply(storeId, id);

    const history = async (productId: string) =>
      (await prisma.stockMovement.findMany({ where: { productId } })).map(
        (m) => [m.type, Number(m.quantity)],
      );
    expect(await history(bread)).toEqual([['ADJUSTMENT', -2]]);
    expect(await history(milk)).toEqual([['ADJUSTMENT', 3]]);
  });

  it('should record only what was really taken off', async () => {
    const { id } = await counts.create(storeId);
    await count(id, bread, 1); // nine are missing
    await sell(bread, 5);
    await counts.apply(storeId, id);

    const [move] = await prisma.stockMovement.findMany({
      where: { productId: bread, type: 'ADJUSTMENT' },
    });
    expect(Number(move.quantity)).toBe(-5);
  });
});
