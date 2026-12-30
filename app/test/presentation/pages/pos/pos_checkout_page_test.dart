// app/test/presentation/pages/pos/pos_checkout_page_test.dart
//
// Covers SPEC.md #6: the cart quantity stepper's "+" button must not push
// an item's quantity past the product's stock on hand, and must surface a
// snackbar when the clamp is hit instead of silently doing nothing.
//
// The actual clamp is enforced in CartBloc (see cart_bloc_test.dart) —
// CartItem.stockQuantity is captured on every CartItemAdded regardless of
// which screen dispatched it, so it can't be bypassed the way the old
// page-local `_stockOnHand` map could (product-detail "Продать" and cart
// restore both dispatch straight into CartBloc, skipping this page).
// This test only covers the page's snackbar-vs-dispatch decision, reading
// item.stockQuantity from the (mocked) CartBloc state.
import 'package:bloc_test/bloc_test.dart';
import 'package:dukonpro/domain/entities/product.dart';
import 'package:dukonpro/presentation/blocs/customer/customer_list_bloc.dart';
import 'package:dukonpro/presentation/blocs/customer/customer_list_event.dart';
import 'package:dukonpro/presentation/blocs/customer/customer_list_state.dart';
import 'package:dukonpro/presentation/blocs/pos/cart_bloc.dart';
import 'package:dukonpro/presentation/blocs/pos/cart_event.dart';
import 'package:dukonpro/presentation/blocs/pos/cart_state.dart';
import 'package:dukonpro/presentation/blocs/pos/checkout_bloc.dart';
import 'package:dukonpro/presentation/blocs/pos/checkout_event.dart';
import 'package:dukonpro/presentation/blocs/pos/checkout_state.dart';
import 'package:dukonpro/presentation/blocs/product/product_list_bloc.dart';
import 'package:dukonpro/presentation/blocs/product/product_list_event.dart';
import 'package:dukonpro/presentation/blocs/product/product_list_state.dart';
import 'package:dukonpro/presentation/blocs/store/store_bloc.dart';
import 'package:dukonpro/presentation/pages/pos/pos_checkout_page.dart';
import 'package:dukonpro/presentation/widgets/common/app_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../fixtures/mock_blocs.dart';
import '../../../helpers/golden_pump_helper.dart';

class MockCartBloc extends MockBloc<CartEvent, CartState> implements CartBloc {}

class MockCheckoutBloc extends MockBloc<CheckoutEvent, CheckoutState>
    implements CheckoutBloc {}

class MockProductListBloc extends MockBloc<ProductListEvent, ProductListState>
    implements ProductListBloc {}

class MockCustomerListBloc
    extends MockBloc<CustomerListEvent, CustomerListState>
    implements CustomerListBloc {}

