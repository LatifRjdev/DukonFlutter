import 'package:dukonpro/l10n/app_localizations.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

/// What [MaterialApp] is given instead of
/// [AppLocalizations.localizationsDelegates].
///
/// Flutter's own words (the "Paste" menu, the calendar) do not exist in
/// Tajik, and without them no text field can be drawn at all.
const List<LocalizationsDelegate<dynamic>> appLocalizationsDelegates = [
  // The types are spelled out: left to be guessed they become `dynamic`, and
  // the first of these would stand in for all the rest.
  _RussianForTajik<MaterialLocalizations>(GlobalMaterialLocalizations.delegate),
  _RussianForTajik<CupertinoLocalizations>(
      GlobalCupertinoLocalizations.delegate),
  _RussianForTajik<WidgetsLocalizations>(GlobalWidgetsLocalizations.delegate),
  ...AppLocalizations.localizationsDelegates,
];

class _RussianForTajik<T> extends LocalizationsDelegate<T> {
  final LocalizationsDelegate<T> _words;

  const _RussianForTajik(this._words);

  @override
  bool isSupported(Locale locale) => locale.languageCode == 'tg';

  @override
  Future<T> load(Locale locale) => _words.load(const Locale('ru'));

  @override
  bool shouldReload(_RussianForTajik<T> old) => false;
}
