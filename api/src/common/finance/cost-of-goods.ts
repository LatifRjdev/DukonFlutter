import { PrismaService } from '../../prisma/prisma.service';
import { COUNTED_SALE_STATUSES_SQL } from './net-sales';

/**
 * Cost of goods sold for one store over a period.
 *
 * Reads SaleItem.costPrice — the cost SNAPSHOT taken when the sale was made —
 * not the product's current costPrice. Re-pricing a product must not rewrite
 * the margin on sales that already happened.
 *
 * Returned units are netted off, over the same statuses revenue uses
 * (see net-sales.ts). The two have to move together or margins go wrong.
 *
 * A NULL costPrice contributes 0. None exist today (verified across every
 * store), but an import path that skipped the snapshot would silently
 * understate the result — and 0 is the only honest default, since the
 * historical cost cannot be reconstructed.
 *
 * Lives here rather than in either service because the finance dashboard and
 * the profit report both show this number, one tap apart. They each had their
 * own copy of the aggregate and the copies had already drifted: the reports
 * one omitted the refund term while its comment claimed parity. One
 * definition is what keeps the two screens agreeing.
 */
export async function computeCostOfGoods(
  prisma: PrismaService,
  storeId: string,
  startDate: Date,
  endDate: Date,
): Promise<number> {
  const rows = await prisma.$queryRaw<{ cogs: string | null }[]>`
    SELECT COALESCE(
      SUM((si."quantity" - si."refundedQuantity") * si."costPrice"), 0
    )::text AS cogs
    FROM sale_items si
    JOIN sales s ON s.id = si."saleId"
    WHERE s."storeId" = ${storeId}
      AND s."createdAt" >= ${startDate}
      AND s."createdAt" <= ${endDate}
      AND s."status" IN ${COUNTED_SALE_STATUSES_SQL}
  `;
  // ::text rather than ::float: a numeric(12,2) sum is exact in Postgres, and
  // routing it through text keeps it exact until Number() instead of through
  // float8.
  return Number(rows[0]?.cogs ?? 0);
}
