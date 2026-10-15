# Approval Race Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans. Steps use checkbox (`- [ ]`) syntax.

**Goal:** Make it impossible for one subscription to end up with two approved payments for one period, however many admins click at once.

**Scope:** items §1, §3 and the `catch (_)` line of §6 from `docs/superpowers/specs/2026-10-15-ecc-review-findings-design.md`. The other findings — upload content validation, the migration's lock window, `as const`, and the Flutter page/gate work — are **not** here. They are real and each needs its own pass; bundling them would make this one unreviewable, and only this one is about money.

**Architecture:** A partial unique index turns the one-pending-at-a-time rule into something the database enforces rather than something the application hopes for. Approval moves to an interactive transaction where every write re-checks the state it is acting on, so a second concurrent approval sees the first's committed result instead of the same stale read.

**Base:** `main` at `1461420`. API only — nothing under `app/` except the two-line `catch` narrowing.

---

## Environment notes

Run `npm`/`npx` from `api/`. `api/node_modules` and `api/.env` exist in the main checkout; a fresh worktree needs `npm ci` and a copied `.env` (it is gitignored).

- **Do NOT use the `Read` tool on existing files** — a hook truncates files with prior observations to line 1 and has killed several agents. Use `awk '{print NR": "$0}' <path>` / `grep -n`.
- **Never bypass git hooks.** A guard rejects the flag; a second guard rejects the whole Bash call if certain words appear anywhere in it, **including in a commit message** — if a commit is blocked for no visible reason, write the message to a file and use `git commit --file <path>`.
- **`prisma migrate dev` cannot run here.** Migrations are written by hand, applied with `psql`, and registered with `npx prisma migrate resolve --applied <name>`. The journal was repaired on 2026-10-08 and is consistent; do not disturb it.
- **The e2e tests hit the real dev Postgres.** Initialise fixture ids to `''` — Prisma drops `undefined` filter fields, so `deleteMany({ where: { x: undefined } })` empties the table. The database must end as it started: **4 payments**, store `ccb89fc3-95e9-47d0-9437-8c1079cbc4c2` on BUSINESS/ACTIVE with no discount.
- `npx tsc --noEmit` at 0 is the gate; `npm run lint` is report-only against a ~3572-problem baseline. Green Jest does not imply clean types — run both.
- **`npx prisma generate` after any schema change**, or `tsc` fails against a stale client. This has bitten twice.

---

## Task 1: Let the database enforce one pending payment

`requestChange`'s guard is `findFirst` then `create` with no transaction and no constraint — two concurrent calls both pass. That is the precondition for the race in Task 2, so it is closed first.

- [ ] **Step 1: Write the failing test**

Append to `api/test/payment-integrity.e2e-spec.ts`:

```ts
  it('should not create two pending payments when two requests race', async () => {
    // The guard is check-then-act: findFirst, then create, with nothing
    // between them. Sequential callers are stopped; simultaneous ones are
    // not, and two pending rows are the precondition for two approvals.
    const results = await Promise.allSettled([
      subs.requestChange(storeId, { plan: 'BUSINESS', paymentMethod: 'CASH' } as any),
      subs.requestChange(storeId, { plan: 'PREMIUM', paymentMethod: 'CASH' } as any),
    ]);

    const created = results.filter((r) => r.status === 'fulfilled').length;
    expect(created).toBe(1);

    // On the row count too: an exception thrown after the insert would
    // satisfy the count above while leaving exactly the duplicate it exists
    // to prevent.
    const pending = await prisma.payment.count({
      where: { subscriptionId, status: 'PENDING' },
    });
    expect(pending).toBe(1);
  });
```

- [ ] **Step 2: Run it.** Expect failure — both calls succeed, `created` is 2. If it passes, the two calls are not actually overlapping; make them start together before concluding the guard works.

- [ ] **Step 3: Add the index.** Create `api/prisma/migrations/<timestamp>_one_pending_payment/migration.sql`:

```sql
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
```

