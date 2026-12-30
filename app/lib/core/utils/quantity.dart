import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import 'money.dart';

const _fractionalUnits = {'KG', 'L', 'M'};

/// Whether half of it can be sold. The server has the same list.
bool allowsFraction(String unit) => _fractionalUnits.contains(unit);

/// To the gram. Quantities are doubles, so 0.3 − 0.1 is 0.19999999999999998,
/// and the server refuses more than three decimals.
double roundQuantity(double value) => (value * 1000).round() / 1000;

/// `1,5`, `10`: no zeros at the end. An input field shows it this way too.
String formatQuantity(num value) =>
    NumberFormat('0.###', 'ru').format(roundQuantity(value.toDouble()));

/// For a quantity field. Separators are let through for every unit on purpose:
/// dropping them turned a typed "10,5" into 105.
final TextInputFormatter quantityInputFormatter =
    FilteringTextInputFormatter.allow(RegExp(r'[\d.,]'));

/// Reads a quantity typed by hand, or null when [unit] cannot be sold so: a
/// fraction of a piece, or less than a gram.
double? tryParseQuantity(String text, String unit) {
  final typed = text.trim();
  if (!RegExp(r'^\d*[.,]?\d*$').hasMatch(typed)) return null;
  final value = tryParseAmount(typed);
  if (value == null || !value.isFinite) return null;
  final fits = allowsFraction(unit)
      ? !RegExp(r'[.,]\d{4}').hasMatch(typed)
      : value == value.truncateToDouble();
  return fits ? value : null;
}

/// What a line costs. Counted in whole dirams and grams, and rounded line by
/// line, exactly as the server does: a sale paid by any other total is refused.
double lineTotal(double price, double quantity) {
  final dirams = (price * 100).round() * (quantity * 1000).round();
  return ((dirams + 500) ~/ 1000) / 100;
}
