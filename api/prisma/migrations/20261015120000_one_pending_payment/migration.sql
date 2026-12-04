-- Makes "one pending request at a time" a database rule instead of an
-- application hope. requestChange checked with findFirst and then created,
-- with nothing between the two, so two simultaneous callers both passed —
-- and two pending rows are what let two admins each approve one.
--
-- Partial, so it costs nothing once a payment is settled, and it is exactly
-- the index requestChange's guard and adminApprovePayment's sibling-reject
-- both filter on.
CREATE UNIQUE INDEX IF NOT EXISTS payments_one_pending_per_subscription_idx
  ON payments ("subscriptionId") WHERE status = 'PENDING';

-- The foreign key had no index at all: confirmed against the live table,
-- which carried only payments_pkey. Three queries filter on it, one of them
-- on the user-facing path.
CREATE INDEX IF NOT EXISTS payments_subscription_created_idx
  ON payments ("subscriptionId", "createdAt" DESC);

-- The admin queue filters on status with no index, scanning every payment
-- ever recorded to find the few that are pending.
CREATE INDEX IF NOT EXISTS payments_pending_createdat_idx
  ON payments ("createdAt") WHERE status = 'PENDING';
