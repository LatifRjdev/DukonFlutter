import 'package:dukonpro/l10n/app_localizations.dart';

import '../../core/utils/password.dart';

/// Why the server would refuse [password] at registration or as a replacement
/// for the current one; null when it would not.
String? newPasswordError(String? password, AppLocalizations l10n) {
  if (password == null || password.length < newPasswordMinLength) {
    return l10n.newPasswordMinLength;
  }
  return isCommonPassword(password) ? l10n.newPasswordTooCommon : null;
}
