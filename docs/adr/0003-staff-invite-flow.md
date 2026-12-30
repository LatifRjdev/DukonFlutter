# ADR-0003 — Staff invite / onboarding flow

**Status:** Accepted — 2026-12-29 (proposed 2026-04-11 with a link instead of a code)
**Related issue:** #2 (BE-P0-001 follow-up)
**Supersedes:** the "phone-as-password" behaviour removed in PR #20

## Context

PR #20 closed the BE-P0-001 account-takeover vulnerability by:
- Replacing `bcrypt(phone)` with a random 32-byte hex secret when
  `StaffService.create` auto-provisions a User.
- Setting `isActive: false` so the new user cannot log in at all.

This was the minimum safe fix. It left a UX hole: owners could add a
staff member, but that person had no way to sign in.

## Decision

The shop gets a six-digit code and passes it on; the person signs in with
their phone number, the code and a password of their own.

1. The owner adds a staff member (`POST /stores/:storeId/staff`). If the person
   has no account yet, the answer contains `invite: { code, expiresAt }`. The
   app shows the code and offers to share it.
2. On the login screen the person taps «Войти по коду приглашения» and enters
   phone, code and a new password: `POST /auth/accept-invite`
   `{ phone, code, password }`. The answer is that of a normal login.
3. If the code got lost or expired, the staff member's page has «Новый код
   приглашения»: `POST /stores/:storeId/staff/:id/invite` (needs `staff.manage`).

The rules, all in `api/src/modules/auth/invite.service.ts`:

- The code is valid for 7 days and for one sign-in. It is stored as a bcrypt
  hash, so it can be read only in the answer that issued it.
- Five wrong attempts end it, and the endpoint takes 5 requests a minute.
- A new code replaces the old one. Removing the staff member withdraws it.
- A code opens only an account that nobody has opened yet
  (`User.invitePending`). It never resets the password of an account in use and
  never unblocks a person whom an admin blocked.
- Only a shop that alone has the person can issue a code. A second shop gets
  `invite: null` when adding them and 409 when asking for a code.
- A wrong, expired, replaced or used code gets the same 400, so the answer does
  not tell which one it was.

## The three open questions

1. **Delivery channel.** The owner passes the code on, in person or through the
   phone's share sheet. This needs no SMS provider.
2. **Token length.** Six digits instead of a 32-byte token. It can be read out,
   and the attempt limit makes up for the length.
3. **Can the owner resend?** Yes, and the old code stops working at once.

A code instead of a link also means no deep link, no page for people who open
the link without the app, and no public `GET /auth/invite/:token`.

## Known limits

- The code proves that the shop let the person in, not that the phone number is
  theirs. If a second shop adds someone whom the first shop has invited and who
  has not signed in, whoever holds the first shop's code gets into both shops.
  Proving the number needs SMS (ADR-0001).
- Accounts created between PR #20 and this change stay closed. They look the
  same as blocked ones, so the migration does not mark them as pending.
- A person without a confirmed email cannot recover a forgotten password until
  SMS works.

## Out of scope

- Password reset for the owner themselves.

## Tests

`api/test/staff-invite.e2e-spec.ts` covers the rules above against a real
database, `app/test/presentation/pages/staff/staff_invite_flow_test.dart` the
screens.