void main() {
  late MockStoreBloc storeBloc;
  late MockCartBloc cartBloc;
  late MockCheckoutBloc checkoutBloc;
  late MockProductListBloc productListBloc;
  late MockCustomerListBloc customerListBloc;

  final product = Product(
    id: 'p1',
    storeId: 'test-store-id',
    name: 'Test Product',
    sellPrice: 100,
    quantity: 3,
    createdAt: DateTime(2024, 1, 1),
  );

  CartState cartStateWithQuantity(double quantity) => CartState(
        items: [
          CartItem(
            productId: product.id,
            productName: product.name,
            unitPrice: product.sellPrice,
            quantity: quantity,
            // As CartBloc._onItemAdded would have captured it from
            // `product.quantity` on the CartItemAdded that put this item
            // in the cart.
            stockQuantity: product.quantity,
          ),
        ],
      );

  setUpAll(() {
    registerFallbackValue(CartCleared());
    registerFallbackValue(const CheckoutPaymentMethodSelected('CASH'));
  });

  setUp(() {
    storeBloc = MockStoreBloc();
    cartBloc = MockCartBloc();
    checkoutBloc = MockCheckoutBloc();
    productListBloc = MockProductListBloc();
    customerListBloc = MockCustomerListBloc();

    when(() => storeBloc.state).thenReturn(fakeStoreLoaded());
    when(() => checkoutBloc.state).thenReturn(const CheckoutState());
    when(() => productListBloc.state).thenReturn(
      ProductListLoaded(products: [product], total: 1, totalPages: 1),
    );
    when(() => customerListBloc.state).thenReturn(CustomerListInitial());
  });

  Widget page() => const PosCheckoutPage();

  Widget wrapWithBlocs(Widget child) => MultiBlocProvider(
        providers: [
          BlocProvider<StoreBloc>.value(value: storeBloc),
          BlocProvider<CartBloc>.value(value: cartBloc),
          BlocProvider<CheckoutBloc>.value(value: checkoutBloc),
          BlocProvider<ProductListBloc>.value(value: productListBloc),
          BlocProvider<CustomerListBloc>.value(value: customerListBloc),
        ],
        child: child,
      );

  // Taps the quick-add tile for [product], exactly as a cashier adding it
  // to the cart would. Since CartBloc is mocked here, this only dispatches
  // CartItemAdded — the resulting cart state (with stockQuantity already
  // set) comes from `cartStateWithQuantity` via `when(() => cartBloc.state)`.
  Future<void> addProductToCart(WidgetTester tester) async {
    await tester.tap(find.text(product.name).first);
    await tester.pump();
  }

  testWidgets('should keep the quick tiles when the catalogue is searched',
      (tester) async {
    Product other(String name) => Product(
        id: name,
        storeId: product.storeId,
        name: name,
        sellPrice: 1,
        createdAt: DateTime(2026));
    when(() => cartBloc.state).thenReturn(const CartState());
    whenListen(
      productListBloc,
      Stream.fromIterable([
        ProductListLoaded(products: [product], total: 1, totalPages: 1),
        ProductListLoaded(
            products: [other('Кончился')], total: 1, totalPages: 1, stock: 'out'),
      ]),
      initialState: ProductListInitial(),
    );
    await pumpPageWithTheme(tester, page(),
        brightness: Brightness.light, wrap: wrapWithBlocs);

    expect(find.text(product.name), findsOneWidget);
    expect(find.text('Кончился'), findsNothing);
  });

  group('PosCheckoutPage cart quantity stepper (SPEC.md #6)', () {
    testWidgets(
        'should stop incrementing and show a snackbar when quantity is already at stock on hand',
        (tester) async {
      when(() => cartBloc.state).thenReturn(cartStateWithQuantity(3));

      await pumpPageWithTheme(tester, page(),
          brightness: Brightness.light, wrap: wrapWithBlocs);
      await addProductToCart(tester);

      await tester.tap(find.byTooltip('Увеличить количество'));
      await tester.pump();

      expect(find.text('Больше нет в наличии'), findsOneWidget);
      verifyNever(() => cartBloc.add(any(that: isA<CartItemQuantityChanged>())));
    });

    testWidgets('should increment normally when quantity is below stock on hand',
        (tester) async {
      when(() => cartBloc.state).thenReturn(cartStateWithQuantity(2));

      await pumpPageWithTheme(tester, page(),
          brightness: Brightness.light, wrap: wrapWithBlocs);
      await addProductToCart(tester);

      await tester.tap(find.byTooltip('Увеличить количество'));
      await tester.pump();

      verify(() => cartBloc.add(
            const CartItemQuantityChanged(productId: 'p1', quantity: 3),
          )).called(1);
      expect(find.text('Больше нет в наличии'), findsNothing);
    });
  });

  group('weighed goods', () {
    final rice = Product(
      id: 'rice',
      storeId: 'test-store-id',
      name: 'Рис длиннозёрный пропаренный',
      sellPrice: 1250.5,
      quantity: 10.533,
      unit: 'KG',
      createdAt: DateTime(2026),
    );
    CartState weighed(double quantity) => CartState(items: [
          CartItem(
            productId: rice.id,
            productName: rice.name,
            unitPrice: rice.sellPrice,
            quantity: quantity,
            unit: 'KG',
            stockQuantity: rice.quantity,
          ),
        ]);

    /// The bottom of the page covers the cart until something is in it.
    Future<void> openCart(WidgetTester tester, CartState cart,
        {Size size = const Size(390, 844)}) async {
      when(() => cartBloc.state).thenReturn(cart);
      await pumpPageWithTheme(tester, page(),
          brightness: Brightness.light, wrap: wrapWithBlocs, size: size);
    }

    Future<void> type(WidgetTester tester, String shown, String text) async {
      await tester.ensureVisible(find.text(shown));
      await tester.tap(find.text(shown));
      await tester.pumpAndSettle();
      await tester.enterText(
          find.descendant(
              of: find.byType(AlertDialog), matching: find.byType(TextField)),
          text);
      await tester.tap(find.text('Сохранить'));
      await tester.pumpAndSettle();
    }

    testWidgets('should take the weight typed after tapping the number',
        (tester) async {
      await openCart(tester, weighed(1.5));

      await type(tester, '1,5 кг', '0,75');

      verify(() => cartBloc.add(const CartItemQuantityChanged(
          productId: 'rice', quantity: 0.75))).called(1);
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('should say how much there is instead of selling more',
        (tester) async {
      await openCart(tester, weighed(1.5));

      await type(tester, '1,5 кг', '11');
      expect(find.text('Не больше 10,533 кг'), findsOneWidget);
      await tester.enterText(find.byType(TextField).last, '1,2345');
      await tester.pump();
      expect(find.text('Не больше трёх знаков после запятой'), findsOneWidget);
      await tester.enterText(find.byType(TextField).last, '0');
      await tester.tap(find.text('Сохранить'));
      await tester.pump();

      expect(find.byType(AlertDialog), findsOneWidget);
      verifyNever(() => cartBloc.add(any(that: isA<CartItemQuantityChanged>())));
    });

    testWidgets('should not sell half of a piece', (tester) async {
      await openCart(tester, cartStateWithQuantity(2));

      await type(tester, '2', '1,5');

      expect(find.text('Только целое число'), findsOneWidget);
      verifyNever(() => cartBloc.add(any(that: isA<CartItemQuantityChanged>())));
    });

    testWidgets('should fit a long weight on a narrow phone', (tester) async {
      await openCart(tester, weighed(10.533), size: const Size(320, 640));

      expect(find.text('10,533 кг'), findsOneWidget);
      expect(tester.takeException(), isNull);
      final name = tester.renderObject<RenderBox>(find.text(rice.name).last);
      expect(name.size.width, greaterThan(100));
    });
  });

  testWidgets('should show the birthday discount and hand it to checkout',
      (tester) async {
    when(() => cartBloc.state).thenReturn(
        cartStateWithQuantity(1).copyWith(birthdayDiscountPercent: 10));
    await pumpPageWithTheme(tester, page(),
        brightness: Brightness.light, wrap: wrapWithBlocs);

    expect(find.text('День рождения (-10%)'), findsOneWidget);
    expect(find.textContaining('90'), findsWidgets);

    await tester.tap(find.text('Карта'));
    await tester.pump();
    await tester.tap(find.byType(AppButton));
    await tester.pump();
    final started = verify(() => checkoutBloc.add(captureAny()))
        .captured
        .whereType<CheckoutInitiated>()
        .single;
    expect(started.birthdayDiscount, isTrue);
    expect(started.total, 90);
  });

  group('PosCheckoutPage card payment confirmation (SPEC.md #8)', () {
    // Cash and debt payments both push a dedicated confirmation screen
    // before CheckoutBloc ever processes the sale. Card payment used to
    // dispatch CheckoutProcessPayment straight from the checkout CTA with
    // no review step — this group proves it now shows a confirmation
    // dialog first, and that cancelling it never reaches CheckoutBloc.
    setUp(() {
      when(() => cartBloc.state).thenReturn(
        CartState(
          items: [
            CartItem(
              productId: product.id,
              productName: product.name,
              unitPrice: product.sellPrice,
              quantity: 1,
              stockQuantity: product.quantity,
            ),
          ],
        ),
      );
    });

    Future<void> selectCardAndTapCheckout(WidgetTester tester) async {
      await tester.tap(find.text('Карта'));
      await tester.pump();
      await tester.tap(find.byType(AppButton));
      await tester.pump();
    }

    testWidgets(
        'tapping the checkout CTA with CARD selected shows a confirmation '
        'dialog instead of processing immediately', (tester) async {
      await pumpPageWithTheme(tester, page(),
          brightness: Brightness.light, wrap: wrapWithBlocs);

      await selectCardAndTapCheckout(tester);

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('Оплата картой?'), findsOneWidget);
      verifyNever(() => checkoutBloc.add(any(that: isA<CheckoutProcessPayment>())));
    });

    testWidgets('cancelling the card-payment confirmation does not process the sale',
        (tester) async {
      await pumpPageWithTheme(tester, page(),
          brightness: Brightness.light, wrap: wrapWithBlocs);

      await selectCardAndTapCheckout(tester);
      await tester.tap(find.text('Отмена'));
      await tester.pump();

      expect(find.byType(AlertDialog), findsNothing);
      verifyNever(() => checkoutBloc.add(any(that: isA<CheckoutProcessPayment>())));
    });

    testWidgets('confirming the card-payment dialog processes the sale',
        (tester) async {
      await pumpPageWithTheme(tester, page(),
          brightness: Brightness.light, wrap: wrapWithBlocs);

      await selectCardAndTapCheckout(tester);
      await tester.tap(find.text('Подтвердить'));
      await tester.pump();

      expect(find.byType(AlertDialog), findsNothing);
      verify(() => checkoutBloc.add(any(that: isA<CheckoutPaidAmountChanged>())))
          .called(1);
      verify(() => checkoutBloc.add(any(that: isA<CheckoutProcessPayment>())))
          .called(1);
    });
  });
  group('a discount that leaves nothing to pay', () {
    Future<void> enterDiscount(
        WidgetTester tester, String type, String value) async {
      when(() => cartBloc.state).thenReturn(cartStateWithQuantity(1));
      await pumpPageWithTheme(tester, page(),
          brightness: Brightness.light, wrap: wrapWithBlocs);
      await tester.tap(find.text('%'));
      await tester.pumpAndSettle();
      await tester.tap(find.descendant(
          of: find.byType(AlertDialog), matching: find.text(type)));
      await tester.pump();
      await tester.enterText(
          find.descendant(
              of: find.byType(AlertDialog), matching: find.byType(TextField)),
          value);
      await tester.tap(find.text('Применить'));
      await tester.pumpAndSettle();
    }

    for (final (type, value) in [('%', '150'), ('TJS', '100,01')]) {
      testWidgets('should refuse $value $type off 100', (tester) async {
        await enterDiscount(tester, type, value);

        expect(find.text('Скидка не может быть больше суммы чека'),
            findsOneWidget);
        verifyNever(
            () => cartBloc.add(any(that: isA<CartDiscountApplied>())));
      });
    }

    testWidgets('should take the whole sum', (tester) async {
      await enterDiscount(tester, '%', '100');
      verify(() => cartBloc.add(
              const CartDiscountApplied(discount: 100, type: 'PERCENTAGE')))
          .called(1);
    });

    testWidgets('should ask before giving goods away', (tester) async {
      when(() => cartBloc.state).thenReturn(cartStateWithQuantity(1)
          .copyWith(discount: 100, discountType: 'PERCENTAGE'));
      await pumpPageWithTheme(tester, page(),
          brightness: Brightness.light, wrap: wrapWithBlocs);
      await tester.tap(find.text('Карта'));
      await tester.pump();
      await tester.tap(find.byType(AppButton));
      await tester.pumpAndSettle();

      expect(find.text('Отдать бесплатно?'), findsOneWidget);
      verifyNever(() => checkoutBloc.add(any(that: isA<CheckoutInitiated>())));

      await tester.tap(find.text('Подтвердить'));
      await tester.pumpAndSettle();
      verify(() => checkoutBloc.add(any(that: isA<CheckoutInitiated>())))
          .called(1);
    });
  });

  group('PosCheckoutPage empty states', () {
    testWidgets(
        'should offer the cart hint when the store has products but the cart is empty',
        (tester) async {
      when(() => cartBloc.state).thenReturn(const CartState());

      await pumpPageWithTheme(tester, page(),
          brightness: Brightness.light, wrap: wrapWithBlocs);

      expect(find.text('Корзина пуста'), findsOneWidget);
      expect(find.textContaining('выберите из списка выше'), findsOneWidget);
    });

    testWidgets(
        'should send the merchant to the catalogue when the store has no products at all',
        (tester) async {
      // The old copy told a brand-new merchant to "выберите из списка выше"
      // while the quick-pick strip above was empty, which is the one screen
      // they land on first.
      when(() => cartBloc.state).thenReturn(const CartState());
      when(() => productListBloc.state).thenReturn(
        const ProductListLoaded(products: [], total: 0, totalPages: 0),
      );

      await pumpPageWithTheme(tester, page(),
          brightness: Brightness.light, wrap: wrapWithBlocs);

      expect(find.text('Добавьте свой первый товар'), findsOneWidget);
      expect(find.text('Добавить товар'), findsOneWidget);
      // The advice that would point at an empty strip must be gone.
      expect(find.textContaining('выберите из списка выше'), findsNothing);
    });
  });

}
