import 'package:dukonpro/core/utils/money.dart';
import 'package:dukonpro/domain/repositories/sale_repository.dart';
import 'package:dukonpro/presentation/blocs/customer/customer_list_bloc.dart';
import 'package:dukonpro/presentation/blocs/customer/customer_list_event.dart';
import 'package:dukonpro/presentation/blocs/customer/customer_list_state.dart';
import 'package:dukonpro/presentation/blocs/pos/cart_bloc.dart';
import 'package:dukonpro/presentation/blocs/pos/cart_event.dart';
import 'package:dukonpro/presentation/blocs/pos/cart_state.dart';
import 'package:dukonpro/presentation/blocs/pos/checkout_bloc.dart';
import 'package:dukonpro/presentation/blocs/pos/checkout_event.dart';
import 'package:dukonpro/presentation/blocs/store/store_bloc.dart';
import 'package:dukonpro/presentation/pages/pos/credit_sale_page.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../fixtures/mock_blocs.dart';
import '../../../helpers/golden_pump_helper.dart';

class _Cart extends MockBloc<CartEvent, CartState> implements CartBloc {}

class _Customers extends MockBloc<CustomerListEvent, CustomerListState>
    implements CustomerListBloc {}

class _Sales extends Mock implements SaleRepository {}

// "Смешанная" opened the cash screen, which refuses less than the full price,
// so there was nowhere to enter the part that stays as a debt.
void main() {
  late _Sales sales;

  const items = [
    CartItem(productId: 'p', productName: 'Сахар', unitPrice: 50, quantity: 2),
  ];

  setUpAll(() => registerFallbackValue(<String, dynamic>{}));

  Future<void> open(WidgetTester tester, {String method = 'MIXED'}) async {
    sales = _Sales();
    when(() => sales.createSale(any(), any())).thenThrow(Exception('stop'));
    final store = MockStoreBloc();
    when(() => store.state).thenReturn(fakeStoreLoaded());
    final cart = _Cart();
    when(() => cart.state).thenReturn(const CartState(items: items));
    final customers = _Customers();
    when(() => customers.state).thenReturn(CustomerListInitial());
    final checkout = CheckoutBloc(saleRepository: sales)
      ..add(const CheckoutInitiated(
        items: items,
        subtotal: 100,
        discount: 0,
        total: 100,
        customerId: 'c1',
        customerName: 'Алишер',
      ))
      ..add(CheckoutPaymentMethodSelected(method));
    addTearDown(checkout.close);
    await tester.pump();
    await pumpPageWithTheme(
      tester,
      const CreditSalePage(),
      brightness: Brightness.light,
      wrap: (child) => MultiBlocProvider(
        providers: [
          BlocProvider<StoreBloc>.value(value: store),
          BlocProvider<CartBloc>.value(value: cart),
          BlocProvider<CheckoutBloc>.value(value: checkout),
          BlocProvider<CustomerListBloc>.value(value: customers),
        ],
        child: child,
      ),
    );
  }

  Map<String, dynamic> sent() =>
      verify(() => sales.createSale(any(), captureAny())).captured.single
          as Map<String, dynamic>;

  testWidgets('should take one part now and leave the rest as a debt',
      (tester) async {
    await open(tester);

    await tester.enterText(find.byType(TextField).first, '30,50');
    await tester.pump();
    expect(find.text('${formatMoney(69.5)} TJS'), findsOneWidget);
    await tester.tap(find.text('Оформить продажу'));
    await tester.pump();

    final sale = sent();
    expect(sale['paymentType'], 'MIXED');
    expect(sale['paidAmount'], 30.5);
    expect(sale['customerId'], 'c1');
    await tester.pumpAndSettle();
  });

  testWidgets('should not go through when nothing or everything is paid',
      (tester) async {
    await open(tester);

    for (final amount in ['', '0', '100', '120']) {
      await tester.enterText(find.byType(TextField).first, amount);
      await tester.pump();
      await tester.tap(find.text('Оформить продажу'));
      await tester.pump();
    }

    verifyNever(() => sales.createSale(any(), any()));
  });

  testWidgets('should still leave the whole price as a debt otherwise',
      (tester) async {
    await open(tester, method: 'DEBT');

    await tester.tap(find.text('Оформить в долг'));
    await tester.pump();

    final sale = sent();
    expect(sale['paymentType'], 'DEBT');
    expect(sale['paidAmount'], 0);
    await tester.pumpAndSettle();
  });
}

