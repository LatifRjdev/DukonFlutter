-- Only additions: nothing existing is rewritten or dropped.

ALTER TYPE "ProductUnit" ADD VALUE 'BOX';

ALTER TABLE "shifts" ADD COLUMN "debtCollected" DECIMAL(12,2) NOT NULL DEFAULT 0;

ALTER TABLE "debt_payments" ADD COLUMN "shiftId" TEXT;
CREATE INDEX "debt_payments_shiftId_idx" ON "debt_payments"("shiftId");
ALTER TABLE "debt_payments" ADD CONSTRAINT "debt_payments_shiftId_fkey"
  FOREIGN KEY ("shiftId") REFERENCES "shifts"("id") ON DELETE SET NULL ON UPDATE CASCADE;

ALTER TABLE "expenses" ADD COLUMN "localId" TEXT;
CREATE UNIQUE INDEX "expenses_storeId_localId_key" ON "expenses"("storeId", "localId");
