# Receipt Serving Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans. Steps use checkbox (`- [ ]`) syntax.

**Goal:** Make an uploaded payment receipt viewable — by the merchant who uploaded it and by an admin — without exposing it to anyone else.

**Architecture:** An authenticated streaming route under the existing `/stores/:storeId/subscription` controller, repeating the ownership check `uploadReceipt` already performs. Both clients stop treating `receiptImage` as a URL (it is a server-side path) and request the endpoint with their bearer token instead.

**Spec:** `docs/superpowers/specs/2026-10-09-receipt-serving-design.md`

**Worktree:** create one off `main` at `1461420`; branch `fix/receipt-serving` already holds the spec.

---

## Environment notes

Run `npm`/`npx` from `api/`, `flutter`/`dart` from `app/`, `npm` from `admin/`. **`npm ci` is needed in a fresh worktree**, and `api/.env` is gitignored — copy it from the main checkout or Prisma cannot connect.

### Traps, all of which have cost time on this codebase

- **Do NOT use the `Read` tool on existing files** — a hook truncates files with prior observations to line 1 and has killed several agents. Use `awk '{print NR": "$0}' <path>` / `grep -n`.
- **Never bypass git hooks.** A guard rejects the flag outright. A second guard rejects the whole Bash call if certain words appear anywhere in it, **including inside a commit message** — if a commit is blocked for no visible reason, write the message to a file and use `git commit --file <path>`.
- **Do NOT run plain `dart format <path>`** — it rewrites whole files. Check with `--output=none --set-exit-if-changed` and fix by hand.
- **Do NOT regenerate goldens.** Verify the Flutter suite in a CI-matched container instead, where the expected result is **zero** failures:
  `docker run --rm -v "$PWD":/w -w /w/app ghcr.io/cirruslabs/flutter:3.38.5 bash -lc "git config --global --add safe.directory /w && flutter pub get && flutter test"`
  Locally on macOS 22 goldens fail for rendering reasons and that number is not a signal.
- `npx tsc --noEmit` at 0 is the API gate; `npm run lint` is report-only against a ~3572-problem baseline. **Green Jest does not imply clean types** — ts-jest has let real type errors through here twice.
- The e2e tests hit the **real** dev Postgres. Initialise fixture ids to `''`: Prisma drops `undefined` filter fields, so `deleteMany({ where: { x: undefined } })` empties the table.
- Line numbers below are from `1461420`; match on quoted content.

---

## File structure

| File | Responsibility | Change |
|---|---|---|
| `api/src/modules/subscriptions/subscriptions.service.ts` | Resolve a payment's receipt path, enforcing store ownership | Modify |
| `api/src/modules/subscriptions/subscriptions.controller.ts` | The streaming route, beside `uploadReceipt` | Modify |
| `api/test/receipt-serving.e2e-spec.ts` | Ownership, missing receipt, missing file, happy path | **Create** |
| `app/lib/presentation/blocs/subscription/subscription_state.dart:229-235` | `_receiptUrl` goes; `hasReceipt` arrives | Modify |
| `app/lib/presentation/pages/settings/subscription_page.dart:703-714` | Request the endpoint with the auth header | Modify |
| `admin/app/(admin)/subscriptions/page.tsx:62,372-374,672-680` | Fetch through the authed wrapper, render a blob | Modify |

---

## Task 1: The route

**Files:** `subscriptions.service.ts`, `subscriptions.controller.ts`, `api/test/receipt-serving.e2e-spec.ts`

- [ ] **Step 1: Write the failing tests**

Create `api/test/receipt-serving.e2e-spec.ts`, fixture pattern copied from `api/test/payment-integrity.e2e-spec.ts` (read it first). Create **two** stores with their own subscriptions — the cross-ownership test needs a second one.

```ts
  it('should refuse a payment belonging to another store', async () => {
    // THE test. A happy-path check alone would pass against a route with no
    // ownership check at all, which is exactly the shape of bug that makes
    // one merchant's payment document readable by another.
    const foreign = await prisma.payment.create({
      data: {
        subscriptionId: otherSubscriptionId,
        amount: 400, currency: 'TJS', method: 'CARD', status: 'PENDING',
        receiptImage: 'uploads/receipts/does-not-matter.jpg',
      },
    });

    await expect(
      subs.getReceiptPath(storeId, foreign.id),
    ).rejects.toThrow(NotFoundException);
  });

  it('should refuse a payment that has no receipt', async () => {
    const bare = await prisma.payment.create({
      data: {
        subscriptionId, amount: 400, currency: 'TJS',
        method: 'CASH', status: 'PENDING',
      },
    });
    await expect(subs.getReceiptPath(storeId, bare.id))
      .rejects.toThrow(NotFoundException);
  });

  it('should return the stored path for the owning store', async () => {
    const mine = await prisma.payment.create({
      data: {
        subscriptionId, amount: 400, currency: 'TJS', method: 'CARD',
        status: 'PENDING', receiptImage: 'uploads/receipts/mine.jpg',
      },
    });
    await expect(subs.getReceiptPath(storeId, mine.id))
      .resolves.toBe('uploads/receipts/mine.jpg');
  });
```

