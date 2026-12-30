// The chips above the cards say which period the figures are for. Everything
// but a tap on a chip used to load the month, whatever the chips said.
import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dukonpro/core/errors/app_message.dart';
import 'package:dukonpro/domain/entities/finance_summary.dart';
import 'package:dukonpro/domain/entities/store.dart';
import 'package:dukonpro/l10n/app_localizations.dart';
import 'package:dukonpro/presentation/blocs/finance/finance_bloc.dart';
import 'package:dukonpro/presentation/blocs/finance/finance_event.dart';
import 'package:dukonpro/presentation/blocs/finance/finance_state.dart';
import 'package:dukonpro/presentation/blocs/store/store_bloc.dart';
import 'package:dukonpro/presentation/blocs/store/store_state.dart';
import 'package:dukonpro/presentation/pages/finance/finance_dashboard_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../fixtures/mock_blocs.dart';

class _MockFinanceBloc extends MockBloc<FinanceEvent, FinanceState>
    implements FinanceBloc {}

void main() {
  late MockStoreBloc storeBloc;
  late _MockFinanceBloc financeBloc;
  late StreamController<StoreState> stores;
  late StreamController<FinanceState> finance;

  const loaded = FinanceLoaded(
    summary: FinanceSummary(
        totalIncome: 100, totalExpenses: 40, salesCount: 5, avgCheck: 20),
  );
  const month = FinanceDashboardRequested(storeId: 'test-store-id');
  const day = FinancePeriodChanged(storeId: 'test-store-id', period: 'day');

  setUp(() {
    storeBloc = MockStoreBloc();
    financeBloc = _MockFinanceBloc();
    stores = StreamController<StoreState>.broadcast();
    finance = StreamController<FinanceState>.broadcast();
    whenListen(storeBloc, stores.stream, initialState: fakeStoreLoaded());
    whenListen(financeBloc, finance.stream, initialState: loaded);
  });

  tearDown(() async {
    await stores.close();
    await finance.close();
  });

  /// Opens the page and forgets the month it starts with.
  Future<void> open(WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('ru'),
      home: MultiBlocProvider(
        providers: [
          BlocProvider<StoreBloc>.value(value: storeBloc),
          BlocProvider<FinanceBloc>.value(value: financeBloc),
        ],
        child: const FinanceDashboardPage(),
      ),
    ));
    await tester.pumpAndSettle();
    verify(() => financeBloc.add(month)).called(1);
  }

  Future<void> choose(WidgetTester tester, String period) async {
    await tester.tap(find.text(period));
    await tester.pumpAndSettle();
  }

  testWidgets('should refresh the period chosen when pulled down',
      (tester) async {
    await open(tester);
    await choose(tester, 'День');
    verify(() => financeBloc.add(day)).called(1);

    await tester.fling(
        find.byType(SingleChildScrollView).first, const Offset(0, 400), 1000);
    await tester.pumpAndSettle();
    verify(() => financeBloc.add(day)).called(1);
    verifyNever(() => financeBloc.add(month));
  });

  testWidgets('should try the period chosen again after an error',
      (tester) async {
    await open(tester);
    await choose(tester, 'День');
    verify(() => financeBloc.add(day)).called(1);

    finance.add(const FinanceError(AppMessage.offline));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Повторить'));
    await tester.pumpAndSettle();
    verify(() => financeBloc.add(day)).called(1);
    verifyNever(() => financeBloc.add(month));
  });

  testWidgets('should keep the period chosen when the shop changes',
      (tester) async {
    await open(tester);
    await choose(tester, 'День');
    final other = Store(
      id: 'other',
      ownerId: 'o',
      name: 'Other',
      category: 'retail',
      createdAt: DateTime(2026),
    );
    final now = StoreLoaded(stores: [other], selectedStore: other);
    when(() => storeBloc.state).thenReturn(now);
    stores.add(now);
    await tester.pumpAndSettle();

    verify(() => financeBloc.add(
        const FinancePeriodChanged(storeId: 'other', period: 'day'))).called(1);
    verifyNever(() =>
        financeBloc.add(const FinanceDashboardRequested(storeId: 'other')));
  });

  // Only this request brings the best sellers. They were gone after a look at
  // another period.
  testWidgets('should load the month as on opening when it is chosen again',
      (tester) async {
    await open(tester);
    await choose(tester, 'День');
    await choose(tester, 'Месяц');
    verify(() => financeBloc.add(month)).called(1);
  });
}
