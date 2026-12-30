import 'package:bloc_test/bloc_test.dart';
import 'package:dukonpro/core/errors/exceptions.dart';
import 'package:dukonpro/domain/entities/zakat_calculation.dart';
import 'package:dukonpro/domain/entities/zakat_payment.dart';
import 'package:dukonpro/domain/repositories/zakat_repository.dart';
import 'package:dukonpro/presentation/blocs/store/store_bloc.dart';
import 'package:dukonpro/presentation/blocs/zakat/zakat_bloc.dart';
import 'package:dukonpro/presentation/pages/zakat/zakat_calculator_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../fixtures/mock_blocs.dart';
import '../../../helpers/golden_pump_helper.dart';

class _Zakat extends Mock implements ZakatRepository {}

void main() {
  late _Zakat zakat;

  setUp(() {
    zakat = _Zakat();
    when(() => zakat.calculate(any())).thenAnswer((_) async =>
        const ZakatCalculation(
          stockValue: 8000,
          receivables: 0,
          payables: 0,
          netAssets: 8000,
          nisabAmount: 1000,
          zakatDue: 200,
          isAboveNisab: true,
        ));
    when(() => zakat.getSettings(any())).thenAnswer((_) async => null);
  });

  Future<void> open(WidgetTester tester) async {
    final store = MockStoreBloc();
    whenListen(store, const Stream<Never>.empty(),
        initialState: fakeStoreLoaded());
    final bloc = ZakatBloc(zakatRepository: zakat);
    addTearDown(bloc.close);
    await pumpPageWithTheme(
      tester,
      const ZakatCalculatorPage(storeId: 'store-1'),
      brightness: Brightness.light,
      size: const Size(412, 1400),
      wrap: (child) => MultiBlocProvider(
        providers: [
          BlocProvider<StoreBloc>.value(value: store),
          BlocProvider<ZakatBloc>.value(value: bloc),
        ],
        child: child,
      ),
    );
  }

  final paid = find.text('Отметить как оплачено');

  testWidgets('should stay on screen when a payment fails, and retry as one',
      (tester) async {
    when(() => zakat.createPayment(any(), any()))
        .thenThrow(const NetworkException('timeout'));
    await open(tester);

    await tester.tap(paid);
    await tester.pumpAndSettle();
    expect(paid, findsOneWidget);

    when(() => zakat.createPayment(any(), any())).thenAnswer((_) async =>
        ZakatPayment(
          id: 'z',
          storeId: 'store-1',
          amount: 200,
          totalAssets: 8000,
          zakatDue: 200,
          breakdown: const {},
          paidAt: DateTime(2026),
          createdAt: DateTime(2026),
        ));
    await tester.tap(paid);
    await tester.pumpAndSettle();

    final sent = verify(() => zakat.createPayment('store-1', captureAny()))
        .captured
        .cast<Map<String, dynamic>>();
    expect(sent.first['amount'], 200);
    // The server refuses fields it does not know.
    expect(sent.first.keys,
        unorderedEquals(['amount', 'totalAssets', 'zakatDue', 'localId']));
    // The first try may have been recorded with only its answer lost.
    expect(sent.last['localId'], sent.first['localId']);
  });

  testWidgets('should offer to try again when the first load fails',
      (tester) async {
    when(() => zakat.calculate(any()))
        .thenThrow(const NetworkException('offline'));
    await open(tester);

    expect(find.text('Повторить'), findsOneWidget);
  });

  testWidgets('should show the cash that is part of the taxable amount',
      (tester) async {
    when(() => zakat.calculate(any())).thenAnswer((_) async =>
        const ZakatCalculation(
          stockValue: 1576.1,
          cashOnHand: 500,
          receivables: 16,
          payables: 0,
          netAssets: 2092.1,
          nisabAmount: 850,
          zakatDue: 52.3,
          isAboveNisab: true,
        ));
    await open(tester);

    expect(find.text('Наличные в кассе'), findsOneWidget);
    expect(find.text('500 TJS'), findsOneWidget);
    // The total of the assets, and what is taxed.
    expect(find.text('2\u00a0092,10 TJS'), findsNWidgets(2));
  });
}
