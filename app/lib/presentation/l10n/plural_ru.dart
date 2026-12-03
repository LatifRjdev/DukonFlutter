/// Picks the Russian grammatical form of a counted noun.
///
/// Russian needs three forms and the rule is not "1 / 2-4 / rest" — it is
/// based on the last two digits:
///
/// * 11-14 take the *many* form regardless of the last digit (11 товаров)
/// * otherwise a last digit of 1 takes *one* (21 товар, 101 товар)
/// * otherwise a last digit of 2-4 takes *few* (22 товара)
/// * everything else takes *many* (25 товаров, 0 товаров)
///
/// This file exists because two screens had grown their own copy of this and
/// one of them was wrong: `categories_page` tested `count == 1` and
/// `count >= 2 && count <= 4`, so a store with 21 products rendered
/// "21 товаров" and one with 22 rendered "22 товаров".
///
/// Why a helper and not ICU `plural` in the .arb: the l10n convention for
/// this project is that every placeholder is a pre-formatted `String` with no
/// ICU plural or select, uniformly across the file. Changing that is a
/// deliberate whole-file sweep, not something to introduce on one key. So the
/// noun form is chosen here and interpolated as a word, which is the pattern
/// `salesHistorySkippedRowsLine` already established.
///
/// Tajik and Uzbek do not inflect a noun after a numeral, so their
/// translations of [one], [few] and [many] are expected to be identical —
/// passing the same string three times is correct there, not a mistake.
String pluralFormRu(
  int count, {
  required String one,
  required String few,
  required String many,
}) {
  final n = count.abs();
  final mod100 = n % 100;
  if (mod100 >= 11 && mod100 <= 14) return many;
  final mod10 = n % 10;
  if (mod10 == 1) return one;
  if (mod10 >= 2 && mod10 <= 4) return few;
  return many;
}
