import 'package:bloc_test/bloc_test.dart';
import 'package:dukonpro/domain/entities/customer.dart';
import 'package:dukonpro/domain/entities/supplier.dart';
import 'package:dukonpro/injection.dart';
import 'package:dukonpro/l10n/app_localizations.dart';
import 'package:dukonpro/presentation/blocs/customer_detail/customer_detail_bloc.dart';
import 'package:dukonpro/presentation/blocs/customer_detail/customer_detail_event.dart';
import 'package:dukonpro/presentation/blocs/customer_detail/customer_detail_state.dart';
import 'package:dukonpro/presentation/blocs/supplier_detail/supplier_detail_bloc.dart';
import 'package:dukonpro/presentation/blocs/supplier_detail/supplier_detail_event.dart';
import 'package:dukonpro/presentation/blocs/supplier_detail/supplier_detail_state.dart';
import 'package:dukonpro/presentation/pages/customer/customer_detail_page.dart';
import 'package:dukonpro/presentation/pages/supplier/supplier_detail_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

class _MockSupplierBloc
    extends MockBloc<SupplierDetailEvent, SupplierDetailState>
    implements SupplierDetailBloc {}

class _MockCustomerBloc
    extends MockBloc<CustomerDetailEvent, CustomerDetailState>
    implements CustomerDetailBloc {}

/// The card kept the old debt after a payment was taken on the next screen.
void main() {
  setUp(sl.reset);
  tearDown(sl.reset);

  Future<void> open(WidgetTester tester, Widget card) async {
    tester.view.physicalSize = const Size(412, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Widget next(BuildContext _, GoRouterState _) =>
        Scaffold(appBar: AppBar(leading: const BackButton()));
    await tester.pumpWidget(MaterialApp.router(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('ru'),
      routerConfig: GoRouter(routes: [
        GoRoute(path: '/', builder: (_, _) => card),
        GoRoute(path: '/debts/supplier', builder: next),
        GoRoute(path: '/debts/customer', builder: next),
        GoRoute(path: '/customers/form', builder: next),
      ]),
    ));
    await tester.pumpAndSettle();
  }

  Future<void> goAndReturn(WidgetTester tester, Finder button) async {
    await tester.tap(button);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
  }

  for (final button in ['Оплата', 'Записать оплату']) {
    testWidgets('should ask for the supplier again after "$button"',
        (tester) async {
      final bloc = _MockSupplierBloc();
      when(() => bloc.state).thenReturn(const SupplierDetailLoaded(Supplier(
          id: 'p1',
          storeId: 's1',
          name: 'Оптовик',
          phone: '+992900000001',
          debt: 90)));
      sl.registerFactory<SupplierDetailBloc>(() => bloc);
      const asked = SupplierDetailRequested(storeId: 's1', supplierId: 'p1');

      await open(
          tester, const SupplierDetailPage(storeId: 's1', supplierId: 'p1'));
      verify(() => bloc.add(asked)).called(1);

      await goAndReturn(tester, find.text(button));
      verify(() => bloc.add(asked)).called(1);
    });
  }

  for (final (what, button) in [
    ('the debts', find.text('Посмотреть долги')),
    ('a change', find.text('Изменить')),
  ]) {
    testWidgets('should ask for the customer again after $what',
        (tester) async {
      final bloc = _MockCustomerBloc();
      when(() => bloc.state).thenReturn(const CustomerDetailLoaded(
          customer: Customer(
              id: 'c1',
              storeId: 's1',
              name: 'Фаррух',
              phone: '+992900000002',
              debt: 9.5),
          recentSales: []));
      const asked = CustomerDetailRequested(storeId: 's1', customerId: 'c1');

      await open(
        tester,
        BlocProvider<CustomerDetailBloc>.value(
          value: bloc,
          child: const CustomerDetailPage(storeId: 's1', customerId: 'c1'),
        ),
      );
      verify(() => bloc.add(asked)).called(1);

      await goAndReturn(tester, button);
      verify(() => bloc.add(asked)).called(1);
    });
  }
}
