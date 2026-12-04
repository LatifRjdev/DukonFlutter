# Receipts are written and cannot be read

**Date:** 2026-10-09
**Branch:** `fix/receipt-serving`, based on `main` at `1461420`
**Scope:** make an uploaded payment receipt viewable, by the merchant who uploaded it and by an admin. API + both clients.

---

## The defect

A merchant pays by card, photographs the receipt and submits. The file lands on the API's disk at `uploads/receipts/<name>.jpg` and its path is stored in `Payment.receiptImage`. Nothing can then display it.

**Nothing serves `/uploads`.** There is no `useStaticAssets`, no `ServeStaticModule`, no static middleware anywhere in `main.ts` or `app.module.ts`. Both clients nevertheless treat `receiptImage` as if it addressed something:

- the app's `PaymentRecord._receiptUrl` ([subscription_state.dart:229-235](app/lib/presentation/blocs/subscription/subscription_state.dart#L229-L235)) strips the `/api` suffix off the base URL and appends the stored path, producing `{host}/uploads/receipts/abc.jpg`, then hands it to `Image.network`;
- the admin opens a preview on `p.receiptImage` ([subscriptions/page.tsx:372-374](admin/app/\(admin\)/subscriptions/page.tsx#L372-L374)).

Both request a path the server does not route. The image fails on every payment that has one.

### Why it survived

This is the third layer of the same feature failing in sequence, each fix revealing the next:

1. PR #85 found the app read `receiptUrl` while the API sends `receiptImage`, and fixed the key — including building this very URL.
2. The 2026-10-06 branch found the upload itself never reached the server: wrong route, wrong field, wrong order. Paying by card had recorded nothing at all.
3. With upload finally working, the file exists — and nothing serves it.

My own device verification is why layer 3 was not caught at the time. I confirmed the row in the database and the file on disk, wrote that I would check "both halves", and never opened the image. Confirming a file exists is not confirming it can be read.

## Design

### An authenticated route, not static serving

```
GET /stores/:storeId/subscription/payments/:paymentId/receipt
```

Serving `/uploads` statically would be one line and is the wrong answer. These are merchants' payment documents; the filenames are `${Date.now()}-${Math.round(Math.random()*1e9)}.jpg`, which is obscurity, not access control. Anyone who guesses one reads a stranger's receipt, and the project's own security rules put input validation and authorisation at system boundaries.

The route above inherits authentication and store scoping from the existing `/stores/:storeId/...` structure, and repeats the ownership check `uploadReceipt` already performs: the payment must belong to **this store's** subscription. A payment id from another merchant must 404, not stream.

It streams the file from disk and sets the content type from the stored extension. A row whose `receiptImage` is null, or whose file is missing from disk, returns 404 rather than an empty 200 — a blank image is indistinguishable from a slow one.

### `receiptImage` stays, and stops being treated as a URL

The column keeps its job: a marker that a receipt is attached, and the server-side path to it. What changes is the clients' reading of it — it was never an address, it is a path on a disk, and treating it as a URL is the original mistake.

The app's `PaymentRecord` therefore exposes `hasReceipt` (derived from the column being non-empty) and builds the endpoint URL from `storeId` and the payment's own id. `_receiptUrl`'s base-URL surgery goes away entirely.

### Both clients send the token

- **App:** `Image.network` accepts a `headers` map; the Bearer token goes there, from the same source `DioClient` uses.
- **Admin:** `<img src>` cannot send headers, so the preview fetches through the existing authenticated wrapper and renders the resulting blob. A token in a query string is not an acceptable substitute — it would be written to every access log it passes through.

### This also makes object storage a one-place change

Once the bytes are behind an endpoint, moving them to S3-compatible storage later replaces one handler's implementation. Leaving the path exposed as a URL would mean changing both clients a second time.

## Testing

- **Another merchant's payment id returns 404**, not the file. This is the assertion that matters; the happy path alone would pass against a route with no ownership check at all.
- **A payment with no receipt returns 404**, and so does one whose row points at a file that is not on disk.
- **The owner gets the bytes**, with a content type matching the extension.
- **Device:** upload a receipt and then *open it* — in the app's payment history and in the admin's preview. Both. The specific failure this spec exists to fix is that the file was present and the picture was not, so a check that stops at the database repeats the original mistake.

## Out of scope

Moving receipts off local disk. That decision belongs with hosting, is recorded in `docs/superpowers/plans/2026-10-08-release-readiness.md`, and this change is what makes it cheap when it comes.
