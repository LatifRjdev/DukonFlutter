import 'package:dukonpro/core/utils/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('should round halves up when a double cannot hold them', () {
    expect(roundMoney(1.005), 1.01);
    expect(roundMoney(1.0049), 1.0);
    expect(roundMoney(1.1 * 3), 3.3);
  });

  test('should show cents only when there are some', () {
    expect(formatMoney(1500).replaceAll(RegExp(r'\s'), ' '), '1 500');
    expect(formatMoney(3.3), '3,30');
    expect(formatMoney(2.999), '3');
  });

  test('should write an amount that covers the total it came from', () {
    expect(moneyInputText(3.3), '3.30');
    expect(moneyInputText(500), '500');
  });

  test('should read a comma as the decimal separator', () {
    expect(parseMoneyInput('3,30'), 3.3);
    expect(parseMoneyInput('3.30'), 3.3);
    expect(parseMoneyInput(''), 0);
    expect(parseMoneyInput('1.2.3'), 0);
  });
}
