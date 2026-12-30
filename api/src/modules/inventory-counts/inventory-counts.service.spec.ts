import { Test } from '@nestjs/testing';
import { BadRequestException, NotFoundException } from '@nestjs/common';
import { InventoryCountsService } from './inventory-counts.service';
import { PrismaService } from '../../prisma/prisma.service';
import { AuditLogService } from '../../common/audit/audit-log.service';
import { EcommerceOutboundService } from '../ecommerce/ecommerce-outbound.service';

type ProductRow = {
  id: string;
  storeId: string;
  isActive: boolean;
  quantity: number;
  name: string;
  sku: string | null;
  barcode: string | null;
  unit: string;
  sellPrice: number;
  costPrice: number | null;
};

type CountRow = {
  id: string;
  storeId: string;
  status: 'IN_PROGRESS' | 'COMPLETED' | 'CANCELLED';
  createdAt: Date;
  completedAt: Date | null;
};

type ItemRow = {
  id: string;
  inventoryCountId: string;
  productId: string;
  expectedQty: number;
  actualQty: number | null;
};

function makePrismaFake() {
  const products = new Map<string, ProductRow>();
  const counts = new Map<string, CountRow>();
  const items = new Map<string, ItemRow>();
  let cSeq = 0;
  let iSeq = 0;

  const filterCountItems = (count: CountRow) => {
    const arr: any[] = [];
    for (const it of items.values()) {
      if (it.inventoryCountId !== count.id) continue;
      const p = products.get(it.productId);
      arr.push({
        ...it,
        product: p
          ? {
              id: p.id,
              name: p.name,
              sku: p.sku,
              barcode: p.barcode,
              unit: p.unit,
              quantity: p.quantity,
              sellPrice: p.sellPrice,
              costPrice: p.costPrice,
            }
          : null,
      });
    }
    arr.sort((a, b) =>
      (a.product?.name ?? '').localeCompare(b.product?.name ?? ''),
    );
    return arr;
  };

  const product = {
    findMany: jest.fn(async ({ where, select }: any) => {
      void select;
      return Array.from(products.values()).filter((p) => {
        if (where.storeId && p.storeId !== where.storeId) return false;
        if (where.isActive !== undefined && p.isActive !== where.isActive)
          return false;
        if (where.id?.in && !where.id.in.includes(p.id)) return false;
        return true;
      });
    }),
    update: jest.fn(async ({ where, data }: any) => {
      const p = products.get(where.id);
      if (!p) throw new Error('Product not found');
      p.quantity =
        data.quantity?.increment !== undefined
          ? p.quantity + data.quantity.increment
          : data.quantity;
      return p;
    }),
  };

  const inventoryCount = {
    create: jest.fn(async ({ data, include }: any) => {
      void include;
      const id = `ic-${++cSeq}`;
      const row: CountRow = {
        id,
        storeId: data.storeId,
        status: 'IN_PROGRESS',
        createdAt: new Date(),
        completedAt: null,
      };
      counts.set(id, row);
      if (data.items?.create) {
        for (const it of data.items.create) {
          const itemId = `ici-${++iSeq}`;
          items.set(itemId, {
            id: itemId,
            inventoryCountId: id,
            productId: it.productId,
            expectedQty: it.expectedQty,
            actualQty: it.actualQty ?? null,
          });
        }
      }
      return { ...row, items: filterCountItems(row) };
    }),
    findFirst: jest.fn(async ({ where, include }: any) => {
      const row = counts.get(where.id);
      if (!row) return null;
      if (where.storeId && row.storeId !== where.storeId) return null;
      if (!include) return row;
      return { ...row, items: filterCountItems(row) };
    }),
    updateMany: jest.fn(async ({ where, data }: any) => {
      const row = counts.get(where.id);
      if (!row || row.status !== where.status) return { count: 0 };
      Object.assign(row, data);
      return { count: 1 };
    }),
  };

  const inventoryCountItem = {
    findMany: jest.fn(async ({ where }: any) =>
      Array.from(items.values()).filter(
        (it) =>
          it.inventoryCountId === where.inventoryCountId &&
          (!where.productId || where.productId.in.includes(it.productId)) &&
          (!where.actualQty || it.actualQty !== null),
      ),
    ),
    updateMany: jest.fn(async ({ where, data }: any) => {
      let count = 0;
      for (const it of items.values()) {
        if (it.inventoryCountId !== where.inventoryCountId) continue;
        if (where.productId && it.productId !== where.productId) continue;
        Object.assign(it, data);
        count++;
      }
      return { count };
    }),
  };

  const prisma: any = {
    product,
    inventoryCount,
    inventoryCountItem,
    stockMovement: { create: jest.fn(async ({ data }: any) => data) },
    $transaction: jest.fn(async (run: (tx: any) => unknown) => run(prisma)),
    __products: products,
    __counts: counts,
    __items: items,
  };
  return prisma;
}

