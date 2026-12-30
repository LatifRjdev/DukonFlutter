import 'package:dukonpro/domain/entities/product.dart';
import 'package:dukonpro/domain/entities/sale.dart';
import 'package:dukonpro/domain/entities/sale_item.dart';
import 'package:dukonpro/domain/repositories/sale_repository.dart';
import 'package:dukonpro/presentation/blocs/pos/cart_bloc.dart';
import 'package:dukonpro/presentation/blocs/pos/cart_event.dart';
import 'package:dukonpro/presentation/blocs/pos/cart_state.dart';
import 'package:dukonpro/presentation/blocs/pos/checkout_bloc.dart';
import 'package:dukonpro/presentation/blocs/pos/checkout_event.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockSaleRepository extends Mock implements SaleRepository {}

Product _product(String id, String unit, double stock, {double price = 10}) =>
    Product(
      id: id,
      storeId: 'store',
      name: id,
      sellPrice: price,
      quantity: stock,
      unit: unit,
      createdAt: DateTime(2026, 12, 30),
    );

void main() {
  group('cart', () {
    late CartBloc cart;

    setUp(() => cart = CartBloc());
    tearDown(() => cart.close());

    Future<List<double>> after(List<CartEvent> events) async {
      events.forEach(cart.add);
      await pumpEventQueue();
      return [for (final item in cart.state.items) item.quantity];
    }

    final rice = _product('rice', 'KG', 10.5, price: 9.99);

    test('should take a weight that was typed in', () async {
      expect(
          await after([
            CartItemAdded(product: rice),
            const CartItemQuantityChanged(productId: 'rice', quantity: 1.333),
          ]),
          [1.333]);
      expect(cart.state.total, 13.32);
    });

    test('should not sell more than is left, to the gram', () async {
      expect(
          await after([
            CartItemAdded(product: rice),
            const CartItemQuantityChanged(productId: 'rice', quantity: 11),
          ]),
          [10.5]);
      expect(await after([CartItemAdded(product: _product('tea', 'KG', 0.4))]),
          [10.5, 0.4]);
    });

    test('should keep three decimals when a step is added', () async {
      expect(
          await after([
            CartItemAdded(product: rice, quantity: 1.1),
            CartItemAdded(product: rice, quantity: 2.2),
          ]),
          [3.3]);
      expect(
          await after([
            const CartItemQuantityChanged(
                productId: 'rice', quantity: 3.3 - 1 - 1 - 1),
          ]),
          [0.3]);
    });

    test('should round every line, so that the lines add up', () async {
      await after([
        CartItemAdded(product: rice, quantity: 1.333),
        CartItemAdded(
            product: _product('tea', 'KG', 5, price: 9.99), quantity: 1.333),
      ]);

      // Twice 13.32. Rounded once, it would be 26.63.
      expect(cart.state.subtotal, 26.64);
    });

    test('should count a weighed line as one item', () async {
      await after([
        CartItemAdded(product: rice, quantity: 2.5),
        CartItemAdded(product: _product('lamp', 'PCS', 9), quantity: 3),
      ]);

      expect(cart.state.itemCount, 4);
    });
  });

  test('should send the weight and name it with its unit', () async {
    final sales = _MockSaleRepository();
    registerFallbackValue(<String, dynamic>{});
    when(() => sales.createSale(any(), any())).thenThrow(Exception());
    final checkout = CheckoutBloc(saleRepository: sales);
    addTearDown(checkout.close);

    checkout
      ..add(const CheckoutInitiated(
        items: [
          CartItem(
              productId: 'rice',
              productName: 'Рис',
              unitPrice: 10,
              quantity: 1.5,
              unit: 'KG'),
          CartItem(
              productId: 'lamp',
              productName: 'Лампа',
              unitPrice: 10,
              quantity: 2),
        ],
        subtotal: 35,
        discount: 0,
        total: 35,
      ))
      ..add(const CheckoutProcessPayment(storeId: 'store'));
    await pumpEventQueue();

    final data = verify(() => sales.createSale('store', captureAny()))
        .captured
        .single as Map<String, dynamic>;
    expect([for (final item in data['items'] as List) item['quantity']],
        [1.5, 2]);
    // Kept on the phone for a sale the server may refuse; the page that shows
    // it knows the language, this one does not.
    expect(data['_offlineSummary'], 'Рис × 1,5, Лампа × 2');
  });

  test('should work out what to hand back for part of a weight', () {
    final sale = Sale(
      id: 'sale',
      storeId: 'store',
      receiptNo: 'R-1',
      subtotal: 31.74,
      total: 31.74,
      paymentType: 'CASH',
      paidAmount: 31.74,
      createdAt: DateTime(2026, 12, 30),
      items: const [
        SaleItem(
            id: 'rice',
            saleId: 'sale',
            productId: 'p',
            productName: 'Рис',
            quantity: 1.333,
            unit: 'KG',
            unitPrice: 9.99,
            total: 13.32),
        SaleItem(
            id: 'tea',
            saleId: 'sale',
            productId: 'p2',
            productName: 'Чай',
            quantity: 0.3,
            refundedQuantity: 0.1,
            unit: 'KG',
            unitPrice: 61.4,
            total: 18.42),
      ],
    );

    // 13.32 / 1.333 × 0.5
    expect(sale.refundAmountFor({'rice': 0.5}), 5);
    // Everything that is left, though 0.3 − 0.1 is not quite 0.2.
    expect(sale.refundAmountFor({'rice': 1.333, 'tea': 0.2}), 31.74);
  });
}