Mirror the two non-unique indexes in `schema.prisma` as `@@index` entries on `Payment` so the schema and the database agree. **Prisma cannot express a partial unique index**, so the first one lives only in SQL — say so in a comment on the model, or the next `migrate diff` will look like drift.

- [ ] **Step 4: Check for existing duplicates before applying.** The unique index fails if any subscription already has two pending rows:

```bash
docker exec dukonpro-db psql -U dukonpro -d dukonpro -c \
  "SELECT \"subscriptionId\", count(*) FROM payments WHERE status='PENDING' GROUP BY 1 HAVING count(*) > 1;"
```
Expected: no rows. **If there are any, stop** — they must be resolved deliberately, not auto-rejected by a migration.

- [ ] **Step 5: Apply and register.**

```bash
cd api
docker exec -i dukonpro-db psql -U dukonpro -d dukonpro < prisma/migrations/<name>/migration.sql
npx prisma migrate resolve --applied <name>
npx prisma generate
```

- [ ] **Step 6: Translate the violation into a clean error.** A unique-violation surfaces as Prisma `P2002`. `requestChange` keeps its `findFirst` check — it gives the common sequential case a good message — and gains a `catch` that converts `P2002` on this index into the same `ConflictException`, so the racing caller gets the same answer as the sequential one.

- [ ] **Step 7: Run the tests, `tsc`, and confirm the row count** is back to 4 with the store untouched.

- [ ] **Step 8: Commit.**

---

## Task 2: Approval re-checks what it is acting on

`adminApprovePayment` reads the payment's status outside the transaction, and its own `payment.update` is `where: { id: paymentId }` with no status condition — so a second transaction writes `APPROVED` over the `REJECTED` the first just set.

- [ ] **Step 1: Write the failing test.** With the Task 1 index in place, two pending rows can no longer be created through the API, so insert them directly — this is also the shape of data that already exists from before the index.

```ts
  it('should not approve a payment another admin already superseded', async () => {
    const [a, b] = await Promise.all([
      prisma.payment.create({ data: { subscriptionId, amount: 400, currency: 'TJS',
        method: 'CASH', status: 'PENDING', requestedPlan: 'BUSINESS' } }),
      prisma.payment.create({ data: { subscriptionId, amount: 400, currency: 'TJS',
        method: 'CASH', status: 'PENDING', requestedPlan: 'BUSINESS' } }),
    ]);
    const before = await prisma.subscription.findUnique({ where: { id: subscriptionId } });

    const results = await Promise.allSettled([
      subs.adminApprovePayment(subscriptionId, a.id, 'admin-a'),
      subs.adminApprovePayment(subscriptionId, b.id, 'admin-b'),
    ]);

    // Exactly one approval may succeed. The other must be refused, not
    // silently win by overwriting the first's result.
    expect(results.filter((r) => r.status === 'fulfilled')).toHaveLength(1);

    const approved = await prisma.payment.count({
      where: { subscriptionId, status: 'APPROVED', id: { in: [a.id, b.id] } },
    });
    expect(approved).toBe(1);

    // And the period moved once. The status counts alone would not catch a
    // double extension, which is the failure that costs money.
    const after = await prisma.subscription.findUnique({ where: { id: subscriptionId } });
    const days = (after!.currentPeriodEnd.getTime() - before!.currentPeriodEnd.getTime()) / 86400000;
    expect(Math.round(days)).toBe(30);
  });
```

- [ ] **Step 2: Run it.** Expect failure: two approved payments. Note which assertion fails — if the day count is already 30 that is the coincidence the spec describes (both transactions read the same stale `currentPeriodEnd`), not evidence the code is safe.

- [ ] **Step 3: Rewrite the approval as an interactive transaction.** Replace the array `$transaction` with `this.prisma.$transaction(async (tx) => { … })` and, inside it:

