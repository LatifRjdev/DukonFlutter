import 'dart:io';

import 'package:dukonpro/l10n/app_localizations.dart';
import 'package:dukonpro/presentation/l10n/app_localizations_delegates.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Flutter has no Tajik. In that language every text field was a grey box:
/// signing in, the search and the till.
void main() {
  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('should draw a field and a calendar in ${locale.languageCode}',
        (tester) async {
      late BuildContext page;
      await tester.pumpWidget(MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: locale,
        home: Scaffold(
          body: Builder(builder: (context) {
            page = context;
            return const TextField();
          }),
        ),
      ));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(EditableText), findsOneWidget);
      expect(AppLocalizations.of(page)!.localeName, locale.languageCode);
      expect(CupertinoLocalizations.of(page).copyButtonLabel, isNotEmpty);

      showDatePicker(
          context: page,
          initialDate: DateTime(2026, 12, 30),
          firstDate: DateTime(2026),
          lastDate: DateTime(2027));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(CalendarDatePicker), findsOneWidget);
    });
  }

  testWidgets('should take the words Flutter lacks in Tajik from Russian',
      (tester) async {
    late BuildContext page;
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('tg'),
      home: Builder(builder: (context) {
        page = context;
        return const SizedBox();
      }),
    ));
    await tester.pumpAndSettle();

    expect(MaterialLocalizations.of(page).pasteButtonLabel, 'Вставить');
  });

  test('should be what the app itself uses', () {
    expect(File('lib/app.dart').readAsStringSync(),
        contains('localizationsDelegates: appLocalizationsDelegates'));
  });
}
