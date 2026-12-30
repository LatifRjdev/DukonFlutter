// Regression coverage for SPEC.md #12: a failed refund used to reset
// isRefunding and leave the cashier staring at a screen that gave no
// indication anything went wrong (no error, no pop, nothing). This exercises
// the fix: a failed refund now surfaces AppSnackbar.error(...) and leaves the
// RefundPage on screen, while a successful refund still shows the success
// snackbar and pops — proving the two paths are distinguishable.
import 'package:dukonpro/presentation/widgets/common/app_button.dart';
import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dukonpro/core/errors/app_message.dart';
import 'package:dukonpro/domain/entities/sale.dart';
import 'package:dukonpro/domain/entities/sale_item.dart';
import 'package:dukonpro/l10n/app_localizations.dart';
import 'package:dukonpro/presentation/blocs/product/product_list_bloc.dart';
import 'package:dukonpro/presentation/blocs/product/product_list_event.dart';
import 'package:dukonpro/presentation/blocs/product/product_list_state.dart';
import 'package:dukonpro/presentation/blocs/sales/sales_history_bloc.dart';
import 'package:dukonpro/presentation/blocs/sales/sales_history_event.dart';
import 'package:dukonpro/presentation/blocs/sales/sales_history_state.dart';
import 'package:dukonpro/presentation/blocs/store/store_bloc.dart';
import 'package:dukonpro/presentation/pages/sales/refund_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../../fixtures/mock_blocs.dart';

class MockSalesHistoryBloc extends MockBloc<SalesHistoryEvent, SalesHistoryState>
    implements SalesHistoryBloc {}

class MockProductListBloc extends MockBloc<ProductListEvent, ProductListState>
    implements ProductListBloc {}

Sale _fakeSale({String status = 'COMPLETED'}) => Sale(
      id: 'test-sale-id',
      storeId: 'test-store-id',
      receiptNo: '#0001',
      subtotal: 100.0,
      total: 100.0,
      paymentType: 'CASH',
      paidAmount: 100.0,
      status: status,
      createdAt: DateTime(2026, 1, 15, 10, 30),
    );

