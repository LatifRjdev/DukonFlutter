import 'package:bloc_test/bloc_test.dart';
import 'package:dukonpro/core/utils/formatters.dart';
import 'package:dukonpro/presentation/blocs/debt/debt_bloc.dart';
import 'package:dukonpro/presentation/blocs/debt/debt_event.dart';
import 'package:dukonpro/presentation/blocs/debt/debt_state.dart';
import 'package:dukonpro/presentation/pages/debt/customer_debts_page.dart';
import 'package:dukonpro/presentation/pages/debt/supplier_debts_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/golden_pump_helper.dart';

class MockDebtBloc extends MockBloc<DebtEvent, DebtState> implements DebtBloc {}

/// The date came straight from the server: "2026-12-29", and a day behind for
/// whatever happened after midnight in Dushanbe.
void main() {
  const fromServer = '2026-12-29T19:24:00.000Z';
  final shown = Formatters.date(DateTime.parse(fromServer).toLocal());

  Future<void> pump(WidgetTester tester, Widget page, DebtState state) {
    final bloc = MockDebtBloc();
    when(() => bloc.state).thenReturn(state);
    return pumpPageWithTheme(
      tester,
      page,
      brightness: Brightness.light,
      wrap: (child) =>
          BlocProvider<DebtBloc>.value(value: bloc, child: child),
    );
  }

  testWidgets('should show the day of a sale on credit as people write it',
      (tester) async {
    await pump(
      tester,
      const CustomerDebtsPage(
          storeId: 's1', customerId: 'c1', customerName: 'Фаррух'),
      const CustomerDebtsLoaded(totalDebt: 14.5, sales: [
        {
          'id': 'sale-1',
          'receiptNo': 'R-000002',
          'total': 14.5,
          'debtAmount': 14.5,
          'createdAt': fromServer,
        }
      ]),
    );

    expect(find.text(shown), findsOneWidget);
  });

  testWidgets('should show the day of a payment to a supplier the same way',
      (tester) async {
    await pump(
      tester,
      const SupplierDebtsPage(
          storeId: 's1', supplierId: 'p1', supplierName: 'Поставщик'),
      const SupplierDebtsLoaded(debt: 0, payments: [
        {'id': 'x', 'amount': 5, 'method': 'CASH', 'createdAt': fromServer}
      ]),
    );

    expect(find.text(shown), findsOneWidget);
  });
}
