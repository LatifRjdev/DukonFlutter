/// A user-facing message, as a value rather than a string.
///
/// Blocs used to put Russian text straight into state objects — the error
/// mapper returned a hardcoded string, and success states were built from
/// inline literals like `SettingsActionSuccess('Профиль обновлён')`. Neither
/// could be translated: `app_tg.arb` and `app_uz.arb` cannot reach a string a
/// bloc baked in, so Tajik and Uzbek users saw Russian for every error and
/// every confirmation.
///
/// A bloc now emits one of these and the widget resolves it through
/// `AppLocalizations` — see `presentation/l10n/app_message_l10n.dart`. The
/// resolver's switch has no `default`, so a member added here without an ARB
/// key will not compile.
///
/// This file must stay free of Flutter imports: blocs depend on it, and
/// `AppLocalizations` is context-bound.
enum AppMessage {
  // ── Errors ───────────────────────────────────────────────────────────────
  // Produced by mapErrorToAppMessage, which dispatches only on the exception's
  // runtime type and ServerException.statusCode.
  offline,
  sessionExpired,
  badRequest,
  forbidden,
  notFound,
  conflict,
  tooManyRequests,
  serverError,
  cacheError,

  /// Two branches share this: an unrecognised exception type, and a
  /// ServerException whose status code has no specific mapping.
  unknownError,

  /// Refused because the current password typed to confirm did not match
  /// (server returns 403). Its own member rather than reusing [forbidden]:
  /// "Недостаточно прав" would be actively misleading — the user has every
  /// right to do it, they just mistyped.
  wrongPassword,

  /// The code from the SMS or the email is wrong or has expired (400).
  wrongCode,

  /// Login refused (401). Not [sessionExpired], which is what a 401 means
  /// everywhere else.
  wrongCredentials,

  /// Login refused although the password is right (403).
  accountBlocked,

  /// The code a shop gave its new staff member is wrong or no longer valid
  /// (400). Not [wrongCode]: only the shop can issue another one.
  wrongInviteCode,

  /// Registration refused because the number has an account (409). Its own
  /// member because people added as staff meet it, and need the way in.
  phoneTaken,

  /// The server gives no invite code for this person (409).
  staffInviteUnavailable,

  /// Password recovery refused: no confirmed address, and no SMS service to
  /// fall back on (422).
  noRecoveryEmail,

  /// Two products of a shop cannot share a code (409).
  barcodeTaken,
  skuTaken,

  /// Half of something that is sold by the piece.
  quantityNotWhole,

  /// A product cannot go from kilograms to pieces with 10.5 of them in stock.
  unitNeedsWholeStock,

  /// The uploaded file is over the server's limit (413).
  fileTooLarge,

  // Why a file with products was refused (400).
  importNotExcel,
  importEmpty,
  importTooMuch,
  importTooComplex,

  /// Account deletion refused because a store this user owns still has other
  /// active staff (server returns 400). Its own member rather than reusing
  /// [badRequest]: "Некорректные данные" says nothing about what to do, and
  /// this is the one error here the user can actually act on.
  accountDeletionStaffRemain,

  // ── Successes ────────────────────────────────────────────────────────────
  // One member per distinct string, not per state class: ExpenseActionSuccess
  // alone carries three.
  profileUpdated,
  recoveryEmailConfirmed,
  expenseAdded,

  /// Entered without a connection: it waits on the phone for the next sync.
  expenseSavedOffline,
  expenseUpdated,
  expenseDeleted,
  paymentRecorded,
  paymentAccepted,
  zakatPaymentRecorded,
  zakatSettingsSaved,
  subscriptionRequestSent,

  /// The plan-change request was created but its receipt did not upload. Its own
  /// member rather than an error, deliberately: the request DOES exist, and
  /// `requestChange` does not de-duplicate pending payments, so telling the
  /// merchant it failed would make them resubmit and create a second one.
  subscriptionRequestSentWithoutReceipt,

  /// Absorbed from the former `InvestmentL10nKey`, which proved this pattern
  /// first but duplicated its resolve switch across two pages.
  investmentCreated,
  investmentUpdated,
  investmentDeleted,

  /// Shown as the user is returned to the login screen after their account was
  /// deleted.
  accountDeleted,
}
