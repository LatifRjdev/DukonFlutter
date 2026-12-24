import 'package:intl/intl.dart';

/// Rounds a non-negative amount to whole cents.
///
/// Prices are doubles, so 3 × 1.10 is 3.3000000000000003. The API refuses an
/// amount with more than two decimals, and a customer handing over exactly
/// 3.30 would be told it is not enough.
///
/// The nudge makes halves round up as they do on the server: 1.005 is stored
/// as slightly less than it says.
double roundMoney(double value) => (value * 100 + 1e-6).round() / 100;

/// `1 500`, or `3,30` when there are cents to show. Dropping them would
/// quote the customer a price the till then refuses.
String formatMoney(double value) {
  final amount = roundMoney(value);
  final pattern = amount == amount.truncateToDouble() ? '#,##0' : '#,##0.00';
  return NumberFormat(pattern, 'ru').format(amount);
}

/// [value] as text for an amount field: `3`, `3.30`.
String moneyInputText(double value) {
  final amount = roundMoney(value);
  return amount.toStringAsFixed(amount == amount.truncateToDouble() ? 0 : 2);
}

/// Reads a number typed by hand, or null when it is not one. The decimal key
/// on a Russian keyboard is a comma, which `double.tryParse` refuses.
double? tryParseAmount(String text) =>
    double.tryParse(text.trim().replaceAll(',', '.'));

/// Reads an amount field, taking anything unusable as nothing entered.
double parseMoneyInput(String text) {
  final value = tryParseAmount(text) ?? 0;
  return value > 0 ? roundMoney(value) : 0;
}
