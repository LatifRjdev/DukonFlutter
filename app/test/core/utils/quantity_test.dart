import 'package:dukonpro/core/utils/quantity.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('should show a quantity without zeros at the end', () {
    expect(formatQuantity(1.5), '1,5');
    expect(formatQuantity(0.035), '0,035');
    expect(formatQuantity(10), '10');
    expect(formatQuantity(10.0), '10');
    expect(formatQuantity(1200), '1200');
    expect(formatQuantity(-2.25), '-2,25');
    // What is left of 0.3 after 0.1 is gone.
    expect(formatQuantity(0.3 - 0.1), '0,2');
  });

  test('should read grams typed with a comma or a dot', () {
    expect(tryParseQuantity('10,5', 'KG'), 10.5);
    expect(tryParseQuantity(' 1.533 ', 'L'), 1.533);
    expect(tryParseQuantity(',5', 'M'), 0.5);
    expect(tryParseQuantity('5,', 'KG'), 5);
    expect(tryParseQuantity('7', 'KG'), 7);
  });

  test('should not read more than three decimals, or what is no number', () {
    for (final text in ['1,2345', '1,2,3', '', ',', 'x', '-1', '1e3']) {
      expect(tryParseQuantity(text, 'KG'), isNull, reason: text);
    }
  });

  test('should read only whole numbers for goods sold by the piece', () {
    for (final unit in ['PCS', 'PACK', 'BOX', 'whatever comes later']) {
      expect(tryParseQuantity('12', unit), 12);
      expect(tryParseQuantity('12,0', unit), 12);
      expect(tryParseQuantity('1,5', unit), isNull, reason: unit);
    }
  });

  // The same numbers as in api/src/common/quantity/quantity.spec.ts: a till
  // that rounds differently from the server gets its sale refused.
  test('should round a line as the server does', () {
    expect(lineTotal(12.5, 1.5), 18.75);
    expect(lineTotal(9.99, 1.333), 13.32);
    expect(lineTotal(1.1, 3), 3.3);
    expect(lineTotal(1, 0.005), 0.01);
    expect(lineTotal(0.05, 0.1), 0.01);
    expect(lineTotal(3, 0.335), 1.01);
    expect(lineTotal(1, 0.004), 0);
    expect(lineTotal(100, 2), 200);
  });
}
