import 'package:dukonpro/core/errors/exceptions.dart';
import 'package:dukonpro/l10n/app_localizations.dart';
import 'package:dukonpro/presentation/widgets/common/add_contact_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late List<Map<String, dynamic>> saved;
  Object? failure;

  setUp(() {
    saved = [];
    failure = null;
  });

  Future<void> open(WidgetTester tester, {bool anyPhone = false}) async {
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('ru'),
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => showDialog<void>(
            context: context,
            builder: (_) => AddContactDialog(
              title: 'Новый клиент',
              nameLabel: 'Имя',
              confirmLabel: 'Добавить',
              anyPhone: anyPhone,
              onSave: (data) async {
                saved.add(data);
                if (failure != null) throw failure!;
              },
            ),
          ),
          child: const Text('open'),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  Future<void> save(WidgetTester tester, String name, String phone) async {
    await tester.enterText(find.byType(TextField).at(0), name);
    await tester.enterText(find.byType(TextField).at(1), phone);
    await tester.tap(find.text('Добавить'));
    await tester.pumpAndSettle();
  }

  testWidgets('should add the country code and close', (tester) async {
    await open(tester);
    await save(tester, ' Али ', '92 700 11 22');

    expect(saved, [
      {'name': 'Али', 'phone': '+992927001122'},
    ]);
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('should do without a phone, but not without a name',
      (tester) async {
    await open(tester);
    await save(tester, '', '');
    expect(find.text('Введите имя'), findsOneWidget);
    expect(saved, isEmpty);

    await save(tester, 'Али', '');
    expect(saved, [
      {'name': 'Али'},
    ]);
  });

  testWidgets('should say what is wrong with the phone', (tester) async {
    await open(tester);
    await save(tester, 'Али', '12345');

    expect(find.textContaining('9 цифр'), findsOneWidget);
    expect(saved, isEmpty);
  });

  testWidgets('should keep what was typed when it is not saved',
      (tester) async {
    failure = const NetworkException();
    await open(tester);
    await save(tester, 'Али', '927001122');

    expect(find.text('Нет подключения к интернету'), findsOneWidget);
    expect(find.text('Али'), findsOneWidget);
  });

  testWidgets('should take a foreign number where one is allowed',
      (tester) async {
    await open(tester, anyPhone: true);
    await save(tester, 'Завод', '+86 139 1234 5678');

    expect(saved.single['phone'], '+86 139 1234 5678');
  });
}
