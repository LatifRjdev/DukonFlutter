import 'reflect-metadata';
import { Test } from '@nestjs/testing';
import { BadRequestException } from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { SalesService } from './sales.service';
import { PrismaService } from '../../prisma/prisma.service';
import { AuditLogService } from '../../common/audit/audit-log.service';
import { NotificationsService } from '../notifications/notifications.service';
import { LoyaltyService } from '../loyalty/loyalty.service';
import { EcommerceOutboundService } from '../ecommerce/ecommerce-outbound.service';

// Behavioral fake: Map-backed product/sale/saleItem stores, plus a
// transaction wrapper that just runs the callback against the same fake
// (matches Prisma's contract for our purposes — atomicity is asserted by
// state-after-failure assertions, not by mocking $transaction's rollback).
function makePrismaFake() {
  type ProductRow = {
    id: string;
    storeId: string;
    name: string;
    sellPrice: Prisma.Decimal;
    costPrice: Prisma.Decimal | null;
    quantity: number;
  };
  type SaleRow = {
    id: string;
    storeId: string;
    receiptNo: string;
    subtotal: Prisma.Decimal;
    discount: Prisma.Decimal;
    discountType: string | null;
    total: Prisma.Decimal;
    paymentType: string;
    paidAmount: Prisma.Decimal;
    change: Prisma.Decimal;
    debtAmount: Prisma.Decimal;
    refundedAmount: Prisma.Decimal;
    refundedDebt: Prisma.Decimal;
    customerId: string | null;
    status: string;
    items: any[];
    debtPayments: any[];
    createdAt: Date;
  };

  const products = new Map<string, ProductRow>();
  const sales = new Map<string, SaleRow>();
  const customers = new Map<string, any>();
  const stockMovements: any[] = [];
  let saleSeq = 0;
  let saleItemSeq = 0;

  const tx = {
    // Row locks. A Map has no concurrency to guard against; the races are
    // covered against real Postgres in test/shift-cash.e2e-spec.ts.
    $queryRaw: jest.fn(async () => []),
    receiptCounter: fakeReceiptCounter(),
    product: {
      findMany: jest.fn(async ({ where }: any) => {
        const ids: string[] = where.id?.in ?? [];
        return ids
          .map((id) => products.get(id))
          .filter((p): p is ProductRow => !!p && p.storeId === where.storeId);
      }),
      update: jest.fn(async ({ where, data }: any) => {
        const p = products.get(where.id);
        if (!p) throw new Error('product not found');
        if (data.quantity?.decrement != null) {
          p.quantity -= data.quantity.decrement;
        }
        if (data.quantity?.increment != null) {
          p.quantity += data.quantity.increment;
        }
        return p;
      }),
      // F-RACE-1: sales.create now uses conditional updateMany so the
      // DB enforces stock invariants under concurrency. Mirror the
      // semantics here so the existing tests continue to pass.
      updateMany: jest.fn(async ({ where, data }: any) => {
        const p = products.get(where.id);
        if (!p) return { count: 0 };
        const need = data.quantity?.decrement ?? 0;
        if (where.quantity?.gte != null && p.quantity < where.quantity.gte) {
          return { count: 0 };
        }
        p.quantity -= need;
        return { count: 1 };
      }),
    },
    sale: {
      findUniqueOrThrow: jest.fn(async ({ where }: any) => {
        const s = sales.get(where.id);
        if (!s) throw new Error('sale not found');
        return { ...s };
      }),
      create: jest.fn(async ({ data }: any) => {
        const id = `sale-${++saleSeq}`;
        const items = (data.items?.create ?? []).map((it: any) => ({
          id: `si-${++saleItemSeq}`,
          saleId: id,
          refundedQuantity: 0,
          ...it,
        }));
        const row: SaleRow = {
          id,
          storeId: data.storeId,
          receiptNo: data.receiptNo,
          subtotal: data.subtotal,
          discount: data.discount,
          discountType: data.discountType ?? null,
          total: data.total,
          paymentType: data.paymentType,
          paidAmount: data.paidAmount,
          change: data.change,
          debtAmount: data.debtAmount,
          refundedAmount: new Prisma.Decimal(0),
          refundedDebt: new Prisma.Decimal(0),
          customerId: data.customerId ?? null,
          status: 'COMPLETED',
          items,
          debtPayments: [],
          createdAt: new Date(),
        };
        sales.set(id, row);
        return row;
      }),
      update: jest.fn(async ({ where, data }: any) => {
        const s = sales.get(where.id);
        if (!s) throw new Error('sale not found');
        Object.assign(s, data);
        return s;
      }),
    },
    stockMovement: {
      create: jest.fn(async ({ data }: any) => {
        stockMovements.push(data);
        return data;
      }),
      createMany: jest.fn(async ({ data }: any) => {
        const rows = Array.isArray(data) ? data : [data];
        for (const r of rows) stockMovements.push(r);
        return { count: rows.length };
      }),
    },
    saleItem: {
      findUniqueOrThrow: jest.fn(async ({ where }: any) => {
        for (const s of sales.values()) {
          const item = s.items.find((i: any) => i.id === where.id);
          if (item) return item;
        }
        throw new Error('SaleItem not found');
      }),
      update: jest.fn(async ({ where, data }: any) => {
        for (const s of sales.values()) {
          const item = s.items.find((i: any) => i.id === where.id);
          if (item) {
            if (data.refundedQuantity?.increment != null) {
              item.refundedQuantity =
                (item.refundedQuantity ?? 0) + data.refundedQuantity.increment;
            }
            return item;
          }
        }
        throw new Error('SaleItem not found');
      }),
      findMany: jest.fn(async ({ where }: any) => {
        const s = sales.get(where.saleId);
        return s ? s.items : [];
      }),
    },
    customer: {
      update: jest.fn(async ({ where, data }: any) => {
        const c = customers.get(where.id);
        if (c) {
          if (data.totalSpent?.increment != null) {
            c.totalSpent = new Prisma.Decimal(c.totalSpent ?? 0)
              .add(data.totalSpent.increment)
              .toNumber();
          }
          if (data.debt?.increment != null) {
            c.debt = new Prisma.Decimal(c.debt ?? 0)
              .add(data.debt.increment)
              .toNumber();
          }
        }
        return c ?? {};
      }),
      findUnique: jest.fn(
        async ({ where }: any) => customers.get(where.id) ?? null,
      ),
    },
    subscription: {
      findUnique: jest.fn(async () => null) as jest.Mock,
    },
    subscriptionPlanConfig: {
      findUnique: jest.fn(async () => null) as jest.Mock,
    },
    loyaltySettings: {
      findUnique: jest.fn(async () => null) as jest.Mock,
    },
  };

  return {
    _products: products,
    _sales: sales,
    _customers: customers,
    _stockMovements: stockMovements,
    _tx: tx,
    customer: {
      // outer-level customer.findFirst used by SalesService to validate customerId exists
      findFirst: jest.fn(
        async ({ where }: any) => customers.get(where.id) ?? null,
      ),
    },
    sale: {
      findFirst: jest.fn(async ({ where }: any) => {
        const s = sales.get(where.id);
        if (!s || s.storeId !== where.storeId) return null;
        return s;
      }),
      findMany: jest.fn(async ({ where, skip = 0, take = 20 }: any = {}) => {
        const all = Array.from(sales.values()).filter(
          (s) => !where?.storeId || s.storeId === where.storeId,
        );
        return all.slice(skip, skip + take);
      }),
      count: jest.fn(async ({ where }: any = {}) => {
        return Array.from(sales.values()).filter(
          (s) => !where?.storeId || s.storeId === where.storeId,
        ).length;
      }),
      // The sums are checked against Postgres, in sales-history-summary.e2e.
      aggregate: jest.fn(async () => ({
        _count: 0,
        _sum: { total: null, refundedAmount: null },
      })),
    },
    $transaction: jest.fn(async (cb: any) => {
      // Our SalesService calls $transaction with a callback. We run it
      // against tx; state mutations are visible in `products`/`sales` maps.
      // Real Prisma rolls back on throw — we don't simulate rollback here
      // because the negative tests assert that the throw happens *before*
      // any mutation (validation phase inside the callback).
      return cb(tx);
    }),
  };
}

