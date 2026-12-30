import 'package:dukonpro/l10n/app_localizations.dart';
import 'package:dukonpro/presentation/utils/launch_contact.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<List<Uri>> tap(
    WidgetTester tester, {
    required Future<bool> Function() result,
  }) async {
    final launched = <Uri>[];
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('ru'),
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => launchSms(context, '+992 92 700 11 22',
                launch: (uri) {
              launched.add(uri);
              return result();
            }),
            child: const Text('СМС'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('СМС'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    return launched;
  }

  testWidgets('should open the messages app', (tester) async {
    final launched = await tap(tester, result: () async => true);

    expect(launched.single.toString(), 'sms:+992927001122');
    expect(find.byType(SnackBar), findsNothing);
    await tester.pumpAndSettle();
  });

  testWidgets('should show the number when there is no such app',
      (tester) async {
    await tap(tester, result: () async => false);
    expect(find.textContaining('+992 92 700 11 22'), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('should show the number when opening fails', (tester) async {
    await tap(tester, result: () async => throw Exception('none'));
    expect(find.textContaining('+992 92 700 11 22'), findsOneWidget);
    await tester.pumpAndSettle();
  });
}
