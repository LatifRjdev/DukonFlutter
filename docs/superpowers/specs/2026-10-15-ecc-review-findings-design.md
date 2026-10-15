# What four specialist reviews found

**Date:** 2026-10-15
**Source:** `ecc:database-reviewer`, `ecc:security-reviewer`, `ecc:typescript-reviewer`, `ecc:flutter-reviewer`, run over the subscription and payment work of the previous week.

Six earlier review rounds had covered spec compliance, whether each test could actually fail, comment accuracy, and dead code. None of them looked at concurrency, file-content validation, index coverage, or Flutter idiom. These four did.

**Verification status, stated plainly.** I personally confirmed only the database findings — the unconditional `payment.update` at `subscriptions.service.ts:463` and that `payments` carries no index but its primary key. The other three are relayed; their authors gave evidence, and two of them verified by running isolated repros, but I did not reproduce them.

---

## 1. Two admins can approve two payments for one period

**The defect this branch was built to close is still reachable, from the other row.**

`adminApprovePayment` reads the payment's status *outside* the transaction and never re-checks it inside. Two admins approving two pending payments for the same subscription:

- Both read `PENDING`. Both proceed.
- A commits: its payment → `APPROVED`, subscription extended, the sibling `updateMany` flips B's payment → `REJECTED`.
- B then runs. Its `payment.update` is `where: { id: paymentId }` with **no status condition**, so it writes `APPROVED` straight over the `REJECTED` A just set.

Both end `APPROVED`. The sibling-reject guard works, but nothing stops a later transaction overwriting its result.

The period happens not to double today, because both transactions read the same stale `currentPeriodEnd` and add the same fixed 30 days. That is a coincidence of the current constant, not a guarantee.

**The precondition.** `requestChange`'s one-pending-at-a-time guard is check-then-act: `findFirst` then `create`, no transaction, no constraint. Two concurrent requests both pass. I closed the sequential case and left the parallel one.

### Fix

A partial unique index makes the guard atomic and is exactly the index the queries want:

```sql
CREATE UNIQUE INDEX payments_one_pending_per_subscription_idx
  ON payments ("subscriptionId") WHERE status = 'PENDING';
```

And inside the approval, every write re-verifies what it is acting on: `payment.updateMany({ where: { id, status: 'PENDING' }, … })` with a `count === 1` check, throwing `ConflictException` otherwise. The array `$transaction` becomes an interactive one so the subscription row is locked before the new period is computed, forcing the second approval to see the first's committed value rather than the same stale base.

**Order: first.** This is not a scale problem. It needs a second person in the admin panel, and it touches money.

## 2. The upload's file-type check enforces nothing

`fileFilter` tests `file.mimetype` — a client-supplied header, trivially forged. The stored extension comes from `file.originalname`, independently. So the sender controls what extension lands on disk while the filter inspects a value they also control.

**Why this is not an active hole today, and what that depends on.** `helmet` applies a strict CSP globally — `default-src 'none'`, no `unsafe-inline` — and it is in force when the file is streamed back, so script inside a served SVG will not run. The reviewer checked this rather than assuming it.

That CSP is the only thing standing between this and stored XSS. Loosen it for any unrelated reason and this becomes exploitable with no other change. And arbitrary HTML already renders inline in the browser of the admin who approves money — no script required for a phishing vector.

### Fix

Validate the bytes, not the headers: check magic numbers against an allow-list, derive the stored extension from the **validated** type rather than from `originalname`, and serve with `Content-Disposition: attachment` so a receipt is never rendered inline whatever it contains.

**Order: second.** It holds today on one setting that someone could reasonably weaken without knowing it load-bearing.

## 3. `payments` has no index but its primary key

Confirmed against the live table. The foreign key `subscriptionId` is unindexed, and three queries filter on it: `requestChange`'s duplicate guard (on the user-facing path), `getPaymentHistory`, and the sibling-reject `updateMany`. The admin queue filters on `status` with no index either.