/** The counter row, which starts from nothing. */
function fakeReceiptCounter() {
  let lastNo = 0;
  return { upsert: jest.fn(async () => ({ lastNo: ++lastNo })) };
}

describe('SalesService', () => {
  let service: SalesService;
  let prisma: ReturnType<typeof makePrismaFake>;
  let moduleRef: any;
  let loyaltyService: {
    earnPoints: jest.Mock;
    redeemPoints: jest.Mock;
    reverseSalePoints: jest.Mock;
    notifyLowBalanceIfNeeded: jest.Mock;
  };

  beforeEach(async () => {
    prisma = makePrismaFake();
    loyaltyService = {
      earnPoints: jest.fn(async () => undefined),
      redeemPoints: jest.fn(async () => undefined),
      reverseSalePoints: jest.fn(async () => undefined),
      notifyLowBalanceIfNeeded: jest.fn(async () => undefined),
    };
    moduleRef = await Test.createTestingModule({
      providers: [
        SalesService,
        { provide: PrismaService, useValue: prisma },
        // D.3 — AuditLogService is fire-and-forget; tests don't care
        // about it but the DI container does.
        { provide: AuditLogService, useValue: { record: jest.fn() } },
        // F.3 — NotificationsService.sendPush is fire-and-forget.
        {
          provide: NotificationsService,
          useValue: { sendPush: jest.fn(async () => undefined) },
        },
        {
          provide: LoyaltyService,
          useValue: loyaltyService,
        },
        {
          provide: EcommerceOutboundService,
          useValue: { pushStockUpdate: jest.fn() },
        },
      ],
    }).compile();
    service = moduleRef.get(SalesService);

    // Seed two products in store-A
    prisma._products.set('p1', {
      id: 'p1',
      storeId: 'store-A',
      name: 'Bread',
      sellPrice: new Prisma.Decimal('10.00'),
      costPrice: new Prisma.Decimal('6.00'),
      quantity: 100,
    });
    prisma._products.set('p2', {
      id: 'p2',
      storeId: 'store-A',
      name: 'Milk',
      sellPrice: new Prisma.Decimal('20.00'),
      costPrice: new Prisma.Decimal('15.00'),
      quantity: 5,
    });
  });

  describe('create', () => {
    it('should decrement product stock atomically when sale is created', async () => {
      await service.create('store-A', {
        items: [{ productId: 'p1', quantity: 3 }],
        paymentType: 'CASH',
        paidAmount: 30,
      } as any);

      expect(prisma._products.get('p1')!.quantity).toBe(97);
      // exactly one stock movement of type SALE
      expect(prisma._stockMovements).toHaveLength(1);
      expect(prisma._stockMovements[0].type).toBe('SALE');
    });

    it('should throw BadRequestException and not mutate stock when item exceeds available quantity', async () => {
      await expect(
        service.create('store-A', {
          items: [{ productId: 'p2', quantity: 99 }],
          paymentType: 'CASH',
          paidAmount: 1980,
        } as any),
      ).rejects.toBeInstanceOf(BadRequestException);

      // Stock unchanged because validation failed before product.update ran
      expect(prisma._products.get('p2')!.quantity).toBe(5);
    });

    it('should compute total = sum(qty*price) - sale discount when items+discount given', async () => {
      const sale = await service.create('store-A', {
        items: [
          { productId: 'p1', quantity: 2 }, // 2 * 10 = 20
          { productId: 'p2', quantity: 1 }, // 1 * 20 = 20
        ],
        discount: 5,
        discountType: 'FIXED',
        paymentType: 'CASH',
        paidAmount: 35,
      } as any);

      expect(Number(sale.subtotal)).toBe(40);
      expect(Number(sale.discount)).toBe(5);
      expect(Number(sale.total)).toBe(35);
    });

    it('should persist sale items rows linked to the sale when create succeeds', async () => {
      const sale = await service.create('store-A', {
        items: [
          { productId: 'p1', quantity: 2 },
          { productId: 'p2', quantity: 1 },
        ],
        paymentType: 'CASH',
        paidAmount: 40,
      } as any);

      expect(sale.items).toHaveLength(2);
      expect(sale.items.every((i: any) => i.saleId === sale.id)).toBe(true);
      expect(sale.items.map((i: any) => i.productId).sort()).toEqual(
        ['p1', 'p2'].sort(),
      );
    });

    it('should throw BadRequestException when items is empty', async () => {
      await expect(
        service.create('store-A', {
          items: [],
          paymentType: 'CASH',
          paidAmount: 0,
        } as any),
      ).rejects.toBeInstanceOf(BadRequestException);
    });

    it('pushes an outbound stock update for every sold product after a successful sale', async () => {
      const outbound = moduleRef.get(EcommerceOutboundService) as any;
      await service.create('store-A', {
        items: [{ productId: 'p1', quantity: 1 }],
        paymentType: 'CASH',
        paidAmount: 100,
      } as any);
      // pushStockUpdate is fire-and-forget (void, never awaited by the
      // service) — flush pending microtasks before asserting.
      await new Promise<void>((resolve) => setImmediate(resolve));
      expect(outbound.pushStockUpdate).toHaveBeenCalledWith('p1', 'store-A');
    });
  });

  describe('refund', () => {
    it('should restore stock and mark RETURNED when full refund given', async () => {
      const sale = await service.create('store-A', {
        items: [{ productId: 'p1', quantity: 4 }],
        paymentType: 'CASH',
        paidAmount: 40,
      } as any);
      expect(prisma._products.get('p1')!.quantity).toBe(96);

      const saleItemId = sale.items[0].id;
      const refunded = await service.refund('store-A', sale.id, {
        items: [{ saleItemId, quantity: 4 }],
        reason: 'damaged',
      } as any);

      expect(refunded.status).toBe('RETURNED');
      expect(prisma._products.get('p1')!.quantity).toBe(100);
    });

    it('should reject resubmitting a refund for a saleItem once its remaining refundable quantity is exhausted (BUG-REFUND-1 regression)', async () => {
      const sale = await service.create('store-A', {
        items: [{ productId: 'p1', quantity: 2 }],
        paymentType: 'CASH',
        paidAmount: 20,
      } as any);
      const saleItemId = sale.items[0].id;

      // First refund: legitimate, fully returns the 2 units sold.
      await service.refund('store-A', sale.id, {
        items: [{ saleItemId, quantity: 2 }],
      } as any);
      expect(prisma._products.get('p1')!.quantity).toBe(100);

      // Resubmitting the exact same refund request must NOT succeed again —
      // there is nothing left to refund for this line item.
      await expect(
        service.refund('store-A', sale.id, {
          items: [{ saleItemId, quantity: 2 }],
        } as any),
      ).rejects.toBeInstanceOf(BadRequestException);
      // Stock must not have been incremented a second time.
      expect(prisma._products.get('p1')!.quantity).toBe(100);
    });

    it('should reject a second partial refund that would exceed the remaining (not original) quantity (BUG-REFUND-1 regression)', async () => {
      const sale = await service.create('store-A', {
        items: [{ productId: 'p1', quantity: 5 }],
        paymentType: 'CASH',
        paidAmount: 50,
      } as any);
      const saleItemId = sale.items[0].id;

      // Refund 3 of 5 — partial.
      const first = await service.refund('store-A', sale.id, {
        items: [{ saleItemId, quantity: 3 }],
      } as any);
      expect(first.status).toBe('PARTIALLY_RETURNED');
      expect(prisma._products.get('p1')!.quantity).toBe(98);

      // Only 2 remain refundable. Requesting 3 more (which is <= the
      // original quantity of 5, but > the 2 actually remaining) must fail.
      await expect(
        service.refund('store-A', sale.id, {
          items: [{ saleItemId, quantity: 3 }],
        } as any),
      ).rejects.toBeInstanceOf(BadRequestException);
      expect(prisma._products.get('p1')!.quantity).toBe(98);

      // Refunding exactly the 2 remaining succeeds and completes the return.
      const second = await service.refund('store-A', sale.id, {
        items: [{ saleItemId, quantity: 2 }],
      } as any);
      expect(second.status).toBe('RETURNED');
      expect(prisma._products.get('p1')!.quantity).toBe(100);
    });

    it('should reach RETURNED once cumulative refunds across separate calls cover every line item (BUG-REFUND-2 regression)', async () => {
      prisma._products.set('p2', {
        id: 'p2',
        storeId: 'store-A',
        name: 'Widget',
        sellPrice: new Prisma.Decimal('20'),
        costPrice: new Prisma.Decimal('10'),
        quantity: 50,
      });
      const sale = await service.create('store-A', {
        items: [
          { productId: 'p1', quantity: 2 },
          { productId: 'p2', quantity: 1 },
        ],
        paymentType: 'CASH',
        paidAmount: 40,
      } as any);
      const [itemA, itemB] = sale.items;

      // Call 1: fully refund only item A. The old status logic required
      // every sale item to appear in the SAME call's dto.items, so this
      // would incorrectly stay non-terminal forever once item B was later
      // refunded in a separate call.
      const afterA = await service.refund('store-A', sale.id, {
        items: [{ saleItemId: itemA.id, quantity: 2 }],
      } as any);
      expect(afterA.status).toBe('PARTIALLY_RETURNED');

      // Call 2: fully refund item B in a separate call.
      const afterB = await service.refund('store-A', sale.id, {
        items: [{ saleItemId: itemB.id, quantity: 1 }],
      } as any);
      expect(afterB.status).toBe('RETURNED');
    });

    it('pushes an outbound stock update for every refunded product after a successful refund', async () => {
      const sale = await service.create('store-A', {
        items: [{ productId: 'p1', quantity: 2 }],
        paymentType: 'CASH',
        paidAmount: 20,
      } as any);
      const outbound = moduleRef.get(EcommerceOutboundService) as any;
      outbound.pushStockUpdate.mockClear(); // drop the create()-triggered call

      const saleItemId = sale.items[0].id;
      await service.refund('store-A', sale.id, {
        items: [{ saleItemId, quantity: 2 }],
        reason: 'damaged',
      } as any);
      // pushStockUpdate is fire-and-forget — flush pending microtasks.
      await new Promise<void>((resolve) => setImmediate(resolve));
      expect(outbound.pushStockUpdate).toHaveBeenCalledWith('p1', 'store-A');
    });
  });

  describe('findAll', () => {
    it('should only return sales belonging to caller storeId when other stores have sales', async () => {
      // seed second store product
      prisma._products.set('pX', {
        id: 'pX',
        storeId: 'store-B',
        name: 'Other',
        sellPrice: new Prisma.Decimal('5'),
        costPrice: new Prisma.Decimal('3'),
        quantity: 10,
      });
      await service.create('store-A', {
        items: [{ productId: 'p1', quantity: 1 }],
        paymentType: 'CASH',
        paidAmount: 10,
      } as any);
      await service.create('store-B', {
        items: [{ productId: 'pX', quantity: 1 }],
        paymentType: 'CASH',
        paidAmount: 5,
      } as any);

      const result = await service.findAll('store-A', { skip: 0 } as any);
      expect(result.total).toBe(1);
      expect(result.data[0].storeId).toBe('store-A');
    });
  });

  // ── Helpers shared by loyalty tests ─────────────────────────────────────
  function seedCustomer(
    fake: ReturnType<typeof makePrismaFake>,
    overrides: Partial<{
      id: string;
      loyaltyPoints: number;
      totalSpent: number;
      birthday: string | null;
    }> = {},
  ) {
    const c = {
      id: 'cust-1',
      loyaltyPoints: 0,
      totalSpent: 0,
      birthday: null,
      debt: 0,
      ...overrides,
    };
    fake._customers.set(c.id, c);
    return c;
  }

  const LOYALTY_ENABLED_SETTINGS = {
    isEnabled: true,
    pointsPerAmount: 1,
    amountForPoints: new Prisma.Decimal('100'),
    pointValue: new Prisma.Decimal('0.01'),
    welcomePoints: 0,
    birthdayDiscount: null,
    pointsExpireDays: null,
  };

  describe('loyalty integration', () => {
    it('should call earnPoints when loyalty is enabled and plan has hasLoyalty', async () => {
      seedCustomer(prisma, { totalSpent: 200 });
      // Use amountForPoints=10 so a 20-TJS sale earns 2 base points
      prisma._tx.loyaltySettings.findUnique.mockResolvedValue({
        ...LOYALTY_ENABLED_SETTINGS,
        amountForPoints: new Prisma.Decimal('10'),
      });
      prisma._tx.subscription.findUnique.mockResolvedValue({
        plan: 'BUSINESS',
      });
      prisma._tx.subscriptionPlanConfig.findUnique.mockResolvedValue({
        hasLoyalty: true,
      });

      await service.create('store-A', {
        items: [{ productId: 'p2', quantity: 1 }], // total = 20
        paymentType: 'CASH',
        paidAmount: 20,
        customerId: 'cust-1',
      } as any);

      expect(loyaltyService.earnPoints).toHaveBeenCalled();
    });

    it('should add welcomePoints on first sale when customer totalSpent was 0', async () => {
      seedCustomer(prisma, { totalSpent: 0, loyaltyPoints: 0 });
      prisma._tx.loyaltySettings.findUnique.mockResolvedValue({
        ...LOYALTY_ENABLED_SETTINGS,
        welcomePoints: 50,
      });
      prisma._tx.subscription.findUnique.mockResolvedValue({
        plan: 'BUSINESS',
      });
      prisma._tx.subscriptionPlanConfig.findUnique.mockResolvedValue({
        hasLoyalty: true,
      });

      await service.create('store-A', {
        items: [{ productId: 'p1', quantity: 1 }], // total = 10
        paymentType: 'CASH',
        paidAmount: 10,
        customerId: 'cust-1',
      } as any);

      // base points = floor(10 / 100) * 1 = 0; welcome = 50 → total = 50
      expect(loyaltyService.earnPoints).toHaveBeenCalledWith(
        expect.anything(),
        expect.objectContaining({ points: 50 }),
      );
    });

    it('should NOT add welcomePoints on subsequent sale when customer totalSpent is non-zero', async () => {
      // totalSpent = 500 before the sale — returning customer, welcome bonus must NOT apply
      seedCustomer(prisma, { totalSpent: 500, loyaltyPoints: 0 });
      // amountForPoints = 10 so p1 (price 10) × 10 items → total = 100
      // base points = floor(100 / 10) * 1 = 10 — guarantees earnPoints IS called
      prisma._tx.loyaltySettings.findUnique.mockResolvedValue({
        ...LOYALTY_ENABLED_SETTINGS,
        amountForPoints: new Prisma.Decimal('10'),
        pointsPerAmount: 1,
        welcomePoints: 50, // would add 50 if first sale — must NOT apply here
      });
      prisma._tx.subscription.findUnique.mockResolvedValue({
        plan: 'BUSINESS',
      });
      prisma._tx.subscriptionPlanConfig.findUnique.mockResolvedValue({
        hasLoyalty: true,
      });

      await service.create('store-A', {
        items: [{ productId: 'p1', quantity: 10 }], // 10 * 10 = 100
        paymentType: 'CASH',
        paidAmount: 100,
        customerId: 'cust-1',
      } as any);

      // earnPoints MUST be called (base = floor(100/10)*1 = 10 > 0)
      expect(loyaltyService.earnPoints).toHaveBeenCalled();
      const call = loyaltyService.earnPoints.mock.calls[0];
      // Points = 10 (base only) — NOT 60 (base + welcome bonus)
      expect(call[1].points).toBe(10);
    });

    it('should call redeemPoints when dto.redemptionPoints is provided and customer has enough points', async () => {
      seedCustomer(prisma, { loyaltyPoints: 100, totalSpent: 200 });
      prisma._tx.loyaltySettings.findUnique.mockResolvedValue(
        LOYALTY_ENABLED_SETTINGS,
      );
      prisma._tx.subscription.findUnique.mockResolvedValue({
        plan: 'BUSINESS',
      });
      prisma._tx.subscriptionPlanConfig.findUnique.mockResolvedValue({
        hasLoyalty: true,
      });

      await service.create('store-A', {
        items: [{ productId: 'p1', quantity: 1 }],
        paymentType: 'CASH',
        paidAmount: 10,
        customerId: 'cust-1',
        redemptionPoints: 30,
      } as any);

      expect(loyaltyService.redeemPoints).toHaveBeenCalledWith(
        expect.anything(),
        expect.objectContaining({ points: 30 }),
      );
    });

    it('should throw BadRequestException when redemptionPoints exceeds customer balance', async () => {
      seedCustomer(prisma, { loyaltyPoints: 10, totalSpent: 200 });
      prisma._tx.loyaltySettings.findUnique.mockResolvedValue(
        LOYALTY_ENABLED_SETTINGS,
      );
      prisma._tx.subscription.findUnique.mockResolvedValue({
        plan: 'BUSINESS',
      });
      prisma._tx.subscriptionPlanConfig.findUnique.mockResolvedValue({
        hasLoyalty: true,
      });

      await expect(
        service.create('store-A', {
          items: [{ productId: 'p1', quantity: 1 }],
          paymentType: 'CASH',
          paidAmount: 10,
          customerId: 'cust-1',
          redemptionPoints: 50,
        } as any),
      ).rejects.toBeInstanceOf(BadRequestException);
    });

    it('should NOT earn points when loyaltySettings isEnabled is false', async () => {
      seedCustomer(prisma, { totalSpent: 200 });
      prisma._tx.loyaltySettings.findUnique.mockResolvedValue({
        isEnabled: false,
      });
      prisma._tx.subscription.findUnique.mockResolvedValue({
        plan: 'BUSINESS',
      });
      prisma._tx.subscriptionPlanConfig.findUnique.mockResolvedValue({
        hasLoyalty: true,
      });

      await service.create('store-A', {
        items: [{ productId: 'p1', quantity: 1 }],
        paymentType: 'CASH',
        paidAmount: 10,
        customerId: 'cust-1',
      } as any);

      expect(loyaltyService.earnPoints).not.toHaveBeenCalled();
    });

    it('should NOT earn points when plan config has hasLoyalty false', async () => {
      seedCustomer(prisma, { totalSpent: 200 });
      prisma._tx.loyaltySettings.findUnique.mockResolvedValue(
        LOYALTY_ENABLED_SETTINGS,
      );
      prisma._tx.subscription.findUnique.mockResolvedValue({ plan: 'STARTER' });
      prisma._tx.subscriptionPlanConfig.findUnique.mockResolvedValue({
        hasLoyalty: false,
      });

      await service.create('store-A', {
        items: [{ productId: 'p1', quantity: 1 }],
        paymentType: 'CASH',
        paidAmount: 10,
        customerId: 'cust-1',
      } as any);

      expect(loyaltyService.earnPoints).not.toHaveBeenCalled();
    });
  });
});