- lock the subscription row first — `await tx.$queryRaw\`SELECT id FROM subscriptions WHERE id = ${subscriptionId} FOR UPDATE\`` — so the period is computed from a value no other transaction can be changing;
- re-read the subscription **inside** the transaction and compute `newPeriodEnd` from that, not from the read taken before it;
- claim the payment conditionally: `const claimed = await tx.payment.updateMany({ where: { id: paymentId, status: 'PENDING' }, data: { status: 'APPROVED', reviewedAt: now, reviewedBy } })`, and `if (claimed.count !== 1) throw new ConflictException('This payment has already been resolved')`;
- then the subscription update and the sibling-reject `updateMany`, unchanged.

Keep the existing pre-transaction checks — the early return on an already-`APPROVED` payment and the refusal on a `REJECTED` one give better messages for the ordinary case. They stop being the only defence.

- [ ] **Step 4: Run everything** — the new test, `npx jest src/modules/subscriptions`, the other e2e specs, `npx tsc --noEmit`.

**Existing unit specs will need their fake Prisma to support an interactive transaction** — a callback form as well as the array form. Updating them is correct; say which and why.

- [ ] **Step 5: Prove each guard separately.** Two mutations, each failing its own test and only it:

```bash
cd api
cp src/modules/subscriptions/subscriptions.service.ts /tmp/s.keep

# (a) drop the status condition from the claim
perl -0pi -e 's/where: \{ id: paymentId, status: .PENDING. \}/where: { id: paymentId }/' src/modules/subscriptions/subscriptions.service.ts
npx jest --config test/jest-e2e.json payment-integrity 2>&1 | grep -E "✕|✓"
cp /tmp/s.keep src/modules/subscriptions/subscriptions.service.ts

# (b) drop the row lock
perl -0pi -e 's/await tx\.\$queryRaw.*?FOR UPDATE.*?;\n//s' src/modules/subscriptions/subscriptions.service.ts
npx jest --config test/jest-e2e.json payment-integrity 2>&1 | grep -E "✕|✓"
cp /tmp/s.keep src/modules/subscriptions/subscriptions.service.ts ; rm -f /tmp/s.keep
git status --short
```

**Anchor each pattern on something unique.** A previous plan's mutation silently hit an identical `findFirst` in a different method, every test passed, and the step read as a fixture fault when nothing was wrong. Before trusting a run, check the substitution count is 1.

- [ ] **Step 6: Commit.**

---

## Task 3: Narrow the receipt-upload catch

Two lines, and it rides here because it is too small for its own branch.

`subscription_bloc.dart`'s `catch (_)` around the upload swallows `TypeError` as readily as a network failure and reports both as "request sent, receipt did not attach". A real bug is then invisible to the merchant and to telemetry alike. I judged this acceptable during that branch's review and was wrong.

- [ ] **Step 1:** Narrow to `on DioException catch (_)`, letting anything else propagate.
- [ ] **Step 2:** The existing test that stubs the upload to throw `NetworkException` must still pass — check what `DioClient` actually throws before assuming; if it maps to a project exception type rather than a raw `DioException`, narrow to that instead and say so.
- [ ] **Step 3:** `flutter analyze`, the bloc tests, and the format check. **Do not run `dart format` on the file**; verify with `--output=none --set-exit-if-changed`.
- [ ] **Step 4: Commit.**

---

## Task 4: Gates

- [ ] `cd api && npx jest && npx tsc --noEmit` — both clean.
- [ ] The Flutter suite in a CI-matched container, where **zero** failures is the expected result:
  `docker run --rm -v "$PWD":/w -w /w/app ghcr.io/cirruslabs/flutter:3.38.5 bash -lc "git config --global --add safe.directory /w && flutter pub get && flutter test"`
  The local macOS count of 22 golden failures is rendering, not a signal.
- [ ] Database back to 4 payments, store BUSINESS/ACTIVE/no discount, and the three new indexes present:
  `docker exec dukonpro-db psql -U dukonpro -d dukonpro -c "\d payments"`
- [ ] Then superpowers:finishing-a-development-branch.
