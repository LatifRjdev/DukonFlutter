# Play Store Release Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Take DukonPro from "cannot ship" to an Android App Bundle that installs, reaches a real server, and passes Google Play review.

**Architecture:** Nine workstreams in dependency order. Workstream H (deploy the API) is the long pole and gates everything, so it starts first and runs in parallel with the code work. The only substantial feature is account deletion, which Google Play requires and which the database currently forbids at the schema level. Everything else is assets, text, config, and git hygiene.

**Tech Stack:** Flutter 3.38 / Dart 3.10 (app), NestJS + Prisma + Postgres (api), Next.js 16 (admin), fastlane + GitHub Actions (release), `scripts/brand` Node pipeline (assets).

---

## Scope note

This plan spans several independent subsystems — infrastructure, two codebases, store assets, legal text and CI configuration. Normally each would get its own plan. They are kept together here because they must happen in a specific order and the goal is a single auditable route to release. Each workstream is self-contained and can be executed, reviewed and committed on its own.

---

## Verified facts — do not re-derive

Everything below was checked against the repository on 2026-11-11. Re-deriving it costs hours.

| Fact | Evidence | Consequence |
|---|---|---|
| `main` still ships Flutter's logo | `main:app/assets/icon/icon.png` measures mean hue **200**; the brand mark measures **248** | Workstream B is a blocker, not a nicety |
| No production API exists | `https://api.dukonpro.com/api/health` → connection fails; the name appears only as an example in `docs/deployment.md:58` | Workstream H is the critical path |
| Release builds cannot ship a broken API URL | [`main.dart:76-79`](../../../app/lib/main.dart#L76-L79) throws `StateError` unless `API_BASE_URL` starts with `https://`; `app/fastlane/Fastfile:30-35` refuses to build without it | The guard works — do not weaken it |
| Release signing falls back to debug silently | `app/android/app/build.gradle.kts` uses `signingConfigs.getByName("debug")` when `key.properties` is absent | A local release build is **not** proof of a signable artifact |
| Three Prisma relations block user deletion | `Store.owner` (line 56), `Staff.user` (line 510), `Notification.user` (line 1082) have **no `onDelete`**, so Prisma defaults to `Restrict` | `prisma.user.delete()` fails today; Workstream C needs a migration |
| Two relations already cascade | `RefreshToken.user` (line 43), `FcmToken.user` (line 1066) | Leave them alone |
| PRs #66–#70 are stale | Every file they promise already exists in `main` — `balance_page.dart`, `credits_page.dart`, `delivery_list_page.dart`, `inventory_count_page.dart`, `telegram_bot_settings_page.dart`, `subscription_bloc.dart`, `discounts_page.dart`. All are `CONFLICTING` and dated 2026-04-12 | **Close them. Merging would revert newer work.** |
| PR #65 is live | Its two test files are absent from `main`; `MERGEABLE`, +210 lines | Merge it |
| No GitHub secrets are configured | `gh secret list` exits 0 with empty output | `deploy.yml` cannot run |
| Listing text is within limits | title 8, short 62, full 2019 characters | No work needed |
| Screenshots are valid | 5 files, 1080×2400 | Minimum is 2 — no work needed |
| Privacy policy URL is live | `https://latifrjdev.github.io/dukonpro-privacy/` → HTTP 200 | Reuse this site for the deletion page |
| Sentry is undisclosed | `docs/privacy-policy-ru.md` contains **zero** occurrences of "Sentry"; it is a dependency in `app/pubspec.yaml`, `api/package.json` and `admin/package.json` | Workstream D |

---

## File Structure

| File | Responsibility |
|---|---|
| `api/prisma/migrations/*_user_deletion_cascade/migration.sql` | makes the three blocking relations cascade |
| `api/src/modules/users/users.service.ts` | gains `deleteAccount()` |
| `api/src/modules/users/users.controller.ts` | gains `DELETE /users/me` |
| `api/src/modules/users/dto/delete-account.dto.ts` | password confirmation payload |
| `api/test/account-deletion.e2e-spec.ts` | proves deletion, cascade and the staff guard |
| `app/lib/presentation/pages/settings/delete_account_page.dart` | confirmation screen |
| `app/lib/core/router/route_names.dart` | `deleteAccount` route |
| `app/lib/l10n/app_ru.arb` | new `deleteAccount*` key block |
| `docs/privacy-policy-ru.md` | Sentry disclosure + deletion section |
| `scripts/brand/feature-graphic.mjs` | generates the 1024×500 Play asset |
| `app/android/fastlane/metadata/android/ru-RU/images/featureGraphic.png` | generated, committed |

---

## Workstream A — Clear the board

Seven open PRs make it impossible to see what is actually pending. Five are stale.

### Task A1: Close the five stale pull requests

- [ ] **Step 1: Confirm each PR's content is already in `main`**

Run:
```bash
cd /Users/latifrjdev/Downloads/01_Проекты/Dukon
for f in \
 app/lib/presentation/pages/finance/balance_page.dart \
 app/lib/presentation/pages/finance/credits_page.dart \
 app/lib/presentation/pages/delivery/delivery_list_page.dart \
 app/lib/presentation/pages/inventory/inventory_count_page.dart \
 app/lib/presentation/pages/settings/telegram_bot_settings_page.dart \
 app/lib/presentation/blocs/subscription/subscription_bloc.dart \
 app/lib/presentation/pages/settings/discounts_page.dart ; do
  git cat-file -e main:"$f" 2>/dev/null && echo "IN MAIN   $f" || echo "MISSING   $f"
done
```
Expected: all seven print `IN MAIN`. **If any prints `MISSING`, stop and report — the premise of this task is wrong.**

- [ ] **Step 2: Close them with an explanation**

```bash
for pr in 66 67 68 69 70; do
  gh pr close $pr --comment "Closing as superseded. Every file this branch introduces is already present on main — the work landed by another route. The branch is seven months old and conflicts with main; merging it would revert newer work. Verified file-by-file on 2026-11-11."
done
```

- [ ] **Step 3: Confirm only the live PRs remain**

Run: `gh pr list --state open`
Expected: only #86 and #65.

### Task A2: Merge the two live pull requests

- [ ] **Step 1: Merge the widget tests**

```bash
gh pr merge 65 --squash --delete-branch
```

- [ ] **Step 2: Merge the brand mark**

```bash
gh pr merge 86 --squash --delete-branch
```

- [ ] **Step 3: Verify the brand mark actually landed on main**

```bash
git fetch origin && git checkout main && git pull
cd scripts/brand && npm install && npm run verify
```
Expected: `✓ every brand asset check passed`

This is the real proof. The verifier checks hue, size, alpha and safe-zone containment across the shipped platform outputs, not just the source assets.

- [ ] **Step 4: Confirm Flutter's logo is gone from every surface**

```bash
cd /Users/latifrjdev/Downloads/01_Проекты/Dukon/scripts/brand
node -e "
const sharp=require('sharp');
const F=[['launcher Android','../../app/android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png'],
         ['iOS 1024','../../app/ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-1024x1024@1x.png'],
         ['splash Android','../../app/android/app/src/main/res/drawable/background.png'],
         ['listing Google Play','../../app/android/fastlane/metadata/android/ru-RU/images/icon.png']];
(async()=>{for(const [n,f] of F){
 const {channels}=await sharp(f).flatten({background:'#808080'}).stats();
 const [r,g,b]=channels.slice(0,3).map(c=>c.mean/255);
 const mx=Math.max(r,g,b),mn=Math.min(r,g,b),d=mx-mn;let h=0;
 if(d){h=mx===r?((g-b)/d)%6:mx===g?(b-r)/d+2:(r-g)/d+4;h=(h*60+360)%360;}
 console.log(n.padEnd(22),'hue='+h.toFixed(0), (h>225&&h<275)?'OK':'STILL FLUTTER');
}})();"
```
Expected: four lines, all `OK`.

- [ ] **Step 5: Remove the worktree**

```bash
cd /Users/latifrjdev/Downloads/01_Проекты/Dukon
git worktree remove .worktrees/brand-mark
```

---

## Workstream H — Deploy the API (start this first; it is the critical path)

Nothing else matters if the app cannot reach a server. This is calendar time, not coding time, so begin it before the code workstreams and let them run in parallel.

### Task H1: Stand up the production API

**Reference:** `docs/deployment/minimal-server-guide.md` is the existing runbook. Follow it; this task only adds the acceptance criteria.

- [ ] **Step 1: Provision the host and DNS**

Pick the real domain. `api.dukonpro.com` appears in `docs/deployment.md` as an example and does **not** resolve today — decide whether that is the intended name and register it, or choose another.

- [ ] **Step 2: Deploy and obtain a TLS certificate**

The app refuses any non-HTTPS base URL in release mode ([`main.dart:76`](../../../app/lib/main.dart#L76)), so plain HTTP is not an option even for a first test.

- [ ] **Step 3: Verify the health endpoint from outside your network**

```bash
curl -sS -o /dev/null -w "%{http_code} %{time_total}s\n" https://<your-domain>/api/health
```
Expected: `200` and under 2 seconds. Run it from a phone on mobile data, not only from your machine — a server reachable only on your LAN is the exact failure this workstream exists to prevent.

- [ ] **Step 4: Verify TLS is valid, not self-signed**

```bash
curl -sS https://<your-domain>/api/health >/dev/null && echo "certificate accepted"
```
Expected: `certificate accepted`. A self-signed certificate makes `curl` fail here and makes the Android release build fail at runtime.

- [ ] **Step 5: Record the exact base URL**

Write it down including the `/api` suffix, e.g. `https://api.dukonpro.com/api`. Workstreams G and I both need this exact string. `app/fastlane/Fastfile:32-33` states the suffix requirement explicitly.

---

## Workstream C — Account deletion

Google Play has required this since 2024 for every app with sign-in: a way to delete the account **inside** the app, and a **publicly reachable URL** describing deletion that works without installing the app. Neither exists.

The database forbids it today. Three relations default to `Restrict`, so `prisma.user.delete()` throws.

**Design decision, stated so it is not re-litigated:** deleting a user cascades to the stores they own and everything beneath those stores, because for this product the owner *is* the business and "delete my data" means exactly that. But deletion is **refused** when a store the user owns still has other active staff — removing someone else's workplace without warning is not a defensible default. The user is told to remove staff or transfer the store first.

### Task C1: Make the blocking relations cascade

**Files:**
- Modify: `api/prisma/schema.prisma:56`, `:510`, `:1082`
- Create: `api/prisma/migrations/<timestamp>_user_deletion_cascade/migration.sql` (generated)

- [ ] **Step 1: Prove deletion is blocked today**

Create `api/test/account-deletion.e2e-spec.ts`:

```ts
import { Test } from '@nestjs/testing';
import { INestApplication } from '@nestjs/common';
import { AppModule } from '../src/app.module';
import { PrismaService } from '../src/common/prisma/prisma.service';

describe('account deletion', () => {
  let app: INestApplication;
  let prisma: PrismaService;

  beforeAll(async () => {
    const moduleRef = await Test.createTestingModule({ imports: [AppModule] }).compile();
    app = moduleRef.createNestApplication();
    await app.init();
    prisma = app.get(PrismaService);
  });

  afterAll(async () => { await app.close(); });

  it('should delete an owner and cascade their store when no other staff remain', async () => {
    const user = await prisma.user.create({
      data: { phone: '+992900000091', name: 'Delete Me', password: 'x' },
    });
    const store = await prisma.store.create({
      data: { name: 'Doomed Store', ownerId: user.id, category: 'GROCERY' },
    });

    await prisma.user.delete({ where: { id: user.id } });

    expect(await prisma.user.findUnique({ where: { id: user.id } })).toBeNull();
    expect(await prisma.store.findUnique({ where: { id: store.id } })).toBeNull();
  });
});
```

- [ ] **Step 2: Run it and watch it fail for the documented reason**

Run: `cd api && npm run test:e2e -- account-deletion`
Expected: FAIL with a Prisma foreign-key error naming the `Store_ownerId_fkey` constraint. **If it passes, the schema already cascades and this task is unnecessary — stop and report.**

Note: `api/test/` runs against the real development database (see memory note "API e2e tests hit the dev database"). The test above creates and deletes its own rows; the phone number `+992900000091` is chosen to avoid collision with QA fixtures.

- [ ] **Step 3: Add the cascade rules to the schema**

In `api/prisma/schema.prisma`, line 56, change:
```prisma
  owner     User          @relation("StoreOwner", fields: [ownerId], references: [id])
```
to:
```prisma
  owner     User          @relation("StoreOwner", fields: [ownerId], references: [id], onDelete: Cascade)
```

Line 510, change:
```prisma
  user       User      @relation(fields: [userId], references: [id])
```
to:
```prisma
  user       User      @relation(fields: [userId], references: [id], onDelete: Cascade)
```

Line 1082, change:
```prisma
  user      User     @relation(fields: [userId], references: [id])
```
to:
```prisma
  user      User     @relation(fields: [userId], references: [id], onDelete: Cascade)
```

- [ ] **Step 4: Generate and apply the migration**

```bash
cd api && npx prisma migrate dev --name user_deletion_cascade
```
Expected: a new folder under `api/prisma/migrations/` and `Your database is now in sync with your schema.`

- [ ] **Step 5: Run the test again**

Run: `cd api && npm run test:e2e -- account-deletion`
Expected: PASS.

- [ ] **Step 6: Commit**

```bash
git add api/prisma/schema.prisma api/prisma/migrations api/test/account-deletion.e2e-spec.ts
git commit -m "feat(api): let a user deletion cascade to their stores and staff rows

Store.owner, Staff.user and Notification.user carried no onDelete, so
Prisma defaulted to Restrict and prisma.user.delete() threw a foreign-key
error. Account deletion is a Google Play requirement, so the constraint
had to go. Everything beneath Store already cascaded."
```

### Task C2: The deletion endpoint

**Files:**
- Create: `api/src/modules/users/dto/delete-account.dto.ts`
- Modify: `api/src/modules/users/users.service.ts`
- Modify: `api/src/modules/users/users.controller.ts`
- Modify: `api/test/account-deletion.e2e-spec.ts`

- [ ] **Step 1: Write the failing tests for the service**

Append to `api/test/account-deletion.e2e-spec.ts`, inside the existing `describe`:

```ts
  it('should refuse deletion when an owned store still has other staff', async () => {
    const owner = await prisma.user.create({
      data: { phone: '+992900000092', name: 'Owner', password: 'x' },
    });
    const colleague = await prisma.user.create({
      data: { phone: '+992900000093', name: 'Colleague', password: 'x' },
    });
    const store = await prisma.store.create({
      data: { name: 'Staffed Store', ownerId: owner.id, category: 'GROCERY' },
    });
    await prisma.staff.create({
      data: { storeId: store.id, userId: colleague.id, role: 'CASHIER' },
    });

    const service = app.get(UsersService);
    await expect(service.deleteAccount(owner.id, 'correct-password'))
      .rejects.toThrow(/staff/i);

    expect(await prisma.user.findUnique({ where: { id: owner.id } })).not.toBeNull();

    await prisma.staff.deleteMany({ where: { storeId: store.id } });
    await prisma.store.delete({ where: { id: store.id } });
    await prisma.user.deleteMany({ where: { id: { in: [owner.id, colleague.id] } } });
  });

  it('should refuse deletion when the password is wrong', async () => {
    const user = await prisma.user.create({
      data: { phone: '+992900000094', name: 'Wrong Pass', password: await bcrypt.hash('right', 10) },
    });

    const service = app.get(UsersService);
    await expect(service.deleteAccount(user.id, 'wrong')).rejects.toThrow(/password/i);

    expect(await prisma.user.findUnique({ where: { id: user.id } })).not.toBeNull();
    await prisma.user.delete({ where: { id: user.id } });
  });
```

Add these imports at the top of the file:
```ts
import * as bcrypt from 'bcrypt';
import { UsersService } from '../src/modules/users/users.service';
```

- [ ] **Step 2: Run and watch both fail**

Run: `cd api && npm run test:e2e -- account-deletion`
Expected: FAIL — `service.deleteAccount is not a function`.

- [ ] **Step 3: Write the DTO**

`api/src/modules/users/dto/delete-account.dto.ts`:

```ts
import { ApiProperty } from '@nestjs/swagger';
import { IsString, MinLength } from 'class-validator';

export class DeleteAccountDto {
  @ApiProperty({
    description:
      'Текущий пароль. Требуется, чтобы удаление нельзя было выполнить с ' +
      'чужого незаблокированного устройства.',
  })
  @IsString()
  @MinLength(6)
  password!: string;
}
```

- [ ] **Step 4: Implement the service method**

Add to `api/src/modules/users/users.service.ts`. The file already imports `PrismaService` and injects it as `private prisma`; add these imports at the top if they are not present:

```ts
import { BadRequestException, UnauthorizedException } from '@nestjs/common';
import * as bcrypt from 'bcrypt';
```

Then add the method:

```ts
  /**
   * Deletes the account and everything that cascades from it: the stores this
   * user owns, and all products, sales, customers and documents beneath them.
   *
   * Refuses when an owned store still has other staff — deleting someone
   * else's workplace without warning is not a safe default. The caller is told
   * to remove the staff or transfer the store first.
   */
  async deleteAccount(userId: string, password: string): Promise<void> {
    const user = await this.prisma.user.findUnique({ where: { id: userId } });
    if (!user) {
      throw new UnauthorizedException('Пользователь не найден');
    }

    const passwordMatches = await bcrypt.compare(password, user.password);
    if (!passwordMatches) {
      throw new UnauthorizedException('Неверный пароль');
    }

    const blockingStaff = await this.prisma.staff.findFirst({
      where: {
        store: { ownerId: userId },
        userId: { not: userId },
      },
      include: { store: { select: { name: true } } },
    });

    if (blockingStaff) {
      throw new BadRequestException(
        `В магазине «${blockingStaff.store.name}» есть другие сотрудники. ` +
          'Удалите их или передайте магазин другому владельцу, затем повторите.',
      );
    }

    await this.prisma.user.delete({ where: { id: userId } });
  }
```

- [ ] **Step 5: Run the tests**

Run: `cd api && npm run test:e2e -- account-deletion`
Expected: PASS, three tests.

- [ ] **Step 6: Expose the endpoint**

Add to `api/src/modules/users/users.controller.ts`. It already imports `CurrentUser`; add `Delete`, `Body`, `HttpCode`, `HttpStatus` to the `@nestjs/common` import and `ApiOperation` / `ApiResponse` to the swagger import if absent.

```ts
  @Delete('me')
  @HttpCode(HttpStatus.NO_CONTENT)
  @ApiOperation({
    summary: 'Удалить свой аккаунт и все связанные данные',
    description:
      'Требование Google Play. Удаляет пользователя, принадлежащие ему ' +
      'магазины и все данные внутри них. Операция необратима.',
  })
  @ApiResponse({ status: 204, description: 'Аккаунт удалён' })
  @ApiResponse({ status: 400, description: 'В магазине остались сотрудники' })
  @ApiResponse({ status: 401, description: 'Неверный пароль' })
  async deleteAccount(
    @CurrentUser('id') userId: string,
    @Body() dto: DeleteAccountDto,
  ): Promise<void> {
    await this.usersService.deleteAccount(userId, dto.password);
  }
```

Add the DTO import:
```ts
import { DeleteAccountDto } from './dto/delete-account.dto';
```

- [ ] **Step 7: Verify the route is registered**

```bash
cd api && npm run build && node -e "
const { NestFactory } = require('@nestjs/core');
" 2>/dev/null; grep -rn "Delete('me')" api/src/modules/users/users.controller.ts
```
Expected: the line is found. Then start the API locally and confirm:
```bash
cd api && npm run start:dev &
sleep 12
curl -s -o /dev/null -w "%{http_code}\n" -X DELETE http://localhost:4455/api/users/me
```
Expected: `401` (no token) — which proves the route exists and is guarded. A `404` means it is not registered.

- [ ] **Step 8: Commit**

```bash
git add api/src/modules/users api/test/account-deletion.e2e-spec.ts
git commit -m "feat(api): DELETE /users/me for account deletion

Google Play requires an in-app way to delete the account. Confirms with
the current password, refuses while an owned store still has other staff,
and otherwise lets the cascade from the previous commit remove the user's
stores and everything beneath them."
```

### Task C3: The in-app deletion screen

**Files:**
- Create: `app/lib/presentation/pages/settings/delete_account_page.dart`
- Modify: `app/lib/core/router/route_names.dart`
- Modify: `app/lib/core/router/app_router.dart`
- Modify: `app/lib/presentation/pages/settings/settings_page.dart`
- Modify: `app/lib/l10n/app_ru.arb`
- Test: `app/test/presentation/pages/settings/delete_account_page_test.dart`

**Convention note:** per `.claude/rules/mobile-l10n.md`, `app_ru.arb` is the template locale and the only file to hand-edit; `app_tg.arb` and `app_uz.arb` are translated separately, and `app_localizations*.dart` are generated — never edit them. Keys live in contiguous prefix blocks, so all `deleteAccount*` keys go together.

- [ ] **Step 1: Add the localization keys**

In `app/lib/l10n/app_ru.arb`, add a contiguous block (place it after the existing `settings*` block to keep prefix grouping intact):

```json
  "deleteAccountTitle": "Удаление аккаунта",
  "@deleteAccountTitle": { "description": "Заголовок экрана удаления аккаунта" },
  "deleteAccountWarning": "Это действие необратимо. Будут удалены ваш аккаунт, ваши магазины и все данные в них: товары, продажи, клиенты, долги и отчёты.",
  "deleteAccountPasswordLabel": "Введите пароль для подтверждения",
  "deleteAccountConfirmButton": "Удалить аккаунт навсегда",
  "deleteAccountCancelButton": "Отмена",
  "deleteAccountSuccess": "Аккаунт удалён",
  "deleteAccountStaffBlocked": "В магазине остались сотрудники. Удалите их или передайте магазин, затем повторите.",
  "deleteAccountWrongPassword": "Неверный пароль",
  "deleteAccountEntry": "Удалить аккаунт",
  "@deleteAccountEntry": { "description": "Пункт в настройках, ведущий на экран удаления" },
```

- [ ] **Step 2: Regenerate localizations**

```bash
cd app && flutter gen-l10n
```
Expected: no errors. `app/lib/l10n/l10n_untranslated.json` will now list the ten new keys as missing for `tg` and `uz` — that file is a tracked backlog artifact, which is expected and correct.

- [ ] **Step 3: Add the route name**

In `app/lib/core/router/route_names.dart`, add alongside the other settings routes:

```dart
  static const String deleteAccount = '/settings/delete-account';
```

- [ ] **Step 4: Write the failing widget test**

`app/test/presentation/pages/settings/delete_account_page_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:dukonpro/l10n/app_localizations.dart';
import 'package:dukonpro/presentation/pages/settings/delete_account_page.dart';

Widget _wrap(Widget child) => MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('ru'),
      home: child,
    );

void main() {
  testWidgets('shows the irreversible-loss warning', (tester) async {
    await tester.pumpWidget(_wrap(const DeleteAccountPage()));
    await tester.pumpAndSettle();

    expect(find.textContaining('необратимо'), findsOneWidget);
  });

  testWidgets('keeps the confirm button disabled until a password is typed',
      (tester) async {
    await tester.pumpWidget(_wrap(const DeleteAccountPage()));
    await tester.pumpAndSettle();

    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNull);

    await tester.enterText(find.byType(TextField), 'some-password');
    await tester.pump();

    final enabled = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(enabled.onPressed, isNotNull);
  });
}
```

- [ ] **Step 5: Run and watch it fail**

Run: `cd app && flutter test test/presentation/pages/settings/delete_account_page_test.dart`
Expected: FAIL — `delete_account_page.dart` does not exist.

- [ ] **Step 6: Write the screen**

`app/lib/presentation/pages/settings/delete_account_page.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/router/route_names.dart';
import '../../../injection.dart';
import '../../widgets/common/app_snackbar.dart';
import 'package:dukonpro/l10n/app_localizations.dart';

/// Account deletion. Required by Google Play for any app with sign-in.
///
/// Deliberately not a one-tap action: the user must type their password, and
/// the warning spells out exactly what is destroyed.
class DeleteAccountPage extends StatefulWidget {
  const DeleteAccountPage({super.key});

  @override
  State<DeleteAccountPage> createState() => _DeleteAccountPageState();
}

class _DeleteAccountPageState extends State<DeleteAccountPage> {
  final _controller = TextEditingController();
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    final l10n = AppLocalizations.of(context)!;
    setState(() => _submitting = true);
    try {
      await sl<DioClient>().delete(
        ApiEndpoints.deleteAccount,
        data: {'password': _controller.text},
      );
      if (!mounted) return;
      AppSnackbar.success(context, l10n.deleteAccountSuccess);
      context.go(RouteNames.login);
    } catch (e) {
      if (!mounted) return;
      final message = e.toString().contains('401')
          ? l10n.deleteAccountWrongPassword
          : l10n.deleteAccountStaffBlocked;
      AppSnackbar.error(context, message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final canSubmit = _controller.text.isNotEmpty && !_submitting;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.deleteAccountTitle)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(Icons.warning_amber_rounded,
                  size: 56, color: theme.colorScheme.error),
              const SizedBox(height: 16),
              Text(l10n.deleteAccountWarning, style: theme.textTheme.bodyLarge),
              const SizedBox(height: 24),
              TextField(
                controller: _controller,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: l10n.deleteAccountPasswordLabel,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: canSubmit ? _confirm : null,
                style: FilledButton.styleFrom(
                  backgroundColor: theme.colorScheme.error,
                  minimumSize: const Size.fromHeight(48),
                ),
                child: _submitting
                    ? const SizedBox(
                        height: 20, width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(l10n.deleteAccountConfirmButton),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _submitting ? null : () => context.pop(),
                child: Text(l10n.deleteAccountCancelButton),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
```

- [ ] **Step 7: Add the endpoint constant**

In `app/lib/core/constants/api_endpoints.dart`, next to the other user routes:

```dart
  static const String deleteAccount = '/users/me';
```

- [ ] **Step 8: Run the tests**

Run: `cd app && flutter test test/presentation/pages/settings/delete_account_page_test.dart`
Expected: PASS, two tests.

- [ ] **Step 9: Wire the route**

In `app/lib/core/router/app_router.dart`, add alongside the other settings routes:

```dart
      GoRoute(
        path: RouteNames.deleteAccount,
        builder: (context, state) => const DeleteAccountPage(),
      ),
```
and import the page.

- [ ] **Step 10: Add the settings entry**

In `app/lib/presentation/pages/settings/settings_page.dart`, add a destructive row at the **end** of the last section card, visually separated from normal navigation per the project's own destructive-action convention:

```dart
                            _buildTile(
                              icon: Icons.delete_forever_outlined,
                              iconColor: Theme.of(context).colorScheme.error,
                              title: l10n.deleteAccountEntry,
                              onTap: () => context.push(RouteNames.deleteAccount)),
```

Match the surrounding `_buildTile` call signature exactly — read the neighbouring calls before writing this, since the helper's parameters are local to this file.

- [ ] **Step 11: Verify the whole app still analyses and tests**

```bash
cd app && dart analyze && flutter test
```
Expected: analyzer clean. 18 golden tests fail locally on macOS — that is a known, pre-existing condition recorded in the project's memory, not a regression. Any other failure is yours.

**Do not run `dart format`** on this repository with Dart 3.10 — it rewrites hundreds of unrelated lines per file.

- [ ] **Step 12: Commit**

```bash
git add app/lib/presentation/pages/settings/delete_account_page.dart \
        app/lib/core/router/route_names.dart \
        app/lib/core/constants/api_endpoints.dart \
        app/lib/core/router/app_router.dart \
        app/lib/presentation/pages/settings/settings_page.dart \
        app/lib/l10n/app_ru.arb app/lib/l10n/l10n_untranslated.json \
        app/test/presentation/pages/settings/delete_account_page_test.dart
git commit -m "feat(app): in-app account deletion

Google Play requires a way to delete the account from inside the app.
Password-confirmed, with the warning naming exactly what is destroyed."
```

### Task C4: The public deletion page

Google Play requires a URL that explains deletion and is reachable **without installing the app**. The privacy policy already lives at `https://latifrjdev.github.io/dukonpro-privacy/` and returns HTTP 200, so that site is the natural home.

- [ ] **Step 1: Write the page**

In the repository backing `latifrjdev.github.io/dukonpro-privacy`, add `delete-account.html` (or a section with an anchor) containing, in Russian:

- how to delete from inside the app: Настройки → Удалить аккаунт → ввести пароль → подтвердить
- what is deleted: аккаунт, магазины, товары, продажи, клиенты, долги, отчёты
- what is retained and for how long: резервные копии удаляются в течение 90 дней — this must match `docs/privacy-policy-ru.md` exactly
- an email for users who cannot access the app: `info@itlsolutions.net`

- [ ] **Step 2: Verify it is live and public**

```bash
curl -s -o /dev/null -w "%{http_code}\n" -L https://latifrjdev.github.io/dukonpro-privacy/delete-account.html
```
Expected: `200`. Open it in a private browser window too — a page that needs a login does not satisfy the requirement.

- [ ] **Step 3: Record the URL**

It goes into the Play Console under Data safety → Account deletion. Write it down for Workstream I.

---

## Workstream D — Privacy policy and data safety

### Task D1: Disclose Sentry and document deletion

**Files:**
- Modify: `docs/privacy-policy-ru.md`

- [ ] **Step 1: Confirm the gap still exists**

Run: `grep -c Sentry docs/privacy-policy-ru.md`
Expected: `0`. If it is non-zero, someone has already fixed this — read the section and skip to step 3.

- [ ] **Step 2: Add Sentry to the third-party section**

In `docs/privacy-policy-ru.md`, section «4. Передача третьим лицам», add to the existing list:

```markdown
- **Sentry** — для диагностики сбоев. Передаются: модель устройства, версия ОС,
  версия приложения, трассировка ошибки и идентификатор пользователя. Данные
  используются только для поиска причин сбоев и не передаются дальше.
```

This is factual: `sentry_flutter` is in `app/pubspec.yaml`, `@sentry/nestjs` and `@sentry/profiling-node` in `api/package.json`, `@sentry/nextjs` in `admin/package.json`. The app binds the user to Sentry — `_bindSentryUser` appears in `app/lib/presentation/blocs/auth/auth_bloc.dart`, which is why the user identifier is listed.

- [ ] **Step 3: Replace the deletion promise with the real procedure**

Section «7. Хранение и удаление» currently promises deletion without saying how. Replace its body with:

```markdown
- Данные аккаунта хранятся пока аккаунт активен
- Удалить аккаунт можно в приложении: **Настройки → Удалить аккаунт**
- Удаляются: аккаунт, принадлежащие вам магазины и все данные внутри них —
  товары, продажи, клиенты, долги, отчёты
- Удаление необратимо и выполняется сразу
- Резервные копии удаляются в течение 90 дней
- Если доступа к приложению нет, напишите на info@itlsolutions.net
```

Note the change of substance: the old text said «при удалении аккаунта все данные удаляются в течение 30 дней», which no longer matches the implementation built in Workstream C — deletion is immediate. The policy must describe what the code does.

- [ ] **Step 4: Publish the updated policy**

The live copy at `https://latifrjdev.github.io/dukonpro-privacy/` is a separate repository. Update it there too, then verify both match:

```bash
curl -s -L https://latifrjdev.github.io/dukonpro-privacy/ | grep -c -i sentry
```
Expected: at least `1`.

- [ ] **Step 5: Commit**

```bash
git add docs/privacy-policy-ru.md
git commit -m "docs: disclose Sentry and describe real account deletion

Sentry collects device data in the app, the API and the admin panel but
appeared nowhere in the policy, which is a Data Safety mismatch. The
deletion section promised 30 days; deletion is now immediate, so the
text had to follow the code."
```

---

## Workstream E — Feature graphic

Google Play requires a 1024×500 feature graphic. `app/android/fastlane/metadata/android/ru-RU/images/` holds only an icon and screenshots.

### Task E1: Generate it from the brand pipeline

**Files:**
- Create: `scripts/brand/feature-graphic.mjs`
- Create: `app/android/fastlane/metadata/android/ru-RU/images/featureGraphic.png`
- Modify: `scripts/brand/package.json`
- Modify: `scripts/brand/verify.mjs`

This must come **after** Workstream A merges PR #86, because it imports the brand geometry.

- [ ] **Step 1: Write the generator**

`scripts/brand/feature-graphic.mjs`:

```js
// Google Play's feature graphic: exactly 1024x500, no alpha, no text that
// repeats the app name (Play overlays the title itself).
// Derived from geometry.mjs like every other asset — never hand-edited.
import sharp from 'sharp';
import { resolve } from 'node:path';
import { CANVAS, CENTRE, MARK_SCALE, MARK_PATH, gradientDef, GRADIENT_ID } from './geometry.mjs';
import { outline, CAP_RATIO } from './wordmark.mjs';

const W = 1024;
const H = 500;
const OUT = resolve(
  import.meta.dirname,
  '../../app/android/fastlane/metadata/android/ru-RU/images/featureGraphic.png',
);

const MARK_PX = 190;
const TYPE_PX = 64;
const GAP = 34;

const a = outline('Dukon', TYPE_PX, -0.03);
const b = outline('Pro', TYPE_PX, -0.03);
const typeW = a.width + b.width;
const blockW = MARK_PX + GAP + typeW;
const left = (W - blockW) / 2;
const markTop = (H - MARK_PX) / 2;
const baseY = H / 2 + (CAP_RATIO * TYPE_PX) / 2;

const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}">
<defs>${gradientDef(GRADIENT_ID)}</defs>
<rect width="${W}" height="${H}" fill="url(#${GRADIENT_ID})"/>
<g transform="translate(${left},${markTop}) scale(${MARK_PX / CANVAS})">
  <g transform="translate(${CENTRE},${CENTRE}) scale(${MARK_SCALE}) translate(-${CENTRE},-${CENTRE})">
    <path fill="#FFFFFF" fill-rule="evenodd" d="${MARK_PATH}"/>
  </g>
</g>
<g transform="translate(${left + MARK_PX + GAP},${baseY})">
  <path fill="#FFFFFF" d="${a.d}"/>
  <g transform="translate(${a.width},0)"><path fill="#E9E4FB" d="${b.d}"/></g>
</g>
</svg>`;

if (svg.includes('NaN')) throw new Error('feature graphic contains NaN — refusing to write');

await sharp(Buffer.from(svg), { density: 144 })
  .resize(W, H)
  .flatten({ background: '#6366F1' })
  .png()
  .toFile(OUT);

console.log(`feature graphic → ${OUT}`);
```

- [ ] **Step 2: Add the npm script**

In `scripts/brand/package.json`, add to `scripts`:
```json
    "feature-graphic": "node feature-graphic.mjs"
```

- [ ] **Step 3: Generate it**

```bash
cd scripts/brand && npm run feature-graphic
```
Expected: `feature graphic → .../featureGraphic.png`

- [ ] **Step 4: Verify dimensions and opacity**

```bash
cd scripts/brand && node -e "
const sharp=require('sharp');
(async()=>{
 const f='../../app/android/fastlane/metadata/android/ru-RU/images/featureGraphic.png';
 const m=await sharp(f).metadata();
 console.log(m.width+'x'+m.height, m.hasAlpha?'HAS ALPHA (wrong)':'opaque (correct)');
})();"
```
Expected: `1024x500 opaque (correct)`. Play rejects any other size.

- [ ] **Step 5: Look at it**

Open the file. The wordmark must be fully legible and nothing may touch the edges — Play crops the graphic differently across surfaces.

- [ ] **Step 6: Add it to the verifier**

In `scripts/brand/verify.mjs`, next to the existing fastlane checks:

```js
await expectSize('app/android/fastlane/metadata/android/ru-RU/images/featureGraphic.png', 1024, 500);
await expectAlpha('app/android/fastlane/metadata/android/ru-RU/images/featureGraphic.png', false);
await expectBrandColoured('app/android/fastlane/metadata/android/ru-RU/images/featureGraphic.png');
```

- [ ] **Step 7: Run the verifier**

```bash
cd scripts/brand && npm run verify
```
Expected: `✓ every brand asset check passed`

- [ ] **Step 8: Commit**

```bash
git add scripts/brand/feature-graphic.mjs scripts/brand/package.json scripts/brand/verify.mjs \
        app/android/fastlane/metadata/android/ru-RU/images/featureGraphic.png
git commit -m "feat(brand): generate the Play feature graphic

Google Play requires a 1024x500 feature graphic and the listing had none.
Derived from geometry.mjs like every other asset, and guarded by verify.mjs."
```

---

## Workstream F — Listing locales (optional, not a blocker)

The app ships Russian, Tajik and Uzbek (`app_localizations_ru/tg/uz.dart`), but the Play listing exists only in `ru-RU`.

**This does not block review.** Google Play accepts a single-locale listing. It is here because a Tajik user searching in Tajik will not find a Russian-only listing, which matters for a product sold in Tajikistan — but it can ship after launch. Skip it if you are optimising for time to first release.

**The translations must be written by someone fluent.** Store copy is marketing text; a machine translation of 2000 characters into Tajik will read as foreign to the market this product is sold in, which is worse than a Russian-only listing. The steps below define the constraints and the verification, not the words.

### Task F1: Add Tajik and Uzbek listings

**Files:**
- Create: `app/android/fastlane/metadata/android/tg/{title,short_description,full_description}.txt`
- Create: `app/android/fastlane/metadata/android/uz/{title,short_description,full_description}.txt`

- [ ] **Step 1: Check which locale codes Play accepts**

Google Play uses `tg` for Tajik and `uz` for Uzbek. Confirm in the Play Console's language list before creating the directories — an unrecognised directory makes `fastlane supply` fail.

- [ ] **Step 2: Create the Tajik listing**

```bash
mkdir -p app/android/fastlane/metadata/android/tg
cp app/android/fastlane/metadata/android/ru-RU/title.txt app/android/fastlane/metadata/android/tg/title.txt
```
Then write translated `short_description.txt` (≤80 characters) and `full_description.txt` (≤4000). The title stays `DukonPro` — it is a brand name, not translated.

- [ ] **Step 3: Create the Uzbek listing**

Same as step 2, under `.../android/uz/`.

- [ ] **Step 4: Verify the character limits**

```bash
cd /Users/latifrjdev/Downloads/01_Проекты/Dukon
python3 -c "
from pathlib import Path
for loc in ('ru-RU','tg','uz'):
    base = Path('app/android/fastlane/metadata/android')/loc
    if not base.exists(): print(loc,'missing'); continue
    for n,lim in (('title.txt',30),('short_description.txt',80),('full_description.txt',4000)):
        p = base/n
        if not p.exists(): print(' ',loc,n,'MISSING'); continue
        t = p.read_text(encoding='utf-8').strip()
        print(' %-6s %-24s %4d/%d %s' % (loc,n,len(t),lim,'OK' if len(t)<=lim else 'OVER'))
"
```
Expected: nine lines, all `OK`.

- [ ] **Step 5: Commit**

```bash
git add app/android/fastlane/metadata/android/tg app/android/fastlane/metadata/android/uz
git commit -m "feat(store): Tajik and Uzbek Play listings

The app is localised to ru/tg/uz but the listing existed only in Russian."
```

---

## Workstream G — CI secrets

`deploy.yml` reads six secrets. `gh secret list` is empty, so the workflow cannot run.

### Task G1: Configure the release secrets

- [ ] **Step 1: Generate the upload keystore, if one does not exist**

```bash
keytool -genkey -v -keystore ~/dukonpro-upload.jks -keyalg RSA -keysize 2048 \
  -validity 10000 -alias dukonpro
```

**Back this file up somewhere you will still have in five years.** Losing it means you can never update the app under the same listing; Google's key reset process is slow and not guaranteed.

- [ ] **Step 2: Set the four signing secrets**

```bash
base64 -i ~/dukonpro-upload.jks | gh secret set ANDROID_KEYSTORE_BASE64
gh secret set ANDROID_STORE_PASSWORD
gh secret set ANDROID_KEY_PASSWORD
gh secret set ANDROID_KEY_ALIAS --body "dukonpro"
```

- [ ] **Step 3: Set the API base URL from Workstream H**

```bash
gh secret set API_BASE_URL --body "https://<your-domain>/api"
```
The `/api` suffix is required — `app/fastlane/Fastfile:32-33` says so explicitly and the app's endpoint constants assume it.

- [ ] **Step 4: Create the Play service account and set its JSON**

In Google Cloud Console, create a service account, grant it access in the Play Console under Users and permissions, download the JSON key, then:

```bash
gh secret set PLAY_SERVICE_ACCOUNT_JSON < ~/play-service-account.json
```

- [ ] **Step 5: Verify all six are present**

```bash
gh secret list
```
Expected: `ANDROID_KEYSTORE_BASE64`, `ANDROID_STORE_PASSWORD`, `ANDROID_KEY_PASSWORD`, `ANDROID_KEY_ALIAS`, `API_BASE_URL`, `PLAY_SERVICE_ACCOUNT_JSON`.

---

## Workstream I — Release rehearsal

Everything above is useless if the bundle does not build and install. This workstream proves it before touching the Play Console.

### Task I1: Build a signed bundle locally

- [ ] **Step 1: Create `key.properties`**

`app/android/key.properties` (already covered by `.gitignore:39-41`, so it will not be committed):

```properties
storePassword=<your store password>
keyPassword=<your key password>
keyAlias=dukonpro
storeFile=/Users/latifrjdev/dukonpro-upload.jks
```

- [ ] **Step 2: Build the bundle with the real API URL**

```bash
cd app && flutter build appbundle --release \
  --dart-define=API_BASE_URL=https://<your-domain>/api
```
Expected: `✓ Built build/app/outputs/bundle/release/app-release.aab`

- [ ] **Step 3: Prove it is NOT debug-signed**

This is the step that catches the silent fallback in `build.gradle.kts`.

```bash
cd app
unzip -p build/app/outputs/bundle/release/app-release.aab META-INF/*.RSA 2>/dev/null \
  | keytool -printcert 2>/dev/null | grep -E "Owner|Valid" | head -4
```
Expected: your own certificate details. **If it shows `CN=Android Debug`, `key.properties` was not picked up — stop and fix it before going further.**

- [ ] **Step 4: Confirm the API URL is baked in**

```bash
cd app
unzip -p build/app/outputs/bundle/release/app-release.aab base/dex/classes.dex 2>/dev/null \
  | strings | grep -c "<your-domain>"
```
Expected: at least `1`. A `0` means the `--dart-define` did not reach the build and the app would throw `StateError` on launch.

- [ ] **Step 5: Install and smoke-test on a real device**

```bash
cd app && flutter build apk --release \
  --dart-define=API_BASE_URL=https://<your-domain>/api
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

Then on the device, check all of these:
- the launcher icon is the arch with bars, not Flutter's logo, and is the same visual size as neighbouring apps
- the splash shows the white mark on indigo, not Flutter's logo on blue
- registration and login succeed against the real server
- Настройки → Удалить аккаунт opens, refuses an empty password, and refuses a wrong one
- switching the language to тоҷикӣ and o'zbekcha does not show raw key names

- [ ] **Step 6: Test deletion end to end on a throwaway account**

Register a fresh account, create a store, add a product, then delete the account through the app. Confirm you are returned to the login screen and that logging back in with the same phone fails.

Then confirm the data is gone server-side:
```bash
cd api && npx prisma studio
```
Check that the user and their store are absent.

### Task I2: Play Console submission

- [ ] **Step 1: Complete the Data safety form**

Declare, matching `docs/privacy-policy-ru.md` as updated in Workstream D:
- collected: phone number, name, email (optional), store and business data
- shared with: Firebase (push tokens), Telegram (receipts), **Sentry (diagnostics)**
- deletion: account deletion available in-app, with the URL from Task C4

A Data safety form that disagrees with the published policy is a common rejection reason.

- [ ] **Step 2: Declare the sensitive permissions**

The manifest requests `ACCESS_FINE_LOCATION`, `BLUETOOTH_SCAN`, `BLUETOOTH_CONNECT` and `SCHEDULE_EXACT_ALARM`. Play asks why. The honest answers:
- location — required by Android for Bluetooth scanning, not used for tracking
- Bluetooth — connecting to the thermal receipt printer
- exact alarm — scheduled notifications

- [ ] **Step 3: Upload to the internal testing track first**

Never go straight to production. Internal testing surfaces signing and reachability problems with a handful of testers instead of real customers.

- [ ] **Step 4: Install from the Play internal track on a device that has never had the app**

This is the only test that exercises the real signing chain and the real listing. A sideloaded APK does not.

- [ ] **Step 5: Promote to production only after a tester completes a full flow**

Register, create a store, add a product, make a sale, print or share a receipt.

---

## Dependency order

```
H (deploy API) ─────────────────────────────┐
                                            ├──> G (secrets) ──> I (rehearsal) ──> submit
A (PRs) ──> B(in A2) ──> E (feature graphic)┤
        └──> C (deletion) ──> D (policy) ───┤
                          └──> F (locales) ─┘
```

Start **H** and **A** on the same day. H is waiting on DNS, TLS and a host; A takes minutes. C is the only workstream with real engineering depth.

---

## Out of scope

Deliberately excluded, with reasons:

- **The stale `.claude/rules/` files.** Five of nine (`kmp-architecture.md`, `android-compose.md`, `ios-swiftui.md`, `database.md`, `sync-engine.md`) describe a Kotlin Multiplatform architecture this project does not have — there is no `shared/` directory, zero `.sq` files, and only one `.kt` file. They mislead every agent that reads them, but fixing them does not affect the Play submission.
- **The DioClient layering violation.** 27 presentation-layer files hold the HTTP client directly, bypassing repositories. Real technical debt, no bearing on release.
- **iOS / App Store.** This plan is Android-only. The iOS lane exists in `app/fastlane/Fastfile` but App Store review has its own requirements.
- **Translating `l10n_untranslated.json`.** Task C3 adds ten Russian keys; the tg/uz backlog is tracked in that file and is pre-existing.
