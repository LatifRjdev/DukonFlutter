import 'package:dukonpro/l10n/app_localizations.dart';

import '../constants/enums.dart';
import 'quantity.dart';

/// `кг` for the server's `KG`.
String unitName(String unit, AppLocalizations l10n) => ProductUnit.values
    .firstWhere((u) => u.name.toUpperCase() == unit.toUpperCase(),
        orElse: () => ProductUnit.pcs)
    .displayName(l10n);

/// `1,5 кг`, `3 шт`.
String quantityWithUnit(num quantity, String unit, AppLocalizations l10n) =>
    '${formatQuantity(quantity)} ${unitName(unit, l10n)}';

/// What to say under a quantity field, or null when [text] will do.
String? quantityError(
  String text,
  String unit,
  AppLocalizations l10n, {
  double? max,
}) {
  final value = tryParseQuantity(text, unit);
  if (value == null) {
    return allowsFraction(unit)
        ? l10n.quantityDecimalsError
        : l10n.wholeNumberOnlyError;
  }
  return max != null && value > max
      ? l10n.quantityMaxError(quantityWithUnit(max, unit, l10n))
      : null;
}
