import '../../core/errors/app_message.dart';
import '../../l10n/app_localizations.dart';

/// Turns an [AppMessage] into text, where a `BuildContext` exists.
///
/// This lives under `presentation/` on purpose: it depends on
/// `AppLocalizations`, and the enum it extends must stay importable from blocs,
/// which must not reach for a context.
///
/// The switch has **no `default`**. That is the enforcement: add a member to
/// [AppMessage] without a case here and the app does not compile, so a message
/// cannot ship with no string behind it.
extension AppMessageL10n on AppMessage {
  String resolve(AppLocalizations l10n) => switch (this) {
    // Errors. `offline` reuses the banner's key rather than minting a
    // second one for an identical string.
    AppMessage.offline => l10n.offlineBannerNoConnection,
    AppMessage.sessionExpired => l10n.errorSessionExpired,
    AppMessage.badRequest => l10n.errorBadRequest,
    AppMessage.forbidden => l10n.errorForbidden,
    AppMessage.notFound => l10n.errorNotFound,
    AppMessage.conflict => l10n.errorConflict,
    AppMessage.tooManyRequests => l10n.errorTooManyRequests,
    AppMessage.serverError => l10n.errorServer,
    AppMessage.cacheError => l10n.errorCache,
    AppMessage.unknownError => l10n.errorUnknown,
    AppMessage.wrongPassword => l10n.wrongPassword,
    AppMessage.wrongCode => l10n.wrongCode,
    AppMessage.wrongCredentials => l10n.wrongCredentials,
    AppMessage.accountBlocked => l10n.accountBlocked,
    AppMessage.wrongInviteCode => l10n.acceptInviteWrongCode,
    AppMessage.phoneTaken => l10n.registerPhoneTaken,
    AppMessage.staffInviteUnavailable => l10n.staffInviteUnavailable,
    AppMessage.noRecoveryEmail => l10n.forgotPasswordNoEmail,
    AppMessage.barcodeTaken => l10n.errorBarcodeTaken,
    AppMessage.skuTaken => l10n.errorSkuTaken,
    AppMessage.quantityNotWhole => l10n.errorQuantityNotWhole,
    AppMessage.unitNeedsWholeStock => l10n.errorUnitNeedsWholeStock,
    AppMessage.fileTooLarge => l10n.errorFileTooLarge,
    AppMessage.importNotExcel => l10n.importProductsNotExcelError,
    AppMessage.importEmpty => l10n.importProductsEmptyError,
    AppMessage.importTooMuch => l10n.importProductsTooMuchError,
    AppMessage.importTooComplex => l10n.importProductsTooComplexError,
    AppMessage.accountDeletionStaffRemain => l10n.deleteAccountStaffRemain,

    // Successes.
    AppMessage.profileUpdated => l10n.profileUpdated,
    AppMessage.recoveryEmailConfirmed => l10n.recoveryEmailConfirmed,
    AppMessage.expenseAdded => l10n.expenseAdded,
    AppMessage.expenseSavedOffline => l10n.expenseSavedOffline,
    AppMessage.expenseUpdated => l10n.expenseUpdated,
    AppMessage.expenseDeleted => l10n.expenseDeleted,
    AppMessage.paymentRecorded => l10n.paymentRecorded,
    AppMessage.paymentAccepted => l10n.paymentAccepted,
    AppMessage.zakatPaymentRecorded => l10n.zakatPaymentRecorded,
    AppMessage.zakatSettingsSaved => l10n.zakatSettingsSaved,
    AppMessage.subscriptionRequestSent => l10n.subscriptionRequestSent,
    AppMessage.subscriptionRequestSentWithoutReceipt =>
      l10n.subscriptionRequestSentWithoutReceipt,
    AppMessage.investmentCreated => l10n.investmentCreated,
    AppMessage.investmentUpdated => l10n.investmentUpdated,
    AppMessage.investmentDeleted => l10n.investmentDeleted,
    AppMessage.accountDeleted => l10n.deleteAccountSuccess,
  };
}
