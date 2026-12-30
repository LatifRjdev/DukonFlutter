import { Test } from '@nestjs/testing';
import { INestApplication } from '@nestjs/common';
import { plainToInstance } from 'class-transformer';
import { PrismaService } from '../src/prisma/prisma.service';
import { ProductsService } from '../src/modules/products/products.service';
import { CustomersService } from '../src/modules/customers/customers.service';
import { SuppliersService } from '../src/modules/suppliers/suppliers.service';
import { FinancesService } from '../src/modules/finances/finances.service';
import { ExpensesService } from '../src/modules/expenses/expenses.service';
import { ProductQueryDto } from '../src/modules/products/dto/product-query.dto';
import { ExpenseQueryDto } from '../src/modules/expenses/dto/expense-query.dto';
import { AppModule } from '../src/app.module';

// The app added up only the 20 rows it had loaded, so a shop with 67 products
// saw 420 of stock instead of 5 686,50. The list says what the whole of it
// comes to, and filters it, so that a page is never mistaken for the total.
describe('List totals (e2e)', () => {
  let app: INestApplication;
  let prisma: PrismaService;

  // '' rather than undefined: Prisma drops undefined filter fields.
  let storeId = '';
  let userId = '';

  beforeAll(async () => {
    const moduleRef = await Test.createTestingModule({
      imports: [AppModule],
    }).compile();
    app = moduleRef.createNestApplication();
    await app.init();
    prisma = app.get(PrismaService);
  });

  beforeEach(async () => {
    const user = await prisma.user.create({
      data: {
        phone: `+99298${Date.now().toString().slice(-7)}`,
        password: 'x',
        name: 'list totals e2e',
      },
    });
    userId = user.id;
    const store = await prisma.store.create({
      data: { name: 'list totals e2e', ownerId: userId, category: 'OTHER' },
    });
    storeId = store.id;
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

  describe('products', () => {
    const list = (query: Record<string, unknown> = {}) =>
      app
        .get(ProductsService)
        .findAll(storeId, plainToInstance(ProductQueryDto, query));

    beforeEach(async () => {
      const product = (
        name: string,
        quantity: number,
        minQuantity: number,
      ) => ({
        storeId,
        name,
        costPrice: 1.5,
        sellPrice: 2.25,
        quantity,
        minQuantity,
      });
      await prisma.product.createMany({
        data: [
          ...Array.from({ length: 25 }, (_, i) => product(`Товар ${i}`, 10, 5)),
          product('Мало', 3, 5),
          product('Нет', 0, 5),
          { ...product('Удалён', 100, 0), isActive: false },
        ],
      });
    });

    it('should count sold-out products among those to restock on the home page', async () => {
      const home = await app.get(FinancesService).getOverview(storeId);

      expect(home.lowStockProducts).toBe(2);
      // The tile opens this very list.
      expect((await list({ stock: 'attention' })).total).toBe(2);
    });

    it('should value the whole catalogue when only a page is returned', async () => {
      const page = await list();

      expect(page.data).toHaveLength(20);
      expect(page.total).toBe(27);
      // 253 units.
      expect(Number(page.summary?.stockValue)).toBe(569.25);
      expect(Number(page.summary?.stockCost)).toBe(379.5);
    });

    it('should value only what was searched for', async () => {
      const page = await list({ search: 'мало' });

      expect(Number(page.summary?.stockValue)).toBe(6.75);
    });

    it.each([
      ['in', 26],
      ['low', 1],
      ['out', 1],
      ['attention', 2],
    ])('should filter by stock %s on the server', async (stock, total) => {
      expect((await list({ stock })).total).toBe(total);
    });

    it('should combine a stock filter with a search', async () => {
      const page = await list({ stock: 'attention', search: 'нет' });

      expect(page.data.map((p) => p.name)).toEqual(['Нет']);
    });
  });

  describe('customers', () => {
    const list = (...args: unknown[]) =>
      (app.get(CustomersService).findAll as any).call(
        app.get(CustomersService),
        storeId,
        ...args,
      );

    beforeEach(async () => {
      const long = new Date('2026-01-01T00:00:00.000Z');
      await prisma.customer.createMany({
        data: [
          ...Array.from({ length: 25 }, (_, i) => ({
            storeId,
            name: `Клиент ${i}`,
            debt: 2.5,
            createdAt: long,
          })),
          { storeId, name: 'Новый' },
          { storeId, name: 'Большой', totalSpent: 50001, createdAt: long },
          { storeId, name: 'Баллы', loyaltyPoints: 1001, createdAt: long },
        ],
      });
    });

    it('should add up the debt of everyone', async () => {
      const page = await list();

      expect(page.total).toBe(28);
      expect(Number(page.summary.debt)).toBe(62.5);
    });

    it.each([
      ['debt', 25],
      ['vip', 2],
      ['new', 1],
    ])('should filter by %s on the server', async (filter, total) => {
      const page = await list(1, 20, undefined, filter);

      expect(page.total).toBe(total);
    });

    it('should combine a filter with a search', async () => {
      const page = await list(1, 20, 'балл', 'vip');

      expect(page.data.map((c: any) => c.name)).toEqual(['Баллы']);
    });
  });

  it('should add up what is owed to every supplier', async () => {
    await prisma.supplier.createMany({
      data: Array.from({ length: 25 }, (_, i) => ({
        storeId,
        name: `Поставщик ${i}`,
        debt: 10.1,
      })),
    });

    const page = await app.get(SuppliersService).findAll(storeId);

    expect(page.data).toHaveLength(20);
    expect(Number(page.summary.debt)).toBe(252.5);
  });

  it('should add up every expense of the period', async () => {
    await prisma.expense.createMany({
      data: Array.from({ length: 25 }, (_, i) => ({
        storeId,
        category: i === 0 ? 'RENT' : 'OTHER',
        amount: 10.15,
        date: new Date(`2026-06-${String(i + 1).padStart(2, '0')}T12:00:00Z`),
      })),
    });
    const list = (query: Record<string, unknown>) =>
      app
        .get(ExpensesService)
        .findAll(storeId, plainToInstance(ExpenseQueryDto, query));

    expect(Number((await list({})).summary.amount)).toBe(253.75);
    expect(Number((await list({ category: 'RENT' })).summary.amount)).toBe(
      10.15,
    );
    expect(
      Number(
        (await list({ startDate: '2026-06-24T00:00:00.000Z' })).summary.amount,
      ),
    ).toBe(20.3);
  });

  it('should enter an expense once when the phone sends it again', async () => {
    const expenses = app.get(ExpensesService);
    const dto = { category: 'RENT', amount: 100, localId: 'phone-1' } as any;

    const [first, again] = [
      await expenses.create(storeId, dto),
      await expenses.create(storeId, dto),
    ];

    expect(again.id).toBe(first.id);
    expect(await prisma.expense.count({ where: { storeId } })).toBe(1);
  });
});
