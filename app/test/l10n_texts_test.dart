import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The three languages must stay in step: a missing text shows up in Russian,
/// and a lost placeholder drops a sum or a name from the sentence.
void main() {
  Map<String, dynamic> texts(String locale) => (jsonDecode(
          File('lib/l10n/app_$locale.arb').readAsStringSync()) as Map)
      .cast<String, dynamic>()
    ..removeWhere((key, _) => key.startsWith('@'));

  List<String> placeholders(String text) =>
      RegExp(r'\{\w+\}').allMatches(text).map((m) => m[0]!).toList()..sort();

  final russian = texts('ru');

  for (final locale in ['tg', 'uz']) {
    test('should have every text in $locale', () {
      expect(russian.keys.where((k) => !texts(locale).containsKey(k)), isEmpty);
    });

    test('should keep the same placeholders in $locale', () {
      final translated = texts(locale);
      expect({
        for (final key in russian.keys)
          if (translated[key] is String &&
              placeholders(translated[key] as String).join() !=
                  placeholders(russian[key] as String).join())
            key: translated[key],
      }, isEmpty);
    });
  }
}
