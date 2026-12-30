import 'package:dukonpro/core/utils/cp1251_codec.dart';
import 'package:flutter_test/flutter_test.dart';

/// Receipt printers know Russian letters only.
void main() {
  String printed(String text) => cp1251.decode(cp1251.encode(text));

  test('should print Russian letters as they are', () {
    expect(printed('Итого: Ёлка №5'), 'Итого: Ёлка №5');
  });

  test('should print the closest letter when the printer has no Tajik one', () {
    expect(printed('ҲАМАГӢ, ҷаъ, қарз, ғалла, рӯз'),
        'ХАМАГИ, чаъ, карз, галла, руз');
    expect(printed('ҒҚҶӮ ғқҳҷӣӯ'), 'ГКЧУ гкхчиу');
  });

  test('should print a plain apostrophe in Uzbek words', () {
    expect(printed('oʻchirish, toʼlov'), "o'chirish, to'lov");
  });

  test('should still mark what cannot be printed', () {
    expect(printed('👋'), '?');
  });
}
