-- Postgres does not index foreign keys on its own. Without these, opening a
-- receipt or a report read every sale line of every store, and deleting an
-- account did so once per receipt and once per product.
CREATE INDEX "sale_items_saleId_idx" ON "sale_items"("saleId");
CREATE INDEX "sale_items_productId_idx" ON "sale_items"("productId");
CREATE INDEX "sales_shiftId_idx" ON "sales"("shiftId");
CREATE INDEX "loyalty_transactions_saleId_idx" ON "loyalty_transactions"("saleId");