// ─── Big-sale notification — multi-currency ───────────────────────────────

function makeUsdSaleFake() {
  const tx = {
    receiptCounter: fakeReceiptCounter(),
    product: {
      findMany: jest.fn(async () => [
        {
          id: 'p-luxury',
          storeId: 'store-usd',
          name: 'Luxury Item',
          sellPrice: new Prisma.Decimal('1100'),
          costPrice: new Prisma.Decimal('900'),
          quantity: 50,
        },
      ]),
      updateMany: jest.fn(async () => ({ count: 1 })),
    },
    sale: {
      create: jest.fn(async ({ data }: any) => ({
        id: 'sale-usd-1',
        storeId: 'store-usd',
        cashierId: 'cashier-1',
        receiptNo: data.receiptNo,
        subtotal: new Prisma.Decimal('1100'),
        discount: new Prisma.Decimal('0'),
        discountType: 'FIXED',
        total: new Prisma.Decimal('1100'),
        paymentType: 'CASH',
        paidAmount: new Prisma.Decimal('1100'),
        change: new Prisma.Decimal('0'),
        debtAmount: new Prisma.Decimal('0'),
        customerId: null,
        status: 'COMPLETED',
        createdAt: new Date(),
        items: [
          {
            id: 'si-usd-1',
            saleId: 'sale-usd-1',
            productId: 'p-luxury',
            quantity: 1,
            sellPrice: new Prisma.Decimal('1100'),
            total: new Prisma.Decimal('1100'),
          },
        ],
        debtPayments: [],
      })),
    },
    stockMovement: { createMany: jest.fn(async () => ({ count: 1 })) },
    customer: {
      update: jest.fn(async () => ({})),
      findUnique: jest.fn(async () => null),
    },
    subscription: { findUnique: jest.fn(async () => null) },
    subscriptionPlanConfig: { findUnique: jest.fn(async () => null) },
    loyaltySettings: { findUnique: jest.fn(async () => null) },
  };

  return {
    store: {
      findUnique: jest.fn(async () => ({
        id: 'store-usd',
        ownerId: 'owner-usd',
        name: 'USD Shop',
        currency: 'USD',
        settings: {},
      })),
    },
    $transaction: jest.fn(async (cb: (tx: any) => Promise<any>) => cb(tx)),
    sale: {
      findFirst: jest.fn(async () => null),
      findMany: jest.fn(async () => []),
      count: jest.fn(async () => 0),
    },
  };
}

