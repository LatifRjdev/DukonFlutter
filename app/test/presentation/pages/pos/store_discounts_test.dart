import 'package:bloc_test/bloc_test.dart';
import 'package:dukonpro/core/errors/exceptions.dart';
import 'package:dukonpro/domain/entities/discount.dart';
import 'package:dukonpro/domain/entities/product.dart';
import 'package:dukonpro/domain/repositories/discount_repository.dart';
import 'package:dukonpro/injection.dart';
import 'package:dukonpro/presentation/blocs/customer/customer_list_bloc.dart';
import 'package:dukonpro/presentation/blocs/customer/customer_list_event.dart';
import 'package:dukonpro/presentation/blocs/customer/customer_list_state.dart';
import 'package:dukonpro/presentation/blocs/pos/cart_bloc.dart';
import 'package:dukonpro/presentation/blocs/pos/cart_event.dart';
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

import '../../../fixtures/mock_blocs.dart';
import '../../../helpers/golden_pump_helper.dart';

class _Discounts extends Mock implements DiscountRepository {}

class _Checkout extends MockBloc<CheckoutEvent, CheckoutState>
    implements CheckoutBloc {}

class _Products extends MockBloc<ProductListEvent, ProductListState>
    implements ProductListBloc {}

class _Customers extends MockBloc<CustomerListEvent, CustomerListState>
    implements CustomerListBloc {}

void main() {
  late _Discounts discounts;
  late CartBloc cart;

  final sugar = Product(
    id: 'p',
    storeId: 'test-store-id',
    name: 'Сахар',
    sellPrice: 100,
    quantity: 10,
    createdAt: DateTime(2026),
  );

  setUp(() {
    discounts = _Discounts();
    sl.registerSingleton<DiscountRepository>(discounts);
  });
  tearDown(() => sl.unregister<DiscountRepository>());

  Future<void> openDialog(WidgetTester tester) async {
    final store = MockStoreBloc();
    when(() => store.state).thenReturn(fakeStoreLoaded());
    final checkout = _Checkout();
    when(() => checkout.state).thenReturn(const CheckoutState());
    final products = _Products();
    when(() => products.state).thenReturn(ProductListInitial());
    final customers = _Customers();
    when(() => customers.state).thenReturn(CustomerListInitial());
    cart = CartBloc()
      ..add(CartItemAdded(product: sugar))
      ..add(const CartItemQuantityChanged(productId: 'p', quantity: 2));
    addTearDown(cart.close);
    await tester.pump();
    await pumpPageWithTheme(
      tester,
      const PosCheckoutPage(),
      brightness: Brightness.light,
      wrap: (child) => MultiBlocProvider(
        providers: [
          BlocProvider<StoreBloc>.value(value: store),
          BlocProvider<CartBloc>.value(value: cart),
          BlocProvider<CheckoutBloc>.value(value: checkout),
          BlocProvider<ProductListBloc>.value(value: products),
          BlocProvider<CustomerListBloc>.value(value: customers),
        ],
        child: child,
      ),
    );
    await tester.ensureVisible(find.text('%'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('%'));
    await tester.pumpAndSettle();
  }

  testWidgets('should offer the discounts set up for the store', (tester) async {
    when(() => discounts.getApplicable('test-store-id', total: 200))
        .thenAnswer((_) async => const [
              Discount(
                  id: 'd1',
                  name: 'Летняя',
                  isPercentage: true,
                  value: 10,
                  minTotal: 150),
              Discount(
                  id: 'd2', name: 'Своим', isPercentage: false, value: 5.5),
            ]);
    await openDialog(tester);
    expect(find.text('Своим: 5,50 TJS'), findsOneWidget);

    await tester.tap(find.text('Летняя: 10%'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(cart.state.discountAmount, 20);
    expect(cart.state.total, 180);

    // Below the smallest order it is for, and back above it.
    cart.add(const CartItemQuantityChanged(productId: 'p', quantity: 1));
    await tester.pumpAndSettle();
    expect(cart.state.total, 100);
    cart.add(const CartItemQuantityChanged(productId: 'p', quantity: 3));
    await tester.pumpAndSettle();
    expect(cart.state.total, 270);
  });

  testWidgets('should still take a discount by hand when they do not load',
      (tester) async {
    when(() => discounts.getApplicable(any(), total: any(named: 'total')))
        .thenThrow(const NetworkException('off'));
    await openDialog(tester);
    expect(find.text('Скидки магазина не загрузились'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, '7');
    await tester.tap(find.text('Применить'));
    await tester.pumpAndSettle();

    expect(cart.state.total, 193);
  });
}
