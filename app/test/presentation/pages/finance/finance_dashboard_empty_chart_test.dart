import 'package:bloc_test/bloc_test.dart';
import 'package:dukonpro/domain/entities/finance_summary.dart';
import 'package:dukonpro/presentation/blocs/finance/finance_bloc.dart';
import 'package:dukonpro/presentation/blocs/finance/finance_event.dart';
import 'package:dukonpro/presentation/blocs/finance/finance_state.dart';
import 'package:dukonpro/presentation/blocs/store/store_bloc.dart';
import 'package:dukonpro/presentation/pages/finance/finance_dashboard_page.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../fixtures/mock_blocs.dart';
import '../../../helpers/golden_pump_helper.dart';

class MockFinanceBloc extends MockBloc<FinanceEvent, FinanceState>
    implements FinanceBloc {}

/// The "Динамика" card used to paint an empty white box before the first
/// sale: its `maxY` is computed from the larger of income and expenses, so
/// with both at zero the axis had no height and the bars had nowhere to go.
/// Three axis labels under a blank rectangle reads as a broken widget rather
/// than as "nothing sold yet" — and a new store sees exactly that on the
/// screen it opens to check its money.
void main() {
  late MockStoreBloc storeBloc;
  late MockFinanceBloc financeBloc;

  setUp(() {
    storeBloc = MockStoreBloc();
    financeBloc = MockFinanceBloc();
    when(() => storeBloc.state).thenReturn(fakeStoreLoaded());
  });

  Widget page() => const FinanceDashboardPage(storeId: 'test-store-id');

  Widget wrap(Widget child) => MultiBlocProvider(
        providers: [
          BlocProvider<StoreBloc>.value(value: storeBloc),
          BlocProvider<FinanceBloc>.value(value: financeBloc),
        ],
        child: child,
      );

  void loadWith({required double income, required double expenses}) {
    when(() => financeBloc.state).thenReturn(
      FinanceLoaded(
        summary: FinanceSummary(
          totalIncome: income,
          totalExpenses: expenses,
          salesCount: 0,
          avgCheck: 0,
        ),
      ),
    );
  }

  testWidgets('should show a no-data message instead of an empty chart when '
      'there is no income and no expense', (tester) async {
    loadWith(income: 0, expenses: 0);

    await pumpPageWithTheme(tester, page(),
        brightness: Brightness.light, wrap: wrap);

    expect(find.text('Нет данных'), findsOneWidget);
    expect(find.byType(BarChart), findsNothing);
  });

  testWidgets('should draw the chart as soon as there is any income',
      (tester) async {
    loadWith(income: 1, expenses: 0);

    await pumpPageWithTheme(tester, page(),
        brightness: Brightness.light, wrap: wrap);

    expect(find.byType(BarChart), findsOneWidget);
  });

  testWidgets('should draw the chart when there is only an expense',
      (tester) async {
    // A store that has spent but not yet sold still has something to plot,
    // and maxY is non-zero, so the chart must not be swapped out.
    loadWith(income: 0, expenses: 250);

    await pumpPageWithTheme(tester, page(),
        brightness: Brightness.light, wrap: wrap);

    expect(find.byType(BarChart), findsOneWidget);
    expect(find.text('Нет данных'), findsNothing);
  });

  testWidgets('should have a way back only when opened from another screen',
      (tester) async {
    loadWith(income: 0, expenses: 0);
    await pumpPageWithTheme(tester, page(),
        brightness: Brightness.light, wrap: wrap);
    expect(find.byTooltip('Назад'), findsNothing);

    tester.state<NavigatorState>(find.byType(Navigator)).push(
          MaterialPageRoute<void>(
            builder: (_) => wrap(const FinanceDashboardPage(storeId: 'x')),
          ),
        );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Назад'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Назад'), findsNothing);
    expect(find.byType(FinanceDashboardPage), findsOneWidget);
  });
}