describe('InventoryCountsService', () => {
  let service: InventoryCountsService;
  let prisma: ReturnType<typeof makePrismaFake>;
  let moduleRef: any;

  beforeEach(async () => {
    prisma = makePrismaFake();
    moduleRef = await Test.createTestingModule({
      providers: [
        InventoryCountsService,
        { provide: PrismaService, useValue: prisma },
        { provide: AuditLogService, useValue: { record: jest.fn() } },
        {
          provide: EcommerceOutboundService,
          useValue: { pushStockUpdate: jest.fn() },
        },
      ],
    }).compile();
    service = moduleRef.get(InventoryCountsService);
  });

  const seedProduct = (
    overrides: Partial<ProductRow> & { id: string; storeId: string },
  ) => {
    const row: ProductRow = {
      isActive: true,
      quantity: 10,
      name: overrides.id,
      sku: null,
      barcode: null,
      unit: 'PCS',
      sellPrice: 100,
      costPrice: 50,
      ...overrides,
    };
    prisma.__products.set(row.id, row);
    return row;
  };

  describe('create', () => {
    it('should create count session with expectedQty mirroring product quantities when products exist', async () => {
      seedProduct({ id: 'p1', storeId: 'store-A', quantity: 25 });
      seedProduct({ id: 'p2', storeId: 'store-A', quantity: 7 });

      const result = await service.create('store-A');

      expect(result.storeId).toBe('store-A');
      expect(result.status).toBe('IN_PROGRESS');
      const expectedMap = Object.fromEntries(
        result.items.map((i: any) => [i.productId, i.expectedQty]),
      );
      expect(expectedMap).toEqual({ p1: 25, p2: 7 });
      // actualQty starts as null — variance not yet recorded
      expect(result.items.every((i: any) => i.actualQty === null)).toBe(true);
    });

    it('should throw BadRequestException when store has no active products', async () => {
      seedProduct({ id: 'p1', storeId: 'store-A', isActive: false });
      await expect(service.create('store-A')).rejects.toBeInstanceOf(
        BadRequestException,
      );
    });
  });

  describe('findOne — storeId scoping', () => {
    it('should throw NotFoundException when count session belongs to a different store', async () => {
      seedProduct({ id: 'p1', storeId: 'store-A' });
      const created = await service.create('store-A');

      await expect(
        service.findOne('store-OTHER', created.id),
      ).rejects.toBeInstanceOf(NotFoundException);
    });

    it('should return the session with items when storeId matches', async () => {
      seedProduct({ id: 'p1', storeId: 'store-A', quantity: 5 });
      const created = await service.create('store-A');
      const fetched = await service.findOne('store-A', created.id);
      expect(fetched.id).toBe(created.id);
      expect(fetched.items).toHaveLength(1);
    });
  });

  describe('updateItems — variance recording', () => {
    it('should persist actualQty so variance (expected - actual) can be derived', async () => {
      seedProduct({ id: 'p1', storeId: 'store-A', quantity: 50 });
      seedProduct({ id: 'p2', storeId: 'store-A', quantity: 10 });
      const created = await service.create('store-A');

      const updated = await service.updateItems('store-A', created.id, {
        items: [
          { productId: 'p1', actualQty: 47 }, // shrinkage of 3
          { productId: 'p2', actualQty: 12 }, // overage of 2
        ],
      });

      const byProduct = Object.fromEntries(
        updated.items.map((i: any) => [
          i.productId,
          { expected: i.expectedQty, actual: i.actualQty },
        ]),
      );
      expect(byProduct.p1).toEqual({ expected: 50, actual: 47 });
      expect(byProduct.p1.expected - byProduct.p1.actual).toBe(3);
      expect(byProduct.p2).toEqual({ expected: 10, actual: 12 });
      expect(byProduct.p2.actual - byProduct.p2.expected).toBe(2);
    });

    it('should refuse a product that is not part of the count', async () => {
      seedProduct({ id: 'p1', storeId: 'store-A' });
      const created = await service.create('store-A');
      // The app used to send the wrong id, and silence is what hid it.
      await expect(
        service.updateItems('store-A', created.id, {
          items: [{ productId: created.items[0].id, actualQty: 1 }],
        }),
      ).rejects.toBeInstanceOf(BadRequestException);
    });

    it('should throw BadRequestException when session is already COMPLETED', async () => {
      seedProduct({ id: 'p1', storeId: 'store-A', quantity: 10 });
      const created = await service.create('store-A');
      // Force-complete via fake
      prisma.__counts.get(created.id)!.status = 'COMPLETED';

      await expect(
        service.updateItems('store-A', created.id, {
          items: [{ productId: 'p1', actualQty: 9 }],
        }),
      ).rejects.toBeInstanceOf(BadRequestException);
    });
  });

  describe('apply — write back to product quantity', () => {
    it('should bring stock to the exact counted number when nothing was sold and mark session COMPLETED', async () => {
      seedProduct({ id: 'p1', storeId: 'store-A', quantity: 50, unit: 'KG' });
      seedProduct({ id: 'p2', storeId: 'store-A', quantity: 10, unit: 'KG' });
      const created = await service.create('store-A');
      await service.updateItems('store-A', created.id, {
        items: [
          { productId: 'p1', actualQty: 47.4 },
          { productId: 'p2', actualQty: 12.6 },
        ],
      });

      const result = await service.apply('store-A', created.id);

      expect(prisma.__products.get('p1')!.quantity).toBeCloseTo(47.4, 9);
      expect(prisma.__products.get('p2')!.quantity).toBeCloseTo(12.6, 9);
      expect(result.status).toBe('COMPLETED');
      expect(result.completedAt).not.toBeNull();
    });

    it('should throw BadRequestException when no items have actualQty filled in', async () => {
      seedProduct({ id: 'p1', storeId: 'store-A', quantity: 10 });
      const created = await service.create('store-A');
      // No updateItems call — actualQty stays null

      await expect(service.apply('store-A', created.id)).rejects.toBeInstanceOf(
        BadRequestException,
      );
      // Ensure product wasn't touched
      expect(prisma.__products.get('p1')!.quantity).toBe(10);
    });

    it('pushes an outbound stock update for every counted item after a successful apply', async () => {
      seedProduct({ id: 'p1', storeId: 'store-A', quantity: 50 });
      seedProduct({ id: 'p2', storeId: 'store-A', quantity: 10 });
      const created = await service.create('store-A');
      await service.updateItems('store-A', created.id, {
        items: [
          { productId: 'p1', actualQty: 47 },
          { productId: 'p2', actualQty: 13 },
        ],
      });

      const outbound = moduleRef.get(EcommerceOutboundService) as any;
      await service.apply('store-A', created.id);
      // pushStockUpdate is fire-and-forget — flush pending microtasks.
      await new Promise<void>((resolve) => setImmediate(resolve));

      expect(outbound.pushStockUpdate).toHaveBeenCalledWith('p1', 'store-A');
      expect(outbound.pushStockUpdate).toHaveBeenCalledWith('p2', 'store-A');
    });
  });
});
