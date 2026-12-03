import 'package:flutter_test/flutter_test.dart';
import 'package:dukonpro/presentation/l10n/plural_ru.dart';

String form(int n) =>
    pluralFormRu(n, one: 'товар', few: 'товара', many: 'товаров');

void main() {
  test('should use the one form for a last digit of 1 outside the teens', () {
    // 21 and 101 are the cases categories_page got wrong: it only ever
    // returned the one-form for literally 1.
    expect(form(1), 'товар');
    expect(form(21), 'товар');
    expect(form(101), 'товар');
    expect(form(1001), 'товар');
  });

  test('should use the few form for last digits 2-4 outside the teens', () {
    expect(form(2), 'товара');
    expect(form(3), 'товара');
    expect(form(4), 'товара');
    expect(form(22), 'товара');
    expect(form(104), 'товара');
  });

  test('should use the many form for the teens regardless of last digit', () {
    // The whole reason the rule cannot be written as "1 / 2-4 / rest".
    expect(form(11), 'товаров');
    expect(form(12), 'товаров');
    expect(form(13), 'товаров');
    expect(form(14), 'товаров');
    expect(form(111), 'товаров');
    expect(form(112), 'товаров');
  });

  test('should use the many form for last digits 0 and 5-9', () {
    expect(form(0), 'товаров');
    expect(form(5), 'товаров');
    expect(form(9), 'товаров');
    expect(form(25), 'товаров');
    expect(form(100), 'товаров');
  });

  test('should treat a negative count by its magnitude', () {
    // Nothing should pass a negative here, but returning the teens form for
    // -21 would be a silent oddity if one ever did.
    expect(form(-21), 'товар');
    expect(form(-13), 'товаров');
  });

  test('should return the same string for every form when they are equal', () {
    // Tajik and Uzbek do not inflect after a numeral, so their three
    // translations are the same word and any count must yield it.
    for (final n in [0, 1, 2, 5, 11, 21, 22, 115]) {
      expect(pluralFormRu(n, one: 'мол', few: 'мол', many: 'мол'), 'мол');
    }
  });
}
