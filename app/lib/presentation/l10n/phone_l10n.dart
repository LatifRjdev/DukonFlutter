import 'package:dukonpro/l10n/app_localizations.dart';

import '../../core/utils/phone_number.dart';

/// What is wrong with a phone field that may also be left empty.
String? phoneFieldError(AppLocalizations l10n, String? typed) =>
    (typed ?? '').trim().isEmpty || normalizePhone(typed!) != null
        ? null
        : l10n.customerFormPhoneCodeError;
