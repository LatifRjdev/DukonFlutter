import 'package:flutter/services.dart';

import 'money.dart';

/// For a quantity field: stock is kept in whole units. Separators are let
/// through on purpose. Dropping them turned a typed "10,5" into 105.
final TextInputFormatter quantityInputFormatter =
    FilteringTextInputFormatter.allow(RegExp(r'[\d.,]'));

/// Reads a quantity typed by hand, or null when it is not a whole number.
int? tryParseWholeNumber(String text) {
  final value = tryParseAmount(text);
  return value != null && value.isFinite && value == value.truncateToDouble()
      ? value.toInt()
      : null;
}
