import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dukonpro/core/errors/app_message.dart';
import 'package:dukonpro/domain/entities/expense.dart';
import 'package:dukonpro/l10n/app_localizations.dart';
import 'package:dukonpro/presentation/blocs/expense/expense_bloc.dart';
import 'package:dukonpro/presentation/blocs/expense/expense_event.dart';
import 'package:dukonpro/presentation/blocs/expense/expense_state.dart';
import 'package:dukonpro/presentation/pages/finance/add_expense_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

class _MockExpenseBloc extends MockBloc<ExpenseEvent, ExpenseState>
    implements ExpenseBloc {}

void main() {
  late _MockExpenseBloc bloc;
  final now = DateTime(2026, 12, 29, 22, 15);

  setUpAll(
      () => registerFallbackValue(const ExpenseListRequested(storeId: 'x')));

  setUp(() {
    bloc = _MockExpenseBloc();
    when(() => bloc.state).thenReturn(ExpenseInitial());
  });

  Future<void> open(WidgetTester tester, {Expense? expense}) async {
    tester.view.physicalSize = const Size(412, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('ru'),
      home: BlocProvider<ExpenseBloc>.value(
        value: bloc,
        child:
            AddExpensePage(storeId: 'store-1', expense: expense, now: () => now),
      ),
    ));
    await tester.pumpAndSettle();
  }

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  T sent<T extends ExpenseEvent>() =>
      verify(() => bloc.add(captureAny(that: isA<T>()))).captured.single as T;

  for (final zero in ['0', '-5']) {
    testWidgets('should say why $zero cannot be saved', (tester) async {
      await open(tester);

      await tester.enterText(field('Сумма'), zero);
      await tester.tap(find.text('Сохранить'));
      await tester.pumpAndSettle();

      expect(find.text('Сумма должна быть больше 0'), findsOneWidget);
      verifyNever(() => bloc.add(any()));
    });
  }

  // Without the zone the server takes 22:15 for its own time, and the expense
  // moves to the next day.
  testWidgets('should send the moment, not the clock of the phone',
      (tester) async {
    await open(tester);

    await tester.enterText(field('Сумма'), '250,75');
    await tester.tap(find.text('Сохранить'));

    final data = sent<ExpenseCreateRequested>().data;
    expect(data['amount'], 250.75);
    expect(data['date'], now.toUtc().toIso8601String());
    expect(data['date'], endsWith('Z'));
  });

  testWidgets('should open an expense filled in and save what was changed',
      (tester) async {
    await open(
      tester,
      expense: Expense(
        id: 'exp-1',
        storeId: 'store-1',
        category: 'RENT',
        amount: 1500.5,
        description: 'Аренда',
        notes: 'за январь',
        date: DateTime(2026, 12, 20, 9),
        createdAt: DateTime(2026, 12, 20, 9),
      ),
    );
    expect(find.text('Изменить расход'), findsOneWidget);
    expect(find.text('Аренда'), findsNWidgets(2)); // category and description
    expect(find.text('1500.50'), findsOneWidget);
    expect(find.text('за январь'), findsOneWidget);
    expect(find.text('20.12.2026'), findsOneWidget);

    await tester.enterText(field('Сумма'), '1600');
    await tester.enterText(field('Описание'), '');
    await tester.tap(find.text('Сохранить'));

    final event = sent<ExpenseUpdateRequested>();
    expect(event.storeId, 'store-1');
    expect(event.id, 'exp-1');
    expect(event.data, {
      'category': 'RENT',
      'amount': 1600.0,
      'description': null,
      'notes': 'за январь',
      'date': DateTime(2026, 12, 20, 9).toUtc().toIso8601String(),
    });
  });

  // The list behind reloads right away. Without a connection its error took
  // the place of "saved on the phone", and people entered the expense again.
  testWidgets('should not cover the good news with the trouble of the list',
      (tester) async {
    final states = StreamController<ExpenseState>.broadcast();
    addTearDown(() => unawaited(states.close()));
    whenListen(bloc, states.stream, initialState: ExpenseInitial());
    final router = GoRouter(routes: [
      GoRoute(path: '/', builder: (_, _) => const Scaffold(), routes: [
        GoRoute(
            path: 'add',
            builder: (_, _) => const AddExpensePage(storeId: 'store-1')),
      ]),
    ], initialLocation: '/add');
    await tester.pumpWidget(BlocProvider<ExpenseBloc>.value(
      value: bloc,
      child: MaterialApp.router(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('ru'),
        routerConfig: router,
      ),
    ));
    await tester.pumpAndSettle();

    states.add(const ExpenseActionSuccess(AppMessage.expenseSavedOffline));
    await tester.pump();
    states.add(const ExpenseError(AppMessage.offline));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.textContaining('Сохранено на телефоне'), findsOneWidget);
    expect(find.text('Нет подключения к интернету'), findsNothing);
  });
}