void main() {
  late MockStoreBloc storeBloc;
  late MockSalesHistoryBloc salesHistoryBloc;
  late MockProductListBloc productListBloc;
  late StreamController<SalesHistoryState> stateController;

  setUp(() {
    storeBloc = MockStoreBloc();
    salesHistoryBloc = MockSalesHistoryBloc();
    productListBloc = MockProductListBloc();
    stateController = StreamController<SalesHistoryState>.broadcast();
    when(() => storeBloc.state).thenReturn(fakeStoreLoaded());
  });

  tearDown(() async {
    await stateController.close();
    await salesHistoryBloc.close();
  });

  Future<void> pumpApp(WidgetTester tester, Sale sale) async {
    final router = GoRouter(
      initialLocation: '/sales',
      routes: [
        GoRoute(
          path: '/sales',
          builder: (context, state) => Scaffold(
            appBar: AppBar(title: const Text('Sales history')),
            body: Center(
              child: ElevatedButton(
                onPressed: () => context.push('/sales/refund'),
                child: const Text('Open refund'),
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/sales/refund',
          builder: (context, state) => MultiBlocProvider(
            providers: [
              BlocProvider<StoreBloc>.value(value: storeBloc),
              BlocProvider<SalesHistoryBloc>.value(value: salesHistoryBloc),
              BlocProvider<ProductListBloc>.value(value: productListBloc),
            ],
            child: RefundPage(sale: sale),
          ),
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('ru'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open refund'));
    await tester.pumpAndSettle();
    expect(find.byType(RefundPage), findsOneWidget);
  }

  testWidgets(
      'shows AppSnackbar.error and does NOT pop the screen when a refund '
      'fails (SPEC.md #12)', (tester) async {
    final sale = _fakeSale();
    final loaded = SalesHistoryLoaded(sales: [sale], total: 1, totalPages: 1);
    whenListen<SalesHistoryState>(
      salesHistoryBloc,
      stateController.stream,
      initialState: loaded,
    );

    await pumpApp(tester, sale);

    // Simulate the bloc's own isRefunding:true -> failure transition, as
    // _onRefundSale now does on a repository error.
    stateController.add(loaded.copyWith(isRefunding: true, clearRefundError: true));
    await tester.pump();
    stateController.add(loaded.copyWith(
      isRefunding: false,
      refundError: AppMessage.offline,
    ));
    await tester.pump();

    expect(find.text('Нет подключения к интернету'), findsOneWidget);
    // The failure path must NOT pop: RefundPage is still the visible screen.
    expect(find.byType(RefundPage), findsOneWidget);
    expect(find.text('Open refund'), findsNothing);
    verifyNever(() => productListBloc.add(const ProductListLoadRequested(storeId: 'test-store-id')));
  });

  testWidgets(
      'shows the success snackbar and pops the screen when a refund '
      'succeeds', (tester) async {
    final sale = _fakeSale();
    final loaded = SalesHistoryLoaded(sales: [sale], total: 1, totalPages: 1);
    whenListen<SalesHistoryState>(
      salesHistoryBloc,
      stateController.stream,
      initialState: loaded,
    );

    await pumpApp(tester, sale);

    final refundedSale = Sale(
      id: sale.id,
      storeId: sale.storeId,
      receiptNo: sale.receiptNo,
      subtotal: sale.subtotal,
      total: 0,
      paymentType: sale.paymentType,
      paidAmount: sale.paidAmount,
      status: 'RETURNED',
      createdAt: sale.createdAt,
    );

    stateController.add(loaded.copyWith(isRefunding: true, clearRefundError: true));
    await tester.pump();
    stateController.add(loaded.copyWith(
      sales: [refundedSale],
      isRefunding: false,
      clearRefundError: true,
    ));
    await tester.pumpAndSettle();

    final l10n = AppLocalizations.of(tester.element(find.text('Open refund')))!;
    expect(find.text(l10n.snackRefundSuccess), findsOneWidget);
    // The goods are back on the shelf, so the list behind is out of date.
    verify(() => productListBloc.add(const ProductListLoadRequested(storeId: 'test-store-id'))).called(1);
    // The success path pops back to the previous screen.
    expect(find.byType(RefundPage), findsNothing);
    expect(find.text('Open refund'), findsOneWidget);
  });

  Sale breadAndMilk({double breadReturned = 0, double refunded = 0}) => Sale(
        id: 'sale-1',
        storeId: 'test-store-id',
        receiptNo: 'R-000001',
        subtotal: 20,
        discount: 5,
        total: 15,
        refundedAmount: refunded,
        paymentType: 'CASH',
        paidAmount: 15,
        status: breadReturned > 0 ? 'PARTIALLY_RETURNED' : 'COMPLETED',
        createdAt: DateTime(2026, 1, 15, 10, 30),
        items: [
          SaleItem(
              id: 'bread', saleId: 'sale-1', productId: 'p1',
              productName: 'Bread', quantity: 3, unitPrice: 4, total: 12,
              refundedQuantity: breadReturned),
          const SaleItem(
              id: 'milk', saleId: 'sale-1', productId: 'p2',
              productName: 'Milk', quantity: 1, unitPrice: 8, total: 8),
        ],
      );

  Future<void> open(WidgetTester tester, Sale sale) async {
    whenListen<SalesHistoryState>(salesHistoryBloc, stateController.stream,
        initialState: SalesHistoryLoaded(sales: [sale], total: 1, totalPages: 1));
    await pumpApp(tester, sale);
  }

  testWidgets('should send the units chosen when part of a line is returned',
      (tester) async {
    registerFallbackValue(const SalesHistoryRefundSale(
        storeId: '', saleId: '', refundData: {}));
    await open(tester, breadAndMilk());
    await tester.tap(find.text('Bread'));
    await tester.pump();
    await tester.tap(find.byTooltip('Уменьшить количество'));
    await tester.pump();
    await tester.tap(find.byTooltip('Уменьшить количество'));
    await tester.pump();
    // One loaf of 4, less its share of the 5-off-20 discount.
    expect(find.textContaining('3,00'), findsOneWidget);

    await tester.tap(find.text('Оформить возврат'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Подтвердить'));
    await tester.pumpAndSettle();

    final event = verify(() => salesHistoryBloc.add(captureAny()))
        .captured
        .whereType<SalesHistoryRefundSale>()
        .single;
    // Exactly the keys RefundSaleDto accepts: the API refuses any other.
    expect(event.refundData, {
      'items': [
        {'saleItemId': 'bread', 'quantity': 1},
      ],
      'reason': '',
    });
  });

  testWidgets('should offer only what is left when some was already returned',
      (tester) async {
    await open(tester, breadAndMilk(breadReturned: 3, refunded: 9));
    expect(find.text('Bread'), findsNothing);
    await tester.tap(find.text('Milk'));
    await tester.pump();
    expect(find.text('6,00 TJS'), findsOneWidget);
  });

  testWidgets('should close when a second partial return leaves the status as is',
      (tester) async {
    final sale = breadAndMilk(breadReturned: 1, refunded: 3);
    final loaded = SalesHistoryLoaded(sales: [sale], total: 1, totalPages: 1);
    await open(tester, sale);
    stateController.add(loaded.copyWith(isRefunding: true));
    await tester.pump();
    stateController.add(loaded.copyWith(isRefunding: false));
    await tester.pumpAndSettle();
    expect(find.byType(RefundPage), findsNothing);
  });

  testWidgets('should leave room for the name next to a long weight',
      (tester) async {
    tester.view.physicalSize = const Size(320, 711);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const name = 'Рис лазер отборный дангаринский';
    final sale = Sale(
      id: 'sale-1',
      storeId: 'test-store-id',
      receiptNo: '#0002',
      subtotal: 1543.2,
      total: 1543.2,
      paymentType: 'CASH',
      paidAmount: 1543.2,
      createdAt: DateTime(2026, 12, 30),
      items: const [
        SaleItem(
          id: 'line-1',
          saleId: 'sale-1',
          productId: 'rice',
          productName: name,
          quantity: 123.456,
          unit: 'KG',
          unitPrice: 12.5,
          total: 1543.2,
        ),
      ],
    );
    whenListen<SalesHistoryState>(
      salesHistoryBloc,
      stateController.stream,
      initialState: SalesHistoryLoaded(sales: [sale], total: 1, totalPages: 1),
    );
    await pumpApp(tester, sale);
    await tester.tap(find.byType(Checkbox));
    await tester.pump();

    expect(tester.getSize(find.text(name)).width, greaterThan(150));
    expect(find.text('123,456 кг'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('should return part of what was weighed', (tester) async {
    registerFallbackValue(const SalesHistoryRefundSale(
        storeId: '', saleId: '', refundData: {}));
    final sale = Sale(
      id: 'sale-1',
      storeId: 'test-store-id',
      receiptNo: '#0002',
      subtotal: 18.75,
      total: 18.75,
      paymentType: 'CASH',
      paidAmount: 18.75,
      createdAt: DateTime(2026, 12, 30),
      items: const [
        SaleItem(
          id: 'line-1',
          saleId: 'sale-1',
          productId: 'rice',
          productName: 'Рис',
          quantity: 1.5,
          refundedQuantity: 0.6,
          unit: 'KG',
          unitPrice: 12.5,
          total: 18.75,
        ),
      ],
    );
    whenListen<SalesHistoryState>(
      salesHistoryBloc,
      stateController.stream,
      initialState: SalesHistoryLoaded(sales: [sale], total: 1, totalPages: 1),
    );
    await pumpApp(tester, sale);

    expect(find.textContaining('0,9 кг x '), findsOneWidget);
    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    // Less than one unit is left, and still not all of it has to go back.
    await tester.tap(find.text('0,9 кг'));
    await tester.pumpAndSettle();
    final field = find.descendant(
        of: find.byType(AlertDialog), matching: find.byType(TextField));
    await tester.enterText(field, '1');
    await tester.pump();
    expect(find.text('Не больше 0,9 кг'), findsOneWidget);
    await tester.enterText(field, '0,5');
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();
    expect(find.text('6,25 TJS'), findsOneWidget);

    await tester.tap(find.byType(AppButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Подтвердить'));
    await tester.pumpAndSettle();

    final event = verify(() => salesHistoryBloc.add(captureAny()))
        .captured
        .whereType<SalesHistoryRefundSale>()
        .single;
    expect(event.refundData['items'], [
      {'saleItemId': 'line-1', 'quantity': 0.5},
    ]);
  });
}
