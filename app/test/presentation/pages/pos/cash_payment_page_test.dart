import 'package:bloc_test/bloc_test.dart';
import 'package:dukonpro/l10n/app_localizations.dart';
import 'package:dukonpro/presentation/blocs/pos/cart_bloc.dart';
import 'package:dukonpro/presentation/blocs/pos/cart_event.dart';
import 'package:dukonpro/presentation/blocs/pos/cart_state.dart';
import 'package:dukonpro/presentation/blocs/pos/checkout_bloc.dart';
import 'package:dukonpro/presentation/blocs/pos/checkout_event.dart';
import 'package:dukonpro/presentation/blocs/pos/checkout_state.dart';
import 'package:dukonpro/presentation/blocs/store/store_bloc.dart';
import 'package:dukonpro/presentation/pages/pos/cash_payment_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../fixtures/mock_blocs.dart';

class MockCartBloc extends MockBloc<CartEvent, CartState> implements CartBloc {}

class MockCheckoutBloc extends MockBloc<CheckoutEvent, CheckoutState>
    implements CheckoutBloc {}

void main() {
  late MockCheckoutBloc checkoutBloc;

  Future<void> pump(WidgetTester tester) async {
    final storeBloc = MockStoreBloc();
    final cartBloc = MockCartBloc();
    checkoutBloc = MockCheckoutBloc();
    when(() => storeBloc.state).thenReturn(fakeStoreLoaded());
    when(() => cartBloc.state).thenReturn(const CartState(items: [
      CartItem(
        productId: 'p1',
        productName: 'Хлеб',
        unitPrice: 1.1,
        quantity: 3,
      ),
    ]));
    when(() => checkoutBloc.state).thenReturn(const CheckoutState());
    await tester.pumpWidget(MultiBlocProvider(
      providers: [
        BlocProvider<StoreBloc>.value(value: storeBloc),
        BlocProvider<CartBloc>.value(value: cartBloc),
        BlocProvider<CheckoutBloc>.value(value: checkoutBloc),
      ],
      child: const MaterialApp(
        locale: Locale('ru'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: CashPaymentPage(),
      ),
    ));
    await tester.pumpAndSettle();
  }

  double paid() => verify(() => checkoutBloc.add(captureAny()))
      .captured
      .whereType<CheckoutPaidAmountChanged>()
      .single
      .paidAmount;

  setUpAll(() => registerFallbackValue(const CheckoutPaidAmountChanged(0)));

  AppLocalizations l10n(WidgetTester tester) =>
      AppLocalizations.of(tester.element(find.byType(CashPaymentPage)))!;

  testWidgets('should show the cents of the total', (tester) async {
    await pump(tester);
    expect(find.text('3,30 TJS'), findsOneWidget);
  });

  testWidgets('should take the exact amount when the total has cents',
      (tester) async {
    await pump(tester);
    await tester.tap(find.text(l10n(tester).cashPaymentNoChangeButton));
    await tester.pump();
    await tester.tap(find.byType(ElevatedButton).last);
    expect(paid(), 3.3);
  });

  testWidgets('should keep the change in sight when the keyboard is open',
      (tester) async {
    // iPhone 17 Pro and its number pad.
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(402, 874);
    tester.view.padding = const FakeViewPadding(top: 62);
    tester.view.viewInsets = const FakeViewPadding(bottom: 317);
    addTearDown(tester.view.reset);
    await pump(tester);
    await tester.enterText(find.byType(TextFormField), '5');
    await tester.pumpAndSettle();

    final change = find.text('1,70 TJS');
    expect(change, findsOneWidget);
    expect(change.hitTestable(), findsOneWidget);
    expect(find.text(l10n(tester).change), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), '3');
    await tester.pumpAndSettle();
    expect(find.text(l10n(tester).cashPaymentInsufficientLabel), findsOneWidget);
    expect(find.text('0,30 TJS').hitTestable(), findsOneWidget);
  });

  testWidgets('should accept an amount typed with a comma', (tester) async {
    await pump(tester);
    await tester.enterText(find.byType(TextFormField), '3,50');
    await tester.pump();
    await tester.tap(find.byType(ElevatedButton).last);
    expect(paid(), 3.5);
  });
}