describe('SalesService — big-sale notification (USD store)', () => {
  let service: SalesService;
  let sendPushMock: jest.Mock;

  beforeEach(async () => {
    sendPushMock = jest.fn(async () => undefined);
    const module = await Test.createTestingModule({
      providers: [
        SalesService,
        { provide: PrismaService, useValue: makeUsdSaleFake() },
        { provide: NotificationsService, useValue: { sendPush: sendPushMock } },
        {
          provide: AuditLogService,
          useValue: { record: jest.fn(async () => undefined) },
        },
        {
          provide: LoyaltyService,
          useValue: {
            earnPoints: jest.fn(async () => undefined),
            redeemPoints: jest.fn(async () => undefined),
            reverseSalePoints: jest.fn(async () => undefined),
            notifyLowBalanceIfNeeded: jest.fn(async () => undefined),
          },
        },
        {
          provide: EcommerceOutboundService,
          useValue: { pushStockUpdate: jest.fn() },
        },
      ],
    }).compile();
    service = module.get(SalesService);
  });

  it('should include store currency in big-sale push body when sale total exceeds threshold', async () => {
    await service.create('store-usd', {
      items: [{ productId: 'p-luxury', quantity: 1 }],
      paymentType: 'CASH',
      paidAmount: 1100,
    } as any);

    // maybeNotifyBigSale is void — drain the async queue before asserting
    await new Promise<void>((r) => setImmediate(r));

    expect(sendPushMock).toHaveBeenCalledWith(
      'owner-usd',
      expect.any(String),
      expect.stringContaining('USD'),
      'BIG_SALE',
      'store-usd',
    );
  });
});
