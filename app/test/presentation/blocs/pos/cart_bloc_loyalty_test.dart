import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:dukonpro/domain/entities/loyalty_transaction.dart';
import 'package:dukonpro/domain/repositories/loyalty_repository.dart';
import 'package:dukonpro/presentation/blocs/pos/cart_bloc.dart';
import 'package:dukonpro/presentation/blocs/pos/cart_event.dart';
import 'package:dukonpro/presentation/blocs/pos/cart_state.dart';

class MockLoyaltyRepository extends Mock implements LoyaltyRepository {}

void main() {
  late MockLoyaltyRepository loyaltyRepo;

  setUp(() {
    loyaltyRepo = MockLoyaltyRepository();
    when(() => loyaltyRepo.getCustomerBalance(any(), any())).thenAnswer(
      (_) async => (points: 200, birthdayDiscount: 0.0, transactions: <LoyaltyTransaction>[]),
    );
    when(() => loyaltyRepo.getSettings(any())).thenAnswer(
      (_) async => <String, dynamic>{'pointValue': 0.01},
    );
  });

  group('loyalty balance loading', () {
    blocTest<CartBloc, CartState>(
      'should load loyalty balance when customer is selected',
      build: () => CartBloc(loyaltyRepository: loyaltyRepo),
      act: (bloc) => bloc.add(
        const CartCustomerSelected(customerId: 'c1', customerName: 'Ali', storeId: 's1'),
      ),
      wait: const Duration(milliseconds: 100),
      expect: () => [
        isA<CartState>()
            .having((s) => s.customerId, 'customerId', 'c1')
            .having((s) => s.redemptionPoints, 'redemption reset', 0),
        isA<CartState>()
            .having((s) => s.customerLoyaltyPoints, 'points', 200)
            .having((s) => s.loyaltyPointValue, 'pointValue', 0.01),
      ],
    );

    blocTest<CartBloc, CartState>(
      'should clear loyalty when customer is removed',
      build: () => CartBloc(loyaltyRepository: loyaltyRepo),
      seed: () => const CartState(
        customerId: 'c1',
        customerName: 'Ali',
        customerLoyaltyPoints: 200,
        loyaltyPointValue: 0.01,
        redemptionPoints: 50,
      ),
      act: (bloc) => bloc.add(const CartCustomerSelected(customerId: null)),
      expect: () => [
        isA<CartState>()
            .having((s) => s.customerId, 'customerId', null)
            .having((s) => s.customerLoyaltyPoints, 'points', 0)
            .having((s) => s.redemptionPoints, 'redemption', 0),
      ],
    );

    blocTest<CartBloc, CartState>(
      'should silently ignore loyalty errors and keep cart usable',
      build: () {
        when(() => loyaltyRepo.getCustomerBalance(any(), any()))
            .thenThrow(Exception('network'));
        when(() => loyaltyRepo.getSettings(any()))
            .thenThrow(Exception('network'));
        return CartBloc(loyaltyRepository: loyaltyRepo);
      },
      act: (bloc) => bloc.add(
        const CartCustomerSelected(customerId: 'c1', customerName: 'Ali', storeId: 's1'),
      ),
      wait: const Duration(milliseconds: 100),
      expect: () => [
        isA<CartState>()
            .having((s) => s.customerId, 'customerId', 'c1')
            .having((s) => s.customerLoyaltyPoints, 'points still 0', 0),
      ],
    );
  });

  group('birthday discount', () {
    const bread = CartItem(
        productId: 'p1', productName: 'Bread', unitPrice: 100, quantity: 1);

    test('should come after the cashier discount and before points', () {
      const cart = CartState(
        items: [bread],
        discount: 20,
        customerLoyaltyPoints: 100,
        loyaltyPointValue: 0.05,
        redemptionPoints: 100,
        birthdayDiscountPercent: 10,
      );
      // The same figures as the server's own test.
      expect(cart.birthdayDiscountAmount, 8);
      expect(cart.total, 67);
    });

    test('should be nothing when the cashier already gave it all away', () {
      const cart = CartState(
          items: [bread], discount: 150, birthdayDiscountPercent: 10);
      expect(cart.birthdayDiscountAmount, 0);
      expect(cart.total, 0);
    });

    blocTest<CartBloc, CartState>(
      'should follow the customer the server says has a birthday',
      build: () {
        when(() => loyaltyRepo.getCustomerBalance(any(), 'c1')).thenAnswer(
          (_) async => (
            points: 0,
            birthdayDiscount: 10.0,
            transactions: <LoyaltyTransaction>[],
          ),
        );
        // Nothing arrives for the second one to overwrite the first with.
        when(() => loyaltyRepo.getCustomerBalance(any(), 'c2'))
            .thenAnswer((_) async => throw Exception('network'));
        return CartBloc(loyaltyRepository: loyaltyRepo);
      },
      seed: () => const CartState(items: [bread]),
      act: (bloc) async {
        bloc.add(const CartCustomerSelected(customerId: 'c1', storeId: 's1'));
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(bloc.state.total, 90);
        bloc.add(const CartCustomerSelected(customerId: 'c2', storeId: 's1'));
        await Future<void>.delayed(const Duration(milliseconds: 20));
      },
      verify: (bloc) => expect(bloc.state.total, 100),
    );

    blocTest<CartBloc, CartState>(
      'should ignore a balance that arrives for the previous customer',
      build: () => CartBloc(loyaltyRepository: loyaltyRepo),
      seed: () => const CartState(items: [bread], customerId: 'c2'),
      act: (bloc) => bloc.add(const LoyaltyBalanceLoaded(
        customerId: 'c1',
        points: 500,
        pointValue: 1,
        birthdayDiscountPercent: 10,
      )),
      expect: () => <CartState>[],
    );

    blocTest<CartBloc, CartState>(
      'should not offer points while the programme is switched off',
      build: () {
        when(() => loyaltyRepo.getSettings(any())).thenAnswer((_) async =>
            <String, dynamic>{'isEnabled': false, 'pointValue': 0.01});
        return CartBloc(loyaltyRepository: loyaltyRepo);
      },
      act: (bloc) =>
          bloc.add(const CartCustomerSelected(customerId: 'c1', storeId: 's1')),
      wait: const Duration(milliseconds: 50),
      verify: (bloc) => expect(bloc.state.loyaltyPointValue, 0),
    );
  });

  group('redemption', () {
    blocTest<CartBloc, CartState>(
      'should cap redemption at floor(total / pointValue)',
      build: () => CartBloc(loyaltyRepository: loyaltyRepo),
      seed: () => const CartState(
        customerLoyaltyPoints: 5000,
        loyaltyPointValue: 0.01,
        redemptionPoints: 10,
      ),
      act: (bloc) => bloc.add(const RedemptionPointsChanged(99999)),
      // subtotal = 0, maxByTotal = 0, cap = 0 → changed from 10 to 0
      expect: () => [
        isA<CartState>().having((s) => s.redemptionPoints, 'capped at 0', 0),
      ],
    );

    blocTest<CartBloc, CartState>(
      'should apply requested redemption within cart total and balance',
      build: () => CartBloc(loyaltyRepository: loyaltyRepo),
      seed: () => CartState(
        items: [
          CartItem(
            productId: 'p1',
            productName: 'Widget',
            unitPrice: 500,
            quantity: 1,
            unit: 'PCS',
          ),
        ],
        customerLoyaltyPoints: 5000,
        loyaltyPointValue: 0.01,
      ),
      act: (bloc) => bloc.add(const RedemptionPointsChanged(100)),
      // total=500, pointValue=0.01, maxByTotal=50000 → cap=min(5000,50000)=5000
      // requested 100 < 5000 → accepted as-is
      expect: () => [
        isA<CartState>()
            .having((s) => s.redemptionPoints, 'points', 100)
            .having((s) => s.loyaltyRedemptionValue, 'redemption value', 1.0),
      ],
    );

    blocTest<CartBloc, CartState>(
      'should reflect redemption in total',
      build: () => CartBloc(loyaltyRepository: loyaltyRepo),
      seed: () => CartState(
        items: [
          CartItem(
            productId: 'p1',
            productName: 'Widget',
            unitPrice: 200,
            quantity: 1,
            unit: 'PCS',
          ),
        ],
        customerLoyaltyPoints: 1000,
        loyaltyPointValue: 0.5,
        redemptionPoints: 50,
      ),
      act: (bloc) => bloc.add(const RedemptionPointsChanged(100)),
      // max by balance = 1000, maxByTotal = floor(200/0.5)=400
      // cap = min(1000,400) = 400 → 100 accepted, total = 200 - 50 = 150
      expect: () => [
        isA<CartState>()
            .having((s) => s.total, 'total', 150.0),
      ],
    );
  });
}
