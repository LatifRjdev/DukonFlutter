import { Test } from '@nestjs/testing';
import { INestApplication } from '@nestjs/common';
import request from 'supertest';
import { AllExceptionsFilter } from '../src/common/filters/http-exception.filter';
import { TransformInterceptor } from '../src/common/interceptors/transform.interceptor';
import { RuValidationPipe } from '../src/common/pipes/ru-validation-pipe';
import { PrismaService } from '../src/prisma/prisma.service';
import { AuthService } from '../src/modules/auth/auth.service';
import { EcommerceOrdersService } from '../src/modules/ecommerce/ecommerce-orders.service';
import { EcommerceOutboundService } from '../src/modules/ecommerce/ecommerce-outbound.service';
import { FinancesService } from '../src/modules/finances/finances.service';
import { InventoryCountsService } from '../src/modules/inventory-counts/inventory-counts.service';
import { ProductsService } from '../src/modules/products/products.service';
import { ReportsService } from '../src/modules/reports/reports.service';
import { ShiftsService } from '../src/modules/shifts/shifts.service';
import { AppModule } from '../src/app.module';

// Sugar, rice and fabric are sold by the gram and the centimetre. Quantities
// were whole numbers, so 1.5 kg could not be received, sold or returned.
describe('Goods sold by weight (e2e)', () => {
  let app: INestApplication;
  let prisma: PrismaService;

  // '' rather than undefined: Prisma drops undefined filter fields.
  let storeId = '';
  let userId = '';
  let token = '';
  let sugar = '';
  let lamp = '';

  beforeAll(async () => {
    const moduleRef = await Test.createTestingModule({
      imports: [AppModule],
    }).compile();
    app = moduleRef.createNestApplication();
    app.useGlobalPipes(new RuValidationPipe());
    app.useGlobalFilters(new AllExceptionsFilter());
    app.useGlobalInterceptors(new TransformInterceptor());
    await app.init();
    prisma = app.get(PrismaService);
  });

  beforeEach(async () => {
    const phone = `+99277${Date.now().toString().slice(-7)}`;
    token = (
      await app.get(AuthService).register({
        phone,
        password: 'Probe-2026-x',
        name: 'weighed goods e2e',
      } as any)
    ).accessToken;
    userId = (await prisma.user.findUniqueOrThrow({ where: { phone } })).id;
    const store = await prisma.store.create({
      data: {
        name: 'weighed goods e2e',
        ownerId: userId,
        category: 'OTHER',
        staff: { create: { userId, role: 'OWNER' } },
      },
    });
    storeId = store.id;
    const make = async (data: object) =>
      (await prisma.product.create({ data: { storeId, ...data } as any })).id;
    sugar = await make({
      name: 'Сахар',
      unit: 'KG',
      sellPrice: 12.5,
      costPrice: 10,
      quantity: 10.5,
      minQuantity: 9.5,
    });
    lamp = await make({ name: 'Лампа', sellPrice: 7, quantity: 10 });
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

  const call = (method: 'get' | 'post' | 'put', path: string, body?: object) =>
    request(app.getHttpServer())
      [method](`/stores/${storeId}${path}`)
      .set('Authorization', `Bearer ${token}`)
      .send(body);
  const sell = (
    items: { productId: string; quantity: number }[],
    paidAmount: number,
    extra: object = {},
  ) =>
    call('post', '/sales', {
      items,
      paidAmount,
      paymentType: 'CASH',
      ...extra,
    });
  const stock = async (id: string) =>
    Number(
      (await prisma.product.findUniqueOrThrow({ where: { id } })).quantity,
    );

  describe('products', () => {
    it('should create a product with a fraction in stock and answer in numbers', async () => {
      const made = await call('post', '/products', {
        name: 'Рис',
        sellPrice: 9,
        unit: 'KG',
        quantity: 10.5,
        minQuantity: 0.25,
      });

      expect(made.status).toBe(201);
      expect(made.body).toMatchObject({ quantity: 10.5, minQuantity: 0.25 });
      const read = await call('get', `/products/${made.body.id}`);
      expect(read.body.quantity).toBe(10.5);
    });

    it.each([
      [{ quantity: 1.5 }, '1.5 PCS'],
      [{ quantity: 2, minQuantity: 0.5 }, '0.5 PCS'],
    ])('should refuse %o of a lamp', async (extra, shown) => {
      const made = await call('post', '/products', {
        name: 'Лампа 2',
        sellPrice: 7,
        ...extra,
      });

      expect(made.status).toBe(400);
      expect(made.body.code).toBe('QUANTITY_NOT_WHOLE');
      expect(String(made.body.message)).toContain(shown);
    });

    it('should refuse a fraction when a lamp is edited', async () => {
      const edited = await call('put', `/products/${lamp}`, { quantity: 9.5 });

      expect([edited.status, edited.body.code]).toEqual([
        400,
        'QUANTITY_NOT_WHOLE',
      ]);
      expect(await stock(lamp)).toBe(10);
    });

    it('should not turn 10,5 kg into pieces', async () => {
      const edited = await call('put', `/products/${sugar}`, { unit: 'PCS' });

      expect([edited.status, edited.body.code]).toEqual([
        400,
        'UNIT_NEEDS_WHOLE_STOCK',
      ]);

      // With whole numbers sent along there is nothing left to lose.
      const whole = await call('put', `/products/${sugar}`, {
        unit: 'PCS',
        quantity: 10,
        minQuantity: 9,
      });
      expect([whole.status, whole.body.unit]).toEqual([200, 'PCS']);
    });

    it('should not call 10,5 low when the minimum is 9,5', async () => {
      const low = await call('get', '/products?lowStock=true');
      expect(low.body.data).toEqual([]);

      await prisma.product.update({
        where: { id: sugar },
        data: { quantity: 9.25 },
      });
      const now = await call('get', '/products?lowStock=true');
      expect(now.body.data.map((p: any) => p.name)).toEqual(['Сахар']);
    });

    it('should value a fraction of stock', async () => {
      const all = await call('get', '/products');

      // 10,5 × 12,50 + 10 × 7
      expect(all.body.summary.stockValue).toBe(201.25);
    });
  });

  describe('stock movements', () => {
    const move = (productId: string, body: object) =>
      call('post', `/products/${productId}/stock-movements`, {
        productId,
        ...body,
      });

    it('should receive 10,5 kg and keep what it cost', async () => {
      const moved = await move(sugar, {
        type: 'PURCHASE',
        quantity: 10.5,
        unitCost: 9.99,
      });

      expect(moved.status).toBe(201);
      expect(moved.body.quantity).toBe(10.5);
      // 104.895 to the nearest diram.
      expect(moved.body.totalCost).toBe(104.9);
      expect(await stock(sugar)).toBe(21);
    });

    it('should write off to the last gram and no further', async () => {
      expect(
        (await move(sugar, { type: 'WRITE_OFF', quantity: 10.501 })).status,
      ).toBe(409);
      expect(
        (await move(sugar, { type: 'WRITE_OFF', quantity: 10.5 })).status,
      ).toBe(201);
      expect(await stock(sugar)).toBe(0);
    });

    it('should refuse half a lamp', async () => {
      const moved = await move(lamp, { type: 'PURCHASE', quantity: 0.5 });

      expect([moved.status, moved.body.code]).toEqual([
        400,
        'QUANTITY_NOT_WHOLE',
      ]);
      expect(await stock(lamp)).toBe(10);
    });
  });

  describe('sale', () => {
    it('should sell 1,5 kg next to whole lamps', async () => {
      const sold = await sell(
        [
          { productId: sugar, quantity: 1.5 },
          { productId: lamp, quantity: 2 },
        ],
        32.75,
      );

      expect(sold.status).toBe(201);
      expect([sold.body.total, sold.body.change]).toEqual([32.75, 0]);
      const line = (name: string) =>
        sold.body.items.find((i: any) => i.productName === name);
      expect(line('Сахар')).toMatchObject({
        quantity: 1.5,
        unit: 'KG',
        total: 18.75,
      });
      expect(line('Лампа')).toMatchObject({ quantity: 2, unit: 'PCS' });
      expect([await stock(sugar), await stock(lamp)]).toEqual([9, 8]);
      const history = await call('get', '/sales');
      expect(
        history.body.data[0].items.map((i: any) => [i.quantity, i.unit]).sort(),
      ).toEqual([
        [1.5, 'KG'],
        [2, 'PCS'],
      ]);
    });

    it('should round each line so that the receipt adds up', async () => {
      const rice = (
        await prisma.product.create({
          data: {
            storeId,
            name: 'Рис',
            unit: 'KG',
            sellPrice: 9.99,
            quantity: 5,
          },
        })
      ).id;
      await prisma.product.update({
        where: { id: sugar },
        data: { sellPrice: 9.99 },
      });

      // 13.31667 each: 26.64 by lines, 26.63 if only the sum were rounded.
      const sold = await sell(
        [
          { productId: sugar, quantity: 1.333 },
          { productId: rice, quantity: 1.333 },
        ],
        26.64,
      );

      expect(sold.status).toBe(201);
      expect(sold.body.items.map((i: any) => i.total)).toEqual([13.32, 13.32]);
      expect([sold.body.subtotal, sold.body.total, sold.body.change]).toEqual([
        26.64, 26.64, 0,
      ]);
    });

    it('should sell 9,5 of 10,5 and refuse more than is left', async () => {
      const refused = await sell([{ productId: sugar, quantity: 10.501 }], 200);
      expect(refused.status).toBe(400);
      // The app reads the number out of this text.
      expect(refused.body.message).toEqual([
        'Insufficient stock for Сахар. Available: 10.5',
      ]);

      expect(
        (await sell([{ productId: sugar, quantity: 9.5 }], 118.75)).status,
      ).toBe(201);
      expect(await stock(sugar)).toBe(1);
    });

    it('should empty the shelf exactly', async () => {
      await prisma.product.update({
        where: { id: sugar },
        data: { quantity: 0.3 },
      });
      for (let i = 0; i < 3; i++) {
        expect(
          (await sell([{ productId: sugar, quantity: 0.1 }], 1.25)).status,
        ).toBe(201);
      }

      expect(await stock(sugar)).toBe(0);
    });

    it('should refuse half a lamp and grams of a gram', async () => {
      const half = await sell([{ productId: lamp, quantity: 1.5 }], 100);
      expect([half.status, half.body.code]).toEqual([
        400,
        'QUANTITY_NOT_WHOLE',
      ]);
      for (const quantity of [0, -1, 1.0005]) {
        expect((await sell([{ productId: sugar, quantity }], 100)).status).toBe(
          400,
        );
      }
      expect([await stock(sugar), await stock(lamp)]).toEqual([10.5, 10]);
    });

    it('should keep the unit on the receipt when the product changes', async () => {
      const { body } = await sell([{ productId: sugar, quantity: 1 }], 12.5);
      await call('put', `/products/${sugar}`, {
        unit: 'PACK',
        quantity: 9,
        minQuantity: 1,
      });

      const read = await call('get', `/sales/${body.id}`);
      expect(read.body.items[0].unit).toBe('KG');
    });
  });

  describe('refund', () => {
    const refund = (saleId: string, saleItemId: string, quantity: number) =>
      call('post', `/sales/${saleId}/refund`, {
        items: [{ saleItemId, quantity }],
      });

    it('should take back 0,5 of 1,5 and then the rest', async () => {
      const { body: sale } = await sell(
        [{ productId: sugar, quantity: 1.5 }],
        18.75,
      );
      const item = sale.items[0].id;

      const first = await refund(sale.id, item, 0.5);
      expect(first.status).toBe(201);
      expect(first.body).toMatchObject({
        status: 'PARTIALLY_RETURNED',
        refundedAmount: 6.25,
      });
      expect(first.body.items[0]).toMatchObject({
        quantity: 1.5,
        refundedQuantity: 0.5,
      });
      expect(await stock(sugar)).toBe(9.5);

      const tooMuch = await refund(sale.id, item, 1.001);
      expect(tooMuch.status).toBe(400);

      const rest = await refund(sale.id, item, 1);
      expect(rest.body).toMatchObject({
        status: 'RETURNED',
        refundedAmount: 18.75,
      });
      expect(await stock(sugar)).toBe(10.5);
    });

    it('should not call 9,5 of 10,5 a full return', async () => {
      const { body: sale } = await sell(
        [{ productId: sugar, quantity: 10.5 }],
        131.25,
      );

      const back = await refund(sale.id, sale.items[0].id, 9.5);

      expect(back.body.status).toBe('PARTIALLY_RETURNED');
      expect(back.body.refundedAmount).toBe(118.75);
    });

    it('should give back exactly what was paid when returned in thirds', async () => {
      await prisma.product.update({
        where: { id: sugar },
        data: { sellPrice: 6.67 },
      });
      const { body: sale } = await sell(
        [{ productId: sugar, quantity: 1.5 }],
        10.01,
      );
      expect(sale.total).toBe(10.01);

      let last: any;
      for (let i = 0; i < 3; i++) {
        last = await refund(sale.id, sale.items[0].id, 0.5);
      }

      expect(last.body).toMatchObject({
        status: 'RETURNED',
        refundedAmount: 10.01,
      });
    });

    it('should refuse half a lamp back', async () => {
      const { body: sale } = await sell([{ productId: lamp, quantity: 2 }], 14);

      const back = await refund(sale.id, sale.items[0].id, 0.5);

      expect([back.status, back.body.code]).toEqual([
        400,
        'QUANTITY_NOT_WHOLE',
      ]);
      expect(await stock(lamp)).toBe(8);
    });
  });

  describe('inventory count', () => {
    it('should put the counted 8,75 kg into stock', async () => {
      const counts = app.get(InventoryCountsService);
      const { id } = await counts.create(storeId);
      await counts.updateItems(storeId, id, {
        items: [{ productId: sugar, actualQty: 8.75 }],
      });
      await sell([{ productId: sugar, quantity: 0.5 }], 6.25);
      // The same number again is a retry and moves nothing.
      await counts.updateItems(storeId, id, {
        items: [{ productId: sugar, actualQty: 8.75 }],
      });
      await counts.apply(storeId, id);

      expect(await stock(sugar)).toBe(8.25);
      const moves = await prisma.stockMovement.findMany({
        where: { productId: sugar, type: 'ADJUSTMENT' },
      });
      expect(moves.map((m) => Number(m.quantity))).toEqual([-1.75]);
    });

    it('should stop at zero when more is missing than is left', async () => {
      const counts = app.get(InventoryCountsService);
      const { id } = await counts.create(storeId);
      await counts.updateItems(storeId, id, {
        items: [{ productId: sugar, actualQty: 0.5 }],
      });
      await sell([{ productId: sugar, quantity: 9.75 }], 121.88);
      await counts.apply(storeId, id);

      expect(await stock(sugar)).toBe(0);
      const move = await prisma.stockMovement.findFirstOrThrow({
        where: { productId: sugar, type: 'ADJUSTMENT' },
      });
      expect(Number(move.quantity)).toBe(-0.75);
    });

    it('should refuse half a lamp counted', async () => {
      const counts = app.get(InventoryCountsService);
      const { id } = await counts.create(storeId);

      await expect(
        counts.updateItems(storeId, id, {
          items: [{ productId: lamp, actualQty: 9.5 }],
        }),
      ).rejects.toMatchObject({ response: { code: 'QUANTITY_NOT_WHOLE' } });
    });
  });

  describe('webshop', () => {
    const order = (extra: object) =>
      (app.get(EcommerceOrdersService) as any).createOrder(storeId, {
        event: 'order.created',
        externalOrderId: 'W-1',
        customer: { name: 'Site', phone: '+992900000001' },
        ...extra,
      });

    beforeEach(async () => {
      await prisma.externalProductMapping.createMany({
        data: [
          { storeId, productId: sugar, externalProductId: 'ext-sugar' },
          { storeId, productId: lamp, externalProductId: 'ext-lamp' },
        ],
      });
      await prisma.subscription.upsert({
        where: { storeId },
        update: {},
        create: {
          storeId,
          plan: 'PREMIUM',
          status: 'ACTIVE',
          currentPeriodStart: new Date(),
          currentPeriodEnd: new Date(Date.now() + 86_400_000),
        } as any,
      });
    });

    it('should take an order for 9,5 kg and give back what a cancel returns', async () => {
      const sale = await order({
        items: [{ externalProductId: 'ext-sugar', quantity: 9.5 }],
        totalAmount: 118.75,
      });

      expect(Number(sale.total)).toBe(118.75);
      expect(sale.items[0].unit).toBe('KG');
      expect(await stock(sugar)).toBe(1);

      await call('post', `/sales/${sale.id}/refund`, {
        items: [{ saleItemId: sale.items[0].id, quantity: 0.5 }],
      });
      await (app.get(EcommerceOrdersService) as any).cancelOrder(
        storeId,
        'W-1',
      );
      expect(await stock(sugar)).toBe(10.5);
    });

    it('should accept a total that the site rounded once', async () => {
      await prisma.product.update({
        where: { id: sugar },
        data: { sellPrice: 9.99 },
      });
      const items = [
        { externalProductId: 'ext-sugar', quantity: 1.333 },
        { externalProductId: 'ext-rice', quantity: 1.333 },
      ];
      const rice = await prisma.product.create({
        data: {
          storeId,
          name: 'Рис',
          unit: 'KG',
          sellPrice: 9.99,
          quantity: 5,
        },
      });
      await prisma.externalProductMapping.create({
        data: { storeId, productId: rice.id, externalProductId: 'ext-rice' },
      });

      await expect(order({ items, totalAmount: 26.6 })).rejects.toThrow(
        'does not match',
      );
      // 26.63334 in all; by lines it is 13.32 twice.
      const sale = await order({ items, totalAmount: 26.63 });
      expect(Number(sale.total)).toBe(26.64);
    });

    it('should refuse an order for half a lamp', async () => {
      await expect(
        order({
          items: [{ externalProductId: 'ext-lamp', quantity: 0.5 }],
          totalAmount: 3.5,
        }),
      ).rejects.toMatchObject({ response: { code: 'QUANTITY_NOT_WHOLE' } });
    });

    it('should tell the site the stock as a number', async () => {
      await prisma.ecommerceIntegration.create({
        data: {
          storeId,
          enabled: true,
          outboundWebhookUrl: 'https://shop.example/stock',
          apiKey: `weighed-${storeId}`,
        },
      });
      const sent = jest
        .spyOn(global, 'fetch')
        .mockResolvedValue(new Response(null, { status: 200 }));
      try {
        await app.get(EcommerceOutboundService).pushStockUpdate(sugar, storeId);

        expect(JSON.parse(sent.mock.calls[0][1]!.body as string)).toEqual({
          externalProductId: 'ext-sugar',
          quantity: 10.5,
        });
      } finally {
        sent.mockRestore();
      }
    });
  });

  describe('reports', () => {
    const day = () => ({
      from: new Date(Date.now() - 86_400_000).toISOString(),
      to: new Date(Date.now() + 86_400_000).toISOString(),
    });

    beforeEach(async () => {
      const { body } = await sell(
        [
          { productId: sugar, quantity: 1.75 },
          { productId: lamp, quantity: 1 },
        ],
        28.88,
      );
      await call('post', `/sales/${body.id}/refund`, {
        items: [
          {
            saleItemId: body.items.find((i: any) => i.unit === 'KG').id,
            quantity: 0.25,
          },
        ],
      });
    });

    it('should list best sellers with their unit and the exact amount', async () => {
      const report = await app
        .get(ReportsService)
        .getProductsReport(storeId, day() as any);

      expect(
        report.topByQuantity.map((p: any) => [
          p.productName,
          p.totalQty,
          p.unit,
        ]),
      ).toEqual([
        ['Сахар', 1.5, 'KG'],
        ['Лампа', 1, 'PCS'],
      ]);
    });

    it('should show the unit on the finance page', async () => {
      const { from, to } = day();
      const home = await app
        .get(FinancesService)
        .getDashboard(storeId, { startDate: from, endDate: to } as any);

      expect(home.topProducts[0]).toMatchObject({
        productName: 'Сахар',
        totalQuantity: 1.5,
        unit: 'KG',
      });
    });

    it('should count the cost of what stayed sold', async () => {
      const profit: any = await app
        .get(ProductsService)
        .getBatchProfitability(storeId, sugar);

      expect(Number(profit.remainingQuantity)).toBe(9);
      expect(profit.remainingStockValue).toBe(90);
    });

    it('should add up a batch sold by weight', async () => {
      await prisma.stockMovement.create({
        data: {
          productId: sugar,
          type: 'PURCHASE',
          quantity: 10.5,
          unitCost: 10,
          totalCost: 105,
          createdAt: new Date(Date.now() - 60_000),
        },
      });

      const profit: any = await app
        .get(ProductsService)
        .getBatchProfitability(storeId, sugar);

      expect(Number(profit.soldQuantity)).toBe(1.5);
      expect(profit.revenue).toBeCloseTo(18.75, 1);
    });

    it('should name the unit in the shift report', async () => {
      const shifts = app.get(ShiftsService);
      const shift = await prisma.shift.create({
        data: {
          storeId,
          staffId: (await prisma.staff.findFirstOrThrow({ where: { storeId } }))
            .id,
          openingCash: 0,
        } as any,
      });
      await prisma.sale.updateMany({
        where: { storeId },
        data: { shiftId: shift.id },
      });

      const report: any = await (shifts as any).getZReport(storeId, shift.id);

      expect(
        report.topProducts.map((p: any) => [
          p.productName,
          Number(p.quantitySold),
          p.unit,
        ]),
      ).toEqual([
        ['Сахар', 1.75, 'KG'],
        ['Лампа', 1, 'PCS'],
      ]);
    });
  });
});