`getReceiptPath` and `uploadReceipt` are the exception and need nothing — they filter by primary key and narrow in memory.

```sql
CREATE INDEX payments_subscription_created_idx
  ON payments ("subscriptionId", "createdAt" DESC);

CREATE INDEX payments_pending_createdat_idx
  ON payments ("createdAt") WHERE status = 'PENDING';
```

Free at four rows. Linear scans on every plan-change request once the table reaches thousands.

**Order: third**, but it ships with §1 — the partial unique index there is part of the same migration.

## 4. The migration locks the whole table for its backfill

My hand-written migration puts `ALTER TABLE … ADD COLUMN` and three backfill `UPDATE`s in one transaction. Postgres holds locks until commit, not until the statement ends, so the `ACCESS EXCLUSIVE` the `ALTER` takes is held through three sequential scans — blocking every reader and writer of `payments` for the duration.

Invisible at four rows; an outage window at scale. Split the backfill out of the migration, or batch it.

The reviewer also caught that my `AND "requestedPlan" IS NULL` guard on each `UPDATE` does nothing: the three `LIKE` patterns are mutually exclusive and every row starts null on a first run. Harmless, but the comment claims protection it does not provide.

**Order: fourth**, and only matters before this migration runs against a large table — which, since it has already run here, means a fresh production database.

## 5. `as PlanFeatures` casts from `any`

`.map(flag => [flag, config[flag]])` yields an array of **arrays**, not of tuples, so `Object.fromEntries` falls through to its `any`-returning overload. The cast therefore checks nothing at all — weaker than an ordinary unsound cast, which at least demands some overlap. One `as const` on the literal fixes it.

This does **not** undo what Task 1's review verified by experiment: adding a flag absent from the Prisma model still fails `tsc` at the `config[flag]` indexing. That protection is real and comes from a different mechanism. The cast simply contributes nothing.

Alongside it, four `dto.plan as any` sites, one of which — `requestedPlan: dto.plan as any` — I added last week, carrying the old pattern into the new typed column. The DTOs declare their own enums that duplicate Prisma's; using Prisma's directly removes the need for any of the four.

**Order: fifth.** Nothing is broken; the protection claimed is just absent.

## 6. Flutter: three from the page and the gate

- **`PlanGateBuilder` holds only by an invariant in another file.** Its guard conflates "already asked for this store" with "the bloc has never loaded". Once the bloc leaves `SubscriptionInitial` it can never re-ask, even if `storeId` changes. `app.dart` keying the subtree by store is what saves it — enforced three files away, not by this widget. My device check could not have caught this, because there the subtree really is rebuilt.
- **Every non-`Loaded` emission blanks the screen.** Pull-to-refresh and plan submission both wipe the rendered cards and history and reset the scroll position — the opposite of what `RefreshIndicator` exists for.
- **Six `_build*` methods instead of widgets**, with no `buildWhen`, so the whole page is reconstructed on every emission with no element reuse and no keys on the plan cards.

Also: `catch (_)` around the receipt upload swallows `TypeError` and reports it as the soft "request sent, receipt did not attach". I discussed this during that branch's review, judged it acceptable, and was wrong — a real bug is then indistinguishable from a network hiccup, to the merchant and to telemetry alike. Narrow it to `on DioException`.

**Order: sixth**, except the `catch (_)` narrowing, which is a two-line change and should ride with whatever lands first.

---

## Not in scope here

`npm audit` reports 97 vulnerabilities, 4 critical, all transitive — `uuid` via `exceljs`, `node-telegram-bot-api`, `@google-cloud/storage`, `firebase-admin`. None reach the payment path, though `exceljs` is reachable from the admin subscriptions export. Its own piece of work.

`@SkipThrottle()` on the three admin money routes: admin-gated and idempotent per id, so the ceiling it removes bounds a compromised admin token rather than an outside attacker. Worth a second look, not a defect.
