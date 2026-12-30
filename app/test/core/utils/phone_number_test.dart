import 'package:dukonpro/core/utils/phone_number.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('should read a Tajik number however it was typed', () {
    for (final typed in [
      '927001122',
      '92 700 11 22',
      '+992927001122',
      '992927001122',
      '+992 (92) 700-11-22',
      '00992927001122',
    ]) {
      expect(normalizePhone(typed), '+992927001122', reason: typed);
    }
  });

  test('should not guess at anything else', () {
    for (final typed in ['', '12345', '+79161234567', '9270011223', 'abc']) {
      expect(normalizePhone(typed), isNull, reason: typed);
    }
  });
}
