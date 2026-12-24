import 'package:dukonpro/core/utils/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('should read a comma as the decimal sign when an amount is typed', () {
    expect(tryParseAmount('5,50'), 5.5);
    expect(tryParseAmount(' 5.50 '), 5.5);
  });

  test('should return null when the text is not a number', () {
    expect(tryParseAmount(''), isNull);
    expect(tryParseAmount('5,5,0'), isNull);
    expect(tryParseAmount('abc'), isNull);
  });

  test('should show a loss with its cents when it is under one unit', () {
    expect(formatMoney(-0.3), '-0,30');
    expect(formatMoney(-0.001), '0');
  });
}
