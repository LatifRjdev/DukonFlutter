// The card showed the full price of a sale after part of it had come back.
import 'package:bloc_test/bloc_test.dart';
import 'package:dukonpro/domain/entities/sale.dart';
import 'package:dukonpro/presentation/blocs/dashboard/dashboard_bloc.dart';
import 'package:dukonpro/presentation/blocs/dashboard/dashboard_event.dart';
import 'package:dukonpro/presentation/blocs/dashboard/dashboard_state.dart';
import 'package:dukonpro/presentation/blocs/store/store_bloc.dart';
import 'package:dukonpro/presentation/pages/dashboard/dashboard_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../fixtures/mock_blocs.dart';
import '../../../helpers/golden_pump_helper.dart';

class MockDashboardBloc extends MockBloc<DashboardEvent, DashboardState>
    implements DashboardBloc {}

void main() {
  Sale sale(String no, double total, String status, double refunded) => Sale(
        id: no,
        storeId: 's1',
        receiptNo: no,
        subtotal: total,
        total: total,
        refundedAmount: refunded,
        paymentType: 'CASH',
        paidAmount: total,
        status: status,
        createdAt: DateTime(2026, 12, 24, 11, 53),
      );

  Future<void> pump(WidgetTester tester, List<Sale> sales,
      {DashboardStats? stats}) async {
    final storeBloc = MockStoreBloc();
    final dashboardBloc = MockDashboardBloc();
    when(() => storeBloc.state).thenReturn(fakeStoreLoaded());
    when(() => dashboardBloc.state).thenReturn(
        DashboardLoaded(stats ?? DashboardStats(recentSales: sales),
            period: 'today'));
    await pumpPageWithTheme(
      tester,
      DashboardPage(onTabChange: (_) {}),
      brightness: Brightness.light,
      size: const Size(390, 2400),
      wrap: (child) => MultiBlocProvider(
        providers: [
          BlocProvider<StoreBloc>.value(value: storeBloc),
          BlocProvider<DashboardBloc>.value(value: dashboardBloc),
        ],
        child: child,
      ),
    );
  }

  testWidgets('should show what the shop kept when part came back',
      (tester) async {
    await pump(tester, [
      sale('R-1', 81, 'PARTIALLY_RETURNED', 32.4),
      sale('R-2', 40, 'COMPLETED', 0),
    ]);
    expect(find.text('48,60 TJS'), findsOneWidget);
    expect(find.text('81 TJS'), findsNothing);
    expect(find.text('11:53 · Частичный возврат'), findsOneWidget);
    expect(find.text('40 TJS'), findsOneWidget);
    expect(find.text('11:53 · Наличные'), findsOneWidget);
  });

  testWidgets('should mark a sale that came back whole', (tester) async {
    await pump(tester, [sale('R-3', 50, 'RETURNED', 50)]);
    expect(find.text('-50 TJS'), findsOneWidget);
    expect(find.text('11:53 · Возврат'), findsOneWidget);
  });

  testWidgets('should put the words after the numbers in the right form',
      (tester) async {
    await pump(tester, const [],
        stats: const DashboardStats(
            totalProducts: 4, lowStockProducts: 2, todaySalesCount: 1));

    expect(find.text('4 товара · 2 мало'), findsOneWidget);
    expect(find.text('1 продажа'), findsOneWidget);
  });
}