- [ ] **Step 2: Run them — expect failure for a missing method**, not a failed assertion.

```bash
cd api && npx jest --config test/jest-e2e.json receipt-serving
```

- [ ] **Step 3: Add the service method**

In `subscriptions.service.ts`, beside `uploadReceipt`:

```ts
  /**
   * The stored path of a payment's receipt, for the store that owns it.
   *
   * The ownership check is the point. These are merchants' payment documents
   * and the filenames are a timestamp plus a random number — obscurity, not
   * access control — so the route must prove the caller owns the payment
   * rather than trusting that an id is hard to guess.
   *
   * Mirrors uploadReceipt's check exactly: same subscription lookup, same
   * findFirst scoped by subscriptionId. A payment from another store is "not
   * found", not "forbidden" — a 403 would confirm the id exists.
   */
  async getReceiptPath(storeId: string, paymentId: string): Promise<string> {
    const subscription = await this.prisma.subscription.findUnique({
      where: { storeId },
    });
    if (!subscription) {
      throw new NotFoundException('Subscription not found');
    }

    const payment = await this.prisma.payment.findFirst({
      where: { id: paymentId, subscriptionId: subscription.id },
    });
    if (!payment?.receiptImage) {
      throw new NotFoundException('Receipt not found');
    }

    return payment.receiptImage;
  }
```

- [ ] **Step 4: Add the route**

In `subscriptions.controller.ts`, in the `@Controller('stores/:storeId/subscription')` class (line 62), after `uploadReceipt` ends and before `@Get('payments')` at line 131:

```ts
  @Get('payments/:paymentId/receipt')
  @ApiOperation({ summary: "Stream a payment's receipt image" })
  async getReceipt(
    @Param('storeId') storeId: string,
    @Param('paymentId') paymentId: string,
    @Res() res: Response,
  ) {
    const stored = await this.subscriptionsService.getReceiptPath(
      storeId,
      paymentId,
    );

    // The column holds a path relative to the API's working directory, not a
    // URL — treating it as one is the defect this route replaces. `resolve`
    // against cwd, then refuse anything that escapes the uploads directory:
    // the value comes from the database, but a path-traversal there must not
    // become a file read anywhere on disk.
    const uploadsRoot = resolve(process.cwd(), 'uploads');
    const absolute = resolve(process.cwd(), stored);
    if (!absolute.startsWith(uploadsRoot + sep)) {
      throw new NotFoundException('Receipt not found');
    }
    if (!existsSync(absolute)) {
      // A row pointing at a file that is gone. 404 rather than an empty 200:
      // a blank image is indistinguishable from a slow one.
      throw new NotFoundException('Receipt file is missing');
    }

    res.sendFile(absolute);
  }
```

Add the imports this needs: `Res` from `@nestjs/common`, `Response` from `express`, `resolve`/`sep` from `path`, `existsSync` from `fs`.

- [ ] **Step 5: Run the tests and the types**

```bash
cd api && npx jest --config test/jest-e2e.json receipt-serving
npx jest src/modules/subscriptions
npx tsc --noEmit ; echo "tsc exit=$?"
```

- [ ] **Step 6: Prove the ownership check is load-bearing**

```bash
cd api
cp src/modules/subscriptions/subscriptions.service.ts /tmp/s.keep
# Anchored on getReceiptPath's OWN next line. `uploadReceipt` earlier in the
# file has an identical findFirst, and an unanchored pattern mutates THAT
# instead — all three tests then pass, which looks like a shared-fixture
# problem and is not. Check the count is 1 before trusting the run.
perl -0pi -e 's/(where: \{ id: paymentId, subscriptionId: subscription\.id \},\n    \}\);\n    if \(!payment\?\.receiptImage\))/where: { id: paymentId },\n    });\n    if (!payment?.receiptImage)/s' src/modules/subscriptions/subscriptions.service.ts
npx jest --config test/jest-e2e.json receipt-serving 2>&1 | grep -E "✕|✓"
cp /tmp/s.keep src/modules/subscriptions/subscriptions.service.ts ; rm -f /tmp/s.keep
git status --short
```
Expected: only "should refuse a payment belonging to another store" fails; clean tree after.

**If it still passes, check the mutation landed before blaming the fixture.** The first version of this step used an unanchored pattern and silently mutated `uploadReceipt`, whose `findFirst` is identical — every test passed and the step read as a fixture fault when nothing was wrong with the fixtures.

