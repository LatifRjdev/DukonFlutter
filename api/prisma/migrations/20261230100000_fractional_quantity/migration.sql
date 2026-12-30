-- Sugar and fabric are sold by the gram and the centimetre. Whole numbers keep
-- their value; once a fraction is stored there is no way back without loss.

ALTER TABLE "products"
  ALTER COLUMN "quantity" SET DATA TYPE DECIMAL(12,3),
  ALTER COLUMN "minQuantity" SET DATA TYPE DECIMAL(12,3);

ALTER TABLE "stock_movements" ALTER COLUMN "quantity" SET DATA TYPE DECIMAL(12,3);

ALTER TABLE "sale_items"
  ALTER COLUMN "quantity" SET DATA TYPE DECIMAL(12,3),
  ALTER COLUMN "refundedQuantity" SET DATA TYPE DECIMAL(12,3),
  ADD COLUMN "unit" "ProductUnit" NOT NULL DEFAULT 'PCS';

UPDATE "sale_items" si SET "unit" = p."unit"
FROM "products" p WHERE p."id" = si."productId" AND p."unit" <> 'PCS';

ALTER TABLE "inventory_items"
  ALTER COLUMN "systemQty" SET DATA TYPE DECIMAL(12,3),
  ALTER COLUMN "actualQty" SET DATA TYPE DECIMAL(12,3),
  ALTER COLUMN "difference" SET DATA TYPE DECIMAL(12,3);

ALTER TABLE "inventory_count_items"
  ALTER COLUMN "expectedQty" SET DATA TYPE DECIMAL(12,3),
  ALTER COLUMN "actualQty" SET DATA TYPE DECIMAL(12,3);
