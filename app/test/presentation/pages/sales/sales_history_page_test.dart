// The page looked for a status the server never sends, so a returned sale
// looked paid and its money stayed in the total.
import 'package:bloc_test/bloc_test.dart';
import 'package:dukonpro/domain/entities/sale.dart';
import 'package:dukonpro/presentation/blocs/sales/sales_history_bloc.dart';
import 'package:dukonpro/presentation/blocs/sales/sales_history_event.dart';
import 'package:dukonpro/presentation/blocs/sales/sales_history_state.dart';
import 'package:dukonpro/presentation/blocs/store/store_bloc.dart';
import 'package:dukonpro/presentation/pages/sales/sales_history_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../fixtures/mock_blocs.dart';
import '../../../helpers/golden_pump_helper.dart';

class MockSalesHistoryBloc
    extends MockBloc<SalesHistoryEvent, SalesHistoryState>
    implements SalesHistoryBloc {}

void main() {
  Sale sale(String no, double total, String status, [double refunded = 0]) =>
      Sale(
        id: no,
        storeId: 's1',
        receiptNo: no,
        subtotal: total,
        total: total,
        refundedAmount: refunded,
        paymentType: 'CASH',
        paidAmount: total,
        status: status,
        createdAt: DateTime(2026, 12, 24),
      );

  testWidgets('should count only what the shop kept', (tester) async {
    final storeBloc = MockStoreBloc();
    final history = MockSalesHistoryBloc();
    when(() => storeBloc.state).thenReturn(fakeStoreLoaded());
    when(() => history.state).thenReturn(SalesHistoryLoaded(
      sales: [
        sale('R-1', 81, 'COMPLETED'),
        sale('R-2', 76.95, 'PARTIALLY_RETURNED', 30.78),
        sale('R-3', 50, 'RETURNED', 50),
        sale('R-4', 20, 'CANCELLED'),
      ],
      total: 4,
      totalPages: 1,
    ));
    await pumpPageWithTheme(
      tester,
      const SalesHistoryPage(),
      brightness: Brightness.light,
      wrap: (child) => MultiBlocProvider(
        providers: [
          BlocProvider<StoreBloc>.value(value: storeBloc),
          BlocProvider<SalesHistoryBloc>.value(value: history),
        ],
        child: child,
      ),
    );

    expect(find.textContaining('2 продаж  |  127,17'), findsOneWidget);
    expect(find.textContaining('46,17'), findsOneWidget);
    expect(find.text('Частичный возврат'), findsOneWidget);
    expect(find.textContaining('-50'), findsOneWidget);
    expect(find.text('Возврат'), findsNWidgets(2));
    expect(find.textContaining('-20'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
  });
}
