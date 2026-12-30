import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dukonpro/domain/entities/product.dart';
import 'package:dukonpro/presentation/blocs/customer/customer_list_bloc.dart';
import 'package:dukonpro/presentation/blocs/customer/customer_list_event.dart';
import 'package:dukonpro/presentation/blocs/customer/customer_list_state.dart';
import 'package:dukonpro/presentation/blocs/pos/cart_bloc.dart';
import 'package:dukonpro/presentation/blocs/pos/checkout_bloc.dart';
import 'package:dukonpro/presentation/blocs/pos/checkout_event.dart';
import 'package:dukonpro/presentation/blocs/pos/checkout_state.dart';
import 'package:dukonpro/presentation/blocs/product/product_list_bloc.dart';
import 'package:dukonpro/presentation/blocs/product/product_list_event.dart';
import 'package:dukonpro/presentation/blocs/product/product_list_state.dart';
import 'package:dukonpro/presentation/blocs/store/store_bloc.dart';
import 'package:dukonpro/presentation/pages/pos/pos_checkout_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../fixtures/mock_blocs.dart';
import '../../../helpers/fake_scanner.dart';
import '../../../helpers/golden_pump_helper.dart';

class _Checkout extends MockBloc<CheckoutEvent, CheckoutState>
    implements CheckoutBloc {}

class _Products extends MockBloc<ProductListEvent, ProductListState>
    implements ProductListBloc {}

class _Customers extends MockBloc<CustomerListEvent, CustomerListState>
    implements CustomerListBloc {}

Product _product(String id, String barcode) => Product(
      id: id,
      storeId: 'test-store-id',
      name: 'Товар $id',
      barcode: barcode,
      sellPrice: 10,
      quantity: 5,
      createdAt: DateTime(2026),
    );

void main() {
  late CartBloc cart;

  /// Scans [code] at the till, and the search answers with [found].
  Future<void> scanAtTheTill(
    WidgetTester tester, {
    required bool autoAdd,
    required String code,
    required List<Product> found,
  }) async {
    SharedPreferences.setMockInitialValues({'scanner_auto_add': autoAdd});
    fakeScannerCamera(tester);
    final store = MockStoreBloc();
    when(() => store.state).thenReturn(fakeStoreLoaded());
    final checkout = _Checkout();
    when(() => checkout.state).thenReturn(const CheckoutState());
    final answers = StreamController<ProductListState>();
    final products = _Products();
    whenListen(products, answers.stream, initialState: ProductListInitial());
    addTearDown(() => unawaited(answers.close()));
    final customers = _Customers();
    when(() => customers.state).thenReturn(CustomerListInitial());
    await pumpPageWithTheme(
      tester,
      const PosCheckoutPage(),
      brightness: Brightness.light,
      wrap: (child) => MultiBlocProvider(
        providers: [
          BlocProvider<StoreBloc>.value(value: store),
          BlocProvider<CartBloc>(create: (_) => cart = CartBloc()),
          BlocProvider<CheckoutBloc>.value(value: checkout),
          BlocProvider<ProductListBloc>.value(value: products),
          BlocProvider<CustomerListBloc>.value(value: customers),
        ],
        child: child,
      ),
    );
    await tester.tap(find.byIcon(Icons.qr_code_scanner));
    await tester.pumpAndSettle();
    scan(tester, code);
    await tester.pumpAndSettle();
    verify(() => products.add(ProductListSearchChanged(code, immediate: true)))
        .called(1);
    answers.add(ProductListLoaded(
        products: found, total: found.length, totalPages: 1, currentPage: 1));
    await tester.pumpAndSettle();
  }

  testWidgets('should put the scanned product in the cart when that is set',
      (tester) async {
    await scanAtTheTill(tester, autoAdd: true, code: '460', found: [
      _product('a', '4600'),
      _product('b', '460'),
    ]);

    expect(cart.state.items.single.productId, 'b');
    expect(find.text('460'), findsNothing);
  });

  testWidgets('should show what was found when nothing has that very code',
      (tester) async {
    await scanAtTheTill(tester,
        autoAdd: true, code: '460', found: [_product('a', '4600')]);

    expect(cart.state.isEmpty, isTrue);
    expect(find.text('Товар a'), findsWidgets);
  });

  testWidgets('should leave the choice to the cashier when it is not set',
      (tester) async {
    await scanAtTheTill(tester,
        autoAdd: false, code: '460', found: [_product('b', '460')]);

    expect(cart.state.isEmpty, isTrue);
    expect(find.text('Товар b'), findsWidgets);
  });
}
