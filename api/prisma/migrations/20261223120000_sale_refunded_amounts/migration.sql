-- How much of a sale has been given back.
--
-- Until now a refund left only two traces: a status and the refundedQuantity
-- on each line. Nothing recorded the money, so the shift drawer subtracted the
-- WHOLE sale total for a one-unit return.
--
-- refundedAmount: value of the returned goods, after both discounts.
-- refundedDebt:   the part of it that cancelled debt instead of being paid out.
ALTER TABLE "sales"
  ADD COLUMN "refundedAmount" DECIMAL(12,2) NOT NULL DEFAULT 0,
  ADD COLUMN "refundedDebt" DECIMAL(12,2) NOT NULL DEFAULT 0;

-- Backfill with the same arithmetic SalesService.refund uses. A fully returned
-- sale is its exact total; summing its lines could be a rounding step off.
UPDATE "sales" SET "refundedAmount" = "total" WHERE "status" = 'RETURNED';

UPDATE "sales" s
SET "refundedAmount" = LEAST(s."total", ROUND(r.gross *
  CASE WHEN s."subtotal" > 0 THEN 1 - s."discount" / s."subtotal" ELSE 1 END, 2))
FROM (
  SELECT "saleId", SUM("total" * "refundedQuantity" / "quantity") AS gross
  FROM "sale_items" WHERE "quantity" > 0 GROUP BY "saleId"
) r
WHERE r."saleId" = s."id" AND s."status" = 'PARTIALLY_RETURNED';

-- Debt at sale time, less what was paid off, less what is still owed, is what
-- refunds cancelled.
UPDATE "sales" s
SET "refundedDebt" = GREATEST(0, LEAST(s."refundedAmount",
  s."total" - (s."paidAmount" - s."change") - s."debtAmount"
  - COALESCE((SELECT SUM(p."amount") FROM "debt_payments" p WHERE p."saleId" = s."id"), 0)))
WHERE s."status" IN ('RETURNED', 'PARTIALLY_RETURNED');
