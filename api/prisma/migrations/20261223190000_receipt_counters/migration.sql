-- Receipt numbers came from a Redis counter. Losing Redis restarted it at 1,
-- and every sale then failed on the unique (storeId, receiptNo).
CREATE TABLE "receipt_counters" (
    "storeId" TEXT NOT NULL,
    "lastNo" INTEGER NOT NULL DEFAULT 0,

    CONSTRAINT "receipt_counters_pkey" PRIMARY KEY ("storeId")
);

ALTER TABLE "receipt_counters" ADD CONSTRAINT "receipt_counters_storeId_fkey" FOREIGN KEY ("storeId") REFERENCES "stores"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- Carry on from the highest number each store has used. Online orders are
-- numbered ONLINE-<id> and do not take part.
INSERT INTO "receipt_counters" ("storeId", "lastNo")
SELECT "storeId", MAX(SUBSTRING("receiptNo" FROM 3)::INTEGER)
FROM "sales"
WHERE "receiptNo" ~ '^R-[0-9]{1,9}$'
GROUP BY "storeId";
