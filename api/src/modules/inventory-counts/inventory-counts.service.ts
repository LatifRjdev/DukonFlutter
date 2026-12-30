import {
  Injectable,
  NotFoundException,
  BadRequestException,
} from '@nestjs/common';
import { PrismaService } from '../../prisma/prisma.service';
import { AuditLogService } from '../../common/audit/audit-log.service';
import { assertFitsUnit, toQuantity } from '../../common/quantity/quantity';
import { UpdateCountItemsDto } from './dto/update-count-items.dto';
import { EcommerceOutboundService } from '../ecommerce/ecommerce-outbound.service';

@Injectable()
export class InventoryCountsService {
  constructor(
    private prisma: PrismaService,
    private audit: AuditLogService,
    private ecommerceOutbound: EcommerceOutboundService,
  ) {}

  async create(storeId: string) {
    // Load all active products with their current quantities as expectedQty
    const products = await this.prisma.product.findMany({
      where: { storeId, isActive: true },
      select: { id: true, quantity: true },
    });

    if (products.length === 0) {
      throw new BadRequestException('No active products found in this store');
    }

    const inventoryCount = await this.prisma.inventoryCount.create({
      data: {
        storeId,
        items: {
          create: products.map((p) => ({
            productId: p.id,
            expectedQty: p.quantity,
            actualQty: null,
          })),
        },
      },
      include: {
        items: {
          include: {
            product: {
              select: {
                id: true,
                name: true,
                sku: true,
                barcode: true,
                unit: true,
                quantity: true,
              },
            },
          },
        },
      },
    });

    return inventoryCount;
  }

  async findOne(storeId: string, id: string) {
    const inventoryCount = await this.prisma.inventoryCount.findFirst({
      where: { id, storeId },
      include: {
        items: {
          include: {
            product: {
              select: {
                id: true,
                name: true,
                sku: true,
                barcode: true,
                unit: true,
                quantity: true,
                sellPrice: true,
                costPrice: true,
              },
            },
          },
          orderBy: { product: { name: 'asc' } },
        },
      },
    });

    if (!inventoryCount) {
      throw new NotFoundException('Inventory count session not found');
    }

    return inventoryCount;
  }

  async updateItems(storeId: string, id: string, dto: UpdateCountItemsDto) {
    const inventoryCount = await this.prisma.inventoryCount.findFirst({
      where: { id, storeId },
    });

    if (!inventoryCount) {
      throw new NotFoundException('Inventory count session not found');
    }

    if (inventoryCount.status !== 'IN_PROGRESS') {
      throw new BadRequestException(
        'Cannot update items on a count session that is not IN_PROGRESS',
      );
    }

    // The shop keeps selling during a count, so a counted number only means
    // something next to the stock at that moment. Each line is therefore
    // compared with the stock as it is when the line comes in, not when the
    // session was opened: send lines as they are counted, not all at the end.
    // The same number again is a retry and leaves the earlier comparison be.
    await this.prisma.$transaction(async (tx) => {
      const productIds = dto.items.map((i) => i.productId);
      const [rows, products] = await Promise.all([
        tx.inventoryCountItem.findMany({
          where: { inventoryCountId: id, productId: { in: productIds } },
        }),
        tx.product.findMany({
          where: { id: { in: productIds }, storeId },
          select: { id: true, name: true, unit: true, quantity: true },
        }),
      ]);
      const stock = new Map(products.map((p) => [p.id, p]));
      const counted = new Map(rows.map((r) => [r.productId, r.actualQty]));
      for (const { productId, actualQty } of dto.items) {
        const product = stock.get(productId);
        if (!product || !counted.has(productId)) {
          throw new BadRequestException(
            `Product ${productId} is not part of this count`,
          );
        }
        assertFitsUnit(actualQty, product);
        const before = counted.get(productId);
        if (before != null && toQuantity(before).eq(actualQty)) continue;
        await tx.inventoryCountItem.updateMany({
          where: { inventoryCountId: id, productId },
          data: { actualQty, expectedQty: product.quantity },
        });
      }
    });

    return this.findOne(storeId, id);
  }

  async apply(storeId: string, id: string) {
    const inventoryCount = await this.prisma.inventoryCount.findFirst({
      where: { id, storeId },
      include: {
        items: true,
      },
    });

    if (!inventoryCount) {
      throw new NotFoundException('Inventory count session not found');
    }

    if (inventoryCount.status !== 'IN_PROGRESS') {
      throw new BadRequestException(
        'This inventory count session is already finalized',
      );
    }

    // Only apply items that have actualQty set
    const itemsWithActual = inventoryCount.items.filter(
      (item) => item.actualQty !== null,
    );

    if (itemsWithActual.length === 0) {
      throw new BadRequestException('No items with actual quantities to apply');
    }

    await this.prisma.$transaction(async (tx) => {
      // First, and conditional: a difference applied twice is wrong twice, so
      // of two people pressing the button only one may get through.
      const claimed = await tx.inventoryCount.updateMany({
        where: { id, status: 'IN_PROGRESS' },
        data: { status: 'COMPLETED', completedAt: new Date() },
      });
      if (claimed.count === 0) {
        throw new BadRequestException(
          'This inventory count session is already finalized',
        );
      }

      // Read again now that nobody else can finish the session.
      const counted = await tx.inventoryCountItem.findMany({
        where: { inventoryCountId: id, actualQty: { not: null } },
        orderBy: { productId: 'asc' },
      });
      for (const item of counted) {
        const difference = toQuantity(item.actualQty!).sub(item.expectedQty);
        if (difference.isZero()) continue;
        const { quantity } = await tx.product.update({
          where: { id: item.productId },
          data: { quantity: { increment: difference.toNumber() } },
        });
        // More went missing than is left after the sales since.
        const short = toQuantity(quantity).lt(0);
        if (short) {
          await tx.product.update({
            where: { id: item.productId },
            data: { quantity: 0 },
          });
        }
        await tx.stockMovement.create({
          data: {
            productId: item.productId,
            type: 'ADJUSTMENT',
            quantity: (short
              ? difference.sub(quantity)
              : difference
            ).toNumber(),
          },
        });
      }
    });

    // D.3: audit the apply step. The before/after deltas are already
    // captured per-item in the count rows themselves, so we record the
    // session id and let the audit consumer join.
    void this.audit.record('system', 'inventory.apply', 'inventory_count', id, {
      storeId,
      itemCount: inventoryCount.items.length,
    });

    // Notify the merchant's e-commerce site of the recounted stock levels
    // for every product this session touched. Fire-and-forget — an
    // outbound push failure or slowness must never block or delay the
    // inventory count apply itself.
    for (const item of itemsWithActual) {
      void this.ecommerceOutbound.pushStockUpdate(item.productId, storeId);
    }

    return this.findOne(storeId, id);
  }
}
