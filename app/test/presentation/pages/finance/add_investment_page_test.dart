import 'package:bloc_test/bloc_test.dart';
import 'package:dukonpro/domain/entities/investment.dart';
import 'package:dukonpro/injection.dart';
import 'package:dukonpro/presentation/blocs/investment/investment_bloc.dart';
import 'package:dukonpro/presentation/blocs/investment/investment_event.dart';
import 'package:dukonpro/presentation/blocs/investment/investment_state.dart';
import 'package:dukonpro/presentation/pages/finance/add_investment_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/golden_pump_helper.dart';

class MockInvestmentBloc extends MockBloc<InvestmentEvent, InvestmentState>
    implements InvestmentBloc {}

class _FakeInvestmentEvent extends Fake implements InvestmentEvent {}

void main() {
  late MockInvestmentBloc investmentBloc;

  setUpAll(() {
    registerFallbackValue(_FakeInvestmentEvent());
  });

  setUp(() {
    investmentBloc = MockInvestmentBloc();
    when(() => investmentBloc.state).thenReturn(InvestmentInitial());
    if (sl.isRegistered<InvestmentBloc>()) sl.unregister<InvestmentBloc>();
    sl.registerFactory<InvestmentBloc>(() => investmentBloc);
  });

  tearDown(() {
    if (sl.isRegistered<InvestmentBloc>()) sl.unregister<InvestmentBloc>();
  });

  final fixedNow = DateTime(2024, 3, 15, 10, 30);
  Widget page() =>
      AddInvestmentPage(storeId: 'test-store-id', now: () => fixedNow);

  // Regression test for a bug found during the 2026-09-21 manual QA pass:
  // tapping "Сохранить" with valid data silently did nothing on-device — no
  // network call, no snackbar, no navigation. Root cause (found via `flutter
  // run` + live exception log): _submit() read InvestmentBloc from the
  // State's own `context`, which sits *above* the BlocProvider the widget
  // declares in its own build() — Provider lookups only search ancestors, so
  // this threw ProviderNotFoundException synchronously inside the InkWell's
  // onTap handler. Flutter's gesture binding catches and logs exceptions
  // thrown from gesture callbacks rather than crashing, so nothing visible
  // happened at all. This test fills the form and taps Save, then asserts
  // the bloc actually received the event — the old code fails not by
  // assertion but by throwing ProviderNotFoundException during tap.
  testWidgets(
      'tapping Сохранить with valid data dispatches InvestmentCreateRequested '
      'without throwing (regression: used to throw ProviderNotFoundException, '
      'silently swallowed by the gesture binding)', (tester) async {
    await pumpPageWithTheme(tester, page(), brightness: Brightness.light);

    await tester.enterText(find.byType(TextField).at(0), 'Test Investment');
    await tester.enterText(find.byType(TextField).at(2), '1000');
    await tester.enterText(find.byType(TextField).at(4), 'Test Investor');
    await tester.pumpAndSettle();

    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    final captured = verify(() => investmentBloc.add(captureAny())).captured;
    expect(captured, hasLength(1));
    final event = captured.single as InvestmentCreateRequested;
    expect(event.storeId, 'test-store-id');
    expect(event.data['name'], 'Test Investment');
    expect(event.data['amount'], 1000.0);
    expect(event.data['investorName'], 'Test Investor');
  });

  final investment = Investment(
    id: 'inv-1',
    storeId: 'test-store-id',
    name: 'Холодильник',
    amount: 5000.5,
    returnAmount: 6000,
    investorName: 'Фаррух',
    investorPhone: '+992900000001',
    status: 'ACTIVE',
    startDate: DateTime(2024, 3, 1),
    createdAt: DateTime(2024, 3, 1),
  );

  Future<void> open(WidgetTester tester, {Investment? investment}) =>
      pumpPageWithTheme(
        tester,
        AddInvestmentPage(
          storeId: 'test-store-id',
          investment: investment,
          now: () => fixedNow,
        ),
        brightness: Brightness.light,
        size: const Size(412, 1400),
      );

  T sent<T extends InvestmentEvent>() =>
      verify(() => investmentBloc.add(captureAny(that: isA<T>())))
          .captured
          .single as T;

  testWidgets('should open an investment filled in and save it as finished',
      (tester) async {
    await open(tester, investment: investment);
    expect(find.text('Изменить вложение'), findsOneWidget);
    expect(find.text('Холодильник'), findsOneWidget);
    expect(find.text('5000.50'), findsOneWidget);
    expect(find.text('6000'), findsOneWidget);
    expect(find.text('Фаррух'), findsOneWidget);
    expect(find.text('01.03.2024'), findsOneWidget);

    await tester.tap(find.text('Завершено'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Сохранить'));

    final event = sent<InvestmentUpdateRequested>();
    expect(event.id, 'inv-1');
    expect(event.data, {
      'name': 'Холодильник',
      'description': null,
      'amount': 5000.5,
      'returnAmount': 6000.0,
      'investorName': 'Фаррух',
      'investorPhone': '+992900000001',
      'startDate': DateTime(2024, 3, 1).toUtc().toIso8601String(),
      'status': 'COMPLETED',
    });
  });

  testWidgets('should delete an investment only once that is confirmed',
      (tester) async {
    await open(tester, investment: investment);

    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    expect(find.text('Удалить вложение?'), findsOneWidget);
    verifyNever(() => investmentBloc.add(any()));

    await tester.tap(find.text('Удалить'));
    await tester.pumpAndSettle();

    expect(sent<InvestmentDeleteRequested>().id, 'inv-1');
  });

  testWidgets('should have no state and nothing to delete for a new one',
      (tester) async {
    await open(tester);

    expect(find.byIcon(Icons.delete_outline), findsNothing);
    expect(find.text('Завершено'), findsNothing);
  });

  testWidgets('should say what is wrong with the amounts and the phone',
      (tester) async {
    await open(tester);
    Future<void> type(String label, String text) =>
        tester.enterText(find.widgetWithText(TextFormField, label), text);
    await type('Название *', 'Холодильник');
    await type('Сумма *', '0');
    await type('Сумма возврата', 'abc');
    await type('Имя инвестора *', 'Фаррух');
    await type('Телефон инвестора', '12');

    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();

    expect(find.text('Сумма должна быть больше 0'), findsOneWidget);
    expect(find.text('Некорректная сумма'), findsOneWidget);
    expect(find.text('Введите 9 цифр номера, например 92 700 11 22'), findsOneWidget);
    verifyNever(() => investmentBloc.add(any()));
  });

  testWidgets('should send the phone the way the server takes it',
      (tester) async {
    await open(tester);
    Future<void> type(String label, String text) =>
        tester.enterText(find.widgetWithText(TextFormField, label), text);
    await type('Название *', 'Холодильник');
    await type('Сумма *', '10');
    await type('Имя инвестора *', 'Фаррух');
    await type('Телефон инвестора', '900 00 00 01');

    await tester.tap(find.text('Сохранить'));

    final data = sent<InvestmentCreateRequested>().data;
    expect(data['investorPhone'], '+992900000001');
    expect(data['startDate'], fixedNow.toUtc().toIso8601String());
    expect(data.containsKey('status'), isFalse);
  });
}