- [ ] **Step 7: Live check**

Rebuild (`npm run build`, confirm `dist/main.js`), restart, then with **one** login (the throttle is 100/60s):

```bash
# a real payment id with a receipt, taken from the database
curl -s -o /dev/null -w "owner: HTTP %{http_code}\n" \
  "http://localhost:4455/api/stores/$S/subscription/payments/$P/receipt" -H "Authorization: Bearer $T"
curl -s -o /dev/null -w "no auth: HTTP %{http_code}\n" \
  "http://localhost:4455/api/stores/$S/subscription/payments/$P/receipt"
curl -s -o /dev/null -w "old static path: HTTP %{http_code}\n" \
  "http://localhost:4455/uploads/receipts/<file>"
```
Expected: 200, 401, 404. **The third matters** — it confirms the bytes are not also reachable without authentication.

- [ ] **Step 8: Commit.**

---

## Task 2: The app requests the endpoint

**Files:** `subscription_state.dart:229-235`, `subscription_page.dart:703-714`, the bloc test

- [ ] **Step 1: Write the failing test** in `subscription_bloc_test.dart`: a payment whose `receiptImage` is `'uploads/receipts/x.jpg'` must produce `hasReceipt == true`, and one with no `receiptImage` must produce `false`. Assert `hasReceipt`, not a URL — the model stops owning URL construction.

- [ ] **Step 2: Run it, expect a compile error** (no such getter).

- [ ] **Step 3: Replace `_receiptUrl`** in `subscription_state.dart`. Delete the method and the `receiptUrl` field; add:

```dart
  /// Whether a receipt is attached. NOT a URL — `receiptImage` is a path on
  /// the API's disk, and the two clients treating it as an address is why the
  /// image never loaded: nothing serves /uploads, and now nothing should.
  /// The page builds the endpoint URL from the store and this payment's id.
  final bool hasReceipt;
```
parsed as `hasReceipt: (json['receiptImage'] as String?)?.isNotEmpty ?? false`. Update `props` and every construction site — find them with `grep -rn "PaymentRecord(" lib test`.

- [ ] **Step 4: Point the page at the endpoint.** At `subscription_page.dart:703-714`, gate on `payment.hasReceipt` and give `Image.network` the endpoint URL plus the token:

```dart
Image.network(
  '${ApiEndpoints.baseUrl}/stores/$storeId/subscription/payments/${payment.id}/receipt',
  headers: {'Authorization': 'Bearer $token'},
  …
)
```
Read how `DioClient` obtains the token and use the same source — do not invent a second path to it. If it is only reachable asynchronously, say so in your report rather than caching it somewhere new.

- [ ] **Step 5:** `flutter analyze`, the bloc tests, the format check, and the containerised full suite (zero failures expected).

- [ ] **Step 6: Commit.**

---

## Task 3: The admin renders a blob

**Files:** `admin/app/(admin)/subscriptions/page.tsx:62,372-374,672-680`

- [ ] **Step 1:** `receiptPreview` currently holds `p.receiptImage` — a path. It must hold an object URL instead. On click, fetch the endpoint through the admin's existing authenticated wrapper (find it; do not add `fetch` with a hand-rolled header if a wrapper exists), take the blob, and `URL.createObjectURL`.

- [ ] **Step 2: Revoke it.** `URL.revokeObjectURL` when the dialog closes, or every preview leaks a blob for the page's lifetime.

- [ ] **Step 3:** The row needs the store id to build the URL. Check what the admin's payment list already has in scope; if the store id is not there, say so rather than threading a new prop blindly — the admin's subscription list may be cross-store.

- [ ] **Step 4:** `cd admin && npx tsc --noEmit` and the admin's own tests.

- [ ] **Step 5: Commit.**

---

## Task 4: Open the picture

The spec exists because a previous verification stopped at "the file is on disk". Do not repeat that.

- [ ] **Step 1:** On the emulator, as a merchant: pick a plan, pay by card, attach a photo, submit.
- [ ] **Step 2:** Open Настройки → Подписка → payment history and **look at the receipt**. Not the badge, not the row — the image.
- [ ] **Step 3:** In the admin panel, open the same payment's preview and **look at the image**.
- [ ] **Step 4:** Restore the dev database: delete the payment you created and its file under `api/uploads/receipts/`. Confirm the store ends as it started — BUSINESS / ACTIVE / no discount / 4 payments.
- [ ] **Step 5: Full gates** — `api`: `npm test` and `npx tsc --noEmit`; `app`: the containerised suite at zero failures, `flutter analyze`, `dart run tool/check_i18n.dart`; `admin`: `npx tsc --noEmit`.
