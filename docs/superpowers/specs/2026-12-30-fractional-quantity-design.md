# Selling by weight: fractional quantities and real units

**Date:** 2026-12-30
**Finding:** B4 in `docs/qa/2026-12-29-mobile-check.md`
**Status:** accepted by the owner and built on 2026-12-30, on top of PR 115 and PR 117. Not deployed. Line numbers below are those of the code before the change.
**Scope:** API, database and Flutter app. The admin panel does not show quantities.

---

## Rules

1. `KG`, `L` and `M` may be fractional. `PCS`, `PACK` and `BOX` stay whole. The app does not let the cashier type a fraction there, and the server refuses it.
2. Three decimals, `Decimal(12,3)`. More than three is refused, not rounded, except in Excel import, where a formula may leave `10.299999999999999`.
3. Every line total is rounded to 0.01, half up, on the server and in the app alike. The subtotal is the sum of rounded lines.
4. A receipt line remembers the unit it was sold in.
5. A product cannot move to a whole unit while its stock or its minimum is fractional.
6. API fields and routes keep their names and stay JSON numbers. New fields are only added.
7. Older app builds get no special support. They show 10 for 10.5, and `as int` casts may break some screens. The app is not published, so test phones are updated. The server ships before the app.

Out of scope: scales, barcodes that carry a weight, selling by amount ("sugar for 10 somoni"), average cost. Intake keeps writing the last purchase price to `costPrice`.

## Database

One migration, data kept:

| Table | Columns | From |
|---|---|---|
| `products` | `quantity`, `minQuantity` | Int |
| `stock_movements` | `quantity` | Int |
| `sale_items` | `quantity`, `refundedQuantity` | Int |
| `inventory_count_items` | `expectedQty`, `actualQty` | Float |
| `inventory_items` | `systemQty`, `actualQty`, `difference` | Int, not used by code |

`sale_items` also gains `unit ProductUnit NOT NULL DEFAULT 'PCS'`, filled from `products`.

Going back to whole numbers loses nothing only until the first fractional row, so take a database backup before the release.

## Server

One helper, `api/src/common/quantity/`, holds the rules: which units allow a fraction, the DTO validator (above 0, or 0 where a zero is valid; at most three decimals), and the check of a quantity against a unit. Refusals carry a `code`: `QUANTITY_NOT_WHOLE`, `UNIT_NEEDS_WHOLE_STOCK`. The first one's message is in English: the app reads the product name out of it, and the i18n linter forbids Cyrillic in that pattern.

**Trap: a Prisma `Decimal` must not be compared with `<` or `>=`.** Two Decimals compare as text, so `Decimal(10.5) <= Decimal(9.5)` is true and `Decimal(9) >= Decimal(10)` is true. `0 + Decimal(1) + Decimal(2)` is `"012"`. TypeScript accepts all three. Use `.lt()`, `.gte()`, `.add()`, and test each place with 9 against 10.

| Place | Today | Change |
|---|---|---|
| `create-sale`, `refund-sale`, `create-stock-movement`, `ecommerce-webhook` DTOs | `@Min(1)` refuses 0.3 | shared validator |
| `sales.service.ts:151-163` | line total not rounded | round, check unit, store `unit` |
| `sales.service.ts:718,784,830` | number arithmetic | Decimal methods |
| `products.service.ts:155,350` | number arithmetic | Decimal methods |
| `products.service.ts` create, update | no unit check | rules 1 and 5 |
| `inventory-counts.service.ts:189` | `Math.round` turns 10.5 into 11 | exact difference |
| `import-file.ts:179` | 10.5 becomes 10 without a word | read "10,5" and 10.5; a fraction of a whole unit is a row error |
| `net-sales.ts:67` | `::int` rounds the total | `::float`, add `unit` |
| `ecommerce-outbound.service.ts:71` | bypasses the interceptor, would send `"10.5"` | send a number |
| `ecommerce-orders.service.ts:145,180,230,371` | number arithmetic | Decimal methods, rounded lines, `unit` |
| `stock-alerts.service.ts:74,97` | number arithmetic, fixed "шт" | Decimal methods, real unit |
| `telegram.service.ts:163` | bare number | number with unit |
| `shifts.service.ts:274` | no unit | add `unit` |

## App

One helper, `app/lib/core/utils/quantity.dart`: round to three decimals, read "1,5" and "1.5", show `1,5` or `10`, tell whether a unit allows a fraction. Quantities become `double`. It replaces `whole_number.dart` in the screens; whole units keep the present message.

- **Reading:** `as int` crashes on 1.5 and `.toInt()` cuts it. Replace both in the local and remote data sources, the models, the repositories, `delivery_detail_page.dart:27` and `reports_page.dart:135,141`.
- **Phone database:** an `INTEGER` column in SQLite keeps 1.5 as it is, so quantities need no conversion. `sale_items.unit` needs version 3 (`main` is already at 2) and an `onUpgrade` that adds the column. The database that ships is opened in `lib/injection.dart`; `data/datasources/local/database.dart` is not used.
- **Till and refund:** + and − step by 1. − removes a cart line as it does now when 1 or less is left, + stops at the stock on hand, and in a refund at what is left to return. Tapping the number opens a field.
- **Cart count:** a line sold by weight counts as one item, so 1.5 kg and 2 pieces read as 3 and not 3.5.
- **Units:** `ProductUnit` learns `box`, which reads as "шт" today. The fixed "шт" goes from `productDetailStockRemainingValue`, `transactionDetailItemQtyLine`, `lowStockAlertBody`, `reportsQuantityUnitsLine`, `financeDashboardQuantityUnit`, `pos_checkout_page.dart:654` and `delivery_detail_page.dart:249`. Texts change in ru, tg and uz.
- **Receipts:** screen, PDF and printer show `1,533 кг`. The printer gives the number 2 columns of 12, which is too narrow, so it prints `1,533 кг x 12.50` under the name (a letter x: cp1251 has no ×). On all three, pieces keep their one-line form and every other unit, packs and boxes included, gets the second line.
- **Refused offline:** `QUANTITY_NOT_WHOLE` gets its own words on the "not sent" page.
- **Narrow phones (320 dp):** beside the name, a weight left it no room. At the till and in a refund the + and − of a weighed line sit under the name; in the stock count the field is 104 wide, because 1234,567 cut off reads as 34,567.
- Every new entity field goes into `props`.

## Order of work

Each step starts with a failing test.

1. Quantity helper and validator on the server.
2. Migration, checked on a throwaway Postgres with rows made before it: same quantities, `unit` filled.
3. Product create and update, intake, write-off.
4. Sale and refund. Cases: 1.5 × 12.50 = 18.75; 1.333 × 9.99 = 13.32; stock 10.5 against 9.5; three returns of 0.5 out of 1.5 give back exactly what was paid.
5. Inventory count, Excel import, webshop in and out.
6. Reports, shift report, alerts, Telegram receipt.
7. Quantity helper in the app, entities, data sources, phone database version 3 with an upgrade test.
8. Cart, checkout, refund, intake, inventory count, product form.
9. Receipts, reports, texts in three languages.
10. Whole check: API unit tests and `tsc --noEmit`; e2e on an own Postgres (never port 5435); the app suite against the known golden failures; `flutter analyze`.
11. Android emulator: receive 10.5 kg, sell 1.5, return 0.5, count the rest; stock, money, receipt and reports agree. The same path with a product sold in pieces. Cart and receipt on a narrow screen in ru, tg and uz.

## Release

Backup, server with its migration, then the app.
