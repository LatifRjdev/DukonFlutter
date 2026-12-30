import { Prisma, ProductUnit, SalesChannel, SaleStatus } from '@prisma/client';
import { PrismaService } from '../../prisma/prisma.service';

/**
 * Sales that still count, in whole or in part. A fully returned one has
 * nothing left to count, so it is out of the receipt count as well.
 *
 * Revenue is always `total - refundedAmount` over these. Use it together with
 * computeCostOfGoods, which nets returned units over the same statuses: change
 * one filter without the other and margins go wrong silently.
 *
 * A return is taken off the day of the sale, not the day it came back.
 */
export const COUNTED_SALE_STATUSES: SaleStatus[] = [
  'COMPLETED',
  'PARTIALLY_RETURNED',
];

/** The same filter for raw queries. */
export const COUNTED_SALE_STATUSES_SQL = Prisma.sql`('COMPLETED', 'PARTIALLY_RETURNED')`;

type Money = Prisma.Decimal | number | null | undefined;

/** What the store kept of a sale, or of a `_sum` over sales. */
export function netRevenue(sale: {
  total?: Money;
  refundedAmount?: Money;
}): number {
  return new Prisma.Decimal(sale.total ?? 0)
    .sub(sale.refundedAmount ?? 0)
    .toNumber();
}

export function averageCheck(revenue: number, count: number): number {
  return count > 0 ? revenue / count : 0;
}

export interface TopProduct {
  productId: string;
  productName: string;
  totalQuantity: number;
  unit: ProductUnit;
  totalRevenue: number;
}

/**
 * Best sellers by units or money the customers did not bring back.
 *
 * A discount on the receipt is not written on its lines, so each line gives up
 * its share here, as it does in a refund. Goods given away for nothing brought
 * in nothing.
 */
export async function topProducts(
  prisma: PrismaService,
  opts: {
    storeId: string;
    startDate: Date;
    endDate: Date;
    channel?: SalesChannel;
    by: 'quantity' | 'revenue';
    take: number;
  },
): Promise<TopProduct[]> {
  const rows = await prisma.$queryRaw<TopProduct[]>`
    SELECT
      si."productId",
      si."productName",
      si."unit",
      SUM(si."quantity" - si."refundedQuantity")::float AS "totalQuantity",
      ROUND(SUM(
        si."total" * (si."quantity" - si."refundedQuantity") / si."quantity"
        * CASE WHEN s."subtotal" > 0
            THEN 1 - s."discount" / s."subtotal" ELSE 1 END
      ), 2)::float AS "totalRevenue"
    FROM sale_items si
    JOIN sales s ON s.id = si."saleId"
    WHERE s."storeId" = ${opts.storeId}
      AND s."createdAt" >= ${opts.startDate}
      AND s."createdAt" <= ${opts.endDate}
      AND s."status" IN ${COUNTED_SALE_STATUSES_SQL}
      AND si."quantity" > si."refundedQuantity"
      ${opts.channel ? Prisma.sql`AND s."channel" = ${opts.channel}::"SalesChannel"` : Prisma.empty}
    GROUP BY si."productId", si."productName", si."unit"
    ORDER BY ${opts.by === 'quantity' ? Prisma.sql`"totalQuantity"` : Prisma.sql`"totalRevenue"`} DESC
    LIMIT ${opts.take}
  `;
  return rows;
}
