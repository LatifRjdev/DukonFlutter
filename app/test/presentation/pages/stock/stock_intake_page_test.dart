// Regression coverage for #24: navigating to stock-intake from a product's
// detail page passes the product via GoRouterState.extra. StockIntakePage
// previously ignored it, always starting at the search step even when the
// caller already knew which product to receive stock for.
import 'package:bloc_test/bloc_test.dart';
import 'package:dukonpro/domain/entities/product.dart';
import 'package:dukonpro/domain/repositories/product_repository.dart';
import 'package:dukonpro/domain/repositories/stock_repository.dart';
import 'package:dukonpro/presentation/blocs/product/product_list_bloc.dart';
import 'package:dukonpro/presentation/blocs/product/product_list_event.dart';
import 'package:dukonpro/presentation/blocs/product/product_list_state.dart';
import 'package:dukonpro/presentation/blocs/stock/stock_intake_bloc.dart';
import 'package:dukonpro/presentation/blocs/stock/stock_intake_event.dart';
import 'package:dukonpro/presentation/blocs/stock/stock_intake_state.dart';
import 'package:dukonpro/presentation/blocs/store/store_bloc.dart';
import 'package:dukonpro/domain/entities/stock_movement.dart';
import 'package:dukonpro/domain/entities/supplier.dart';
import 'package:dukonpro/presentation/blocs/supplier/supplier_list_bloc.dart';
import 'package:dukonpro/presentation/blocs/supplier/supplier_list_event.dart';
import 'package:dukonpro/presentation/blocs/supplier/supplier_list_state.dart';
import 'package:dukonpro/presentation/pages/stock/stock_intake_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../fixtures/mock_blocs.dart';
import '../../../helpers/golden_pump_helper.dart';

class MockStockIntakeBloc extends MockBloc<StockIntakeEvent, StockIntakeState>
    implements StockIntakeBloc {}

class MockProductListBloc extends MockBloc<ProductListEvent, ProductListState>
    implements ProductListBloc {}

class MockSupplierListBloc
    extends MockBloc<SupplierListEvent, SupplierListState>
    implements SupplierListBloc {}

const _supplier = Supplier(id: 'sup-1', storeId: 'store-1', name: 'Базар');

class _Stock extends Mock implements StockRepository {}

class _Products extends Mock implements ProductRepository {}

class _Movement extends Fake implements StockMovement {}

void main() {
  Product mkProduct({
    String id = 'prod-1',
    String unit = 'PCS',
    double quantity = 4,
  }) =>
      Product(
        id: id,
        storeId: 'store-1',
        name: 'Preselected Product',
        costPrice: 7.5,
        sellPrice: 15,
        quantity: quantity,
        unit: unit,
        createdAt: DateTime.utc(2026, 1, 1),
      );

  setUpAll(() {
    registerFallbackValue(StockIntakeReset());
    registerFallbackValue(<String, dynamic>{});
  });

  late MockStoreBloc storeBloc;
  late MockStockIntakeBloc stockBloc;
  late MockProductListBloc productListBloc;
  late MockSupplierListBloc supplierListBloc;

  setUp(() {
    supplierListBloc = MockSupplierListBloc();
    when(() => supplierListBloc.state).thenReturn(const SupplierListLoaded(
      suppliers: [_supplier],
      total: 1,
      totalPages: 1,
      currentPage: 1,
    ));
    storeBloc = MockStoreBloc();
    stockBloc = MockStockIntakeBloc();
    productListBloc = MockProductListBloc();

    when(() => storeBloc.state).thenReturn(fakeStoreLoaded());
    when(() => productListBloc.state).thenReturn(ProductListInitial());
  });

  Widget wrapWithBlocs(Widget child) => MultiBlocProvider(
        providers: [
          BlocProvider<StoreBloc>.value(value: storeBloc),
          BlocProvider<StockIntakeBloc>.value(value: stockBloc),
          BlocProvider<ProductListBloc>.value(value: productListBloc),
          BlocProvider<SupplierListBloc>.value(value: supplierListBloc),
        ],
        child: child,
      );

  group('StockIntakePage product preselection (#24)', () {
    testWidgets(
        'dispatches StockIntakeSelectProduct on init when a product is '
        'passed via the constructor', (tester) async {
      final product = mkProduct();
      when(() => stockBloc.state).thenReturn(const StockIntakeState());

      await pumpPageWithTheme(
        tester,
        StockIntakePage(product: product),
        brightness: Brightness.light,
        wrap: wrapWithBlocs,
      );

      final captured = verify(() => stockBloc.add(captureAny(
            that: isA<StockIntakeSelectProduct>(),
          ))).captured;
      expect(captured, hasLength(1));
      final event = captured.single as StockIntakeSelectProduct;
      expect(event.product.id, product.id);
    });

    testWidgets(
        'renders the intake form immediately (skipping search) when the '
        'bloc already holds the preselected product', (tester) async {
      final product = mkProduct();
      when(() => stockBloc.state).thenReturn(
        StockIntakeState(selectedProduct: product, unitCost: product.costPrice ?? 0),
      );

      await pumpPageWithTheme(
        tester,
        StockIntakePage(product: product),
        brightness: Brightness.light,
        wrap: wrapWithBlocs,
      );

      // Intake form is visible for the preselected product...
      expect(find.text(product.name), findsOneWidget);
      expect(find.text('Количество'), findsOneWidget);
      // ...and the search-first empty state never shows.
      expect(find.text('Найдите товар для оформления прихода'), findsNothing);

      // The unit-cost field is pre-filled from the passed-in product, same
      // as when a product is picked via search (see _buildProductItem).
      final unitCostField = tester.widget<TextField>(find.byWidgetPredicate(
        (w) => w is TextField && w.decoration?.hintText == 'Введите себестоимость',
      ));
      expect(unitCostField.controller?.text, product.costPrice.toString());
    });

    testWidgets(
        'does not dispatch StockIntakeSelectProduct and stays on the search '
        'step when no product is passed (e.g. from the supplier screen)',
        (tester) async {
      when(() => stockBloc.state).thenReturn(const StockIntakeState());

      await pumpPageWithTheme(
        tester,
        const StockIntakePage(),
        brightness: Brightness.light,
        wrap: wrapWithBlocs,
      );

      verifyNever(() => stockBloc.add(any(that: isA<StockIntakeSelectProduct>())));
      expect(find.text('Найдите товар для оформления прихода'), findsOneWidget);
    });

    group('with a real bloc', () {
      late _Stock stock;

      late _Products products;

      Future<void> open(
        WidgetTester tester, {
        StockIntakeBloc? bloc,
        Supplier? supplier,
        Product? product,
      }) async {
        stock = _Stock();
        products = _Products();
        final intake = bloc ??
            StockIntakeBloc(
              stockRepository: stock,
              productRepository: products,
            );
        await pumpPageWithTheme(
          tester,
          StockIntakePage(
              product: product ?? mkProduct(), supplier: supplier),
          brightness: Brightness.light,
          wrap: (child) => MultiBlocProvider(
            providers: [
              BlocProvider<StoreBloc>.value(value: storeBloc),
              BlocProvider<StockIntakeBloc>.value(value: intake),
              BlocProvider<ProductListBloc>.value(value: productListBloc),
              BlocProvider<SupplierListBloc>.value(value: supplierListBloc),
            ],
            child: child,
          ),
        );
      }

      testWidgets('should not carry over an intake that was abandoned',
          (tester) async {
        final bloc = StockIntakeBloc(
          stockRepository: _Stock(),
          productRepository: _Products(),
        )
          ..add(StockIntakeSelectProduct(mkProduct(id: 'other')))
          ..add(const StockIntakeSetQuantity(24));

        await open(tester, bloc: bloc);

        expect(bloc.state.selectedProduct?.id, 'prod-1');
        expect(bloc.state.quantity, 0);
      });

      testWidgets('should record who the goods came from', (tester) async {
        await open(tester, supplier: _supplier);
        when(() => stock.createStockMovement(any(), any(), any()))
            .thenThrow(Exception('stop here'));
        expect(find.text('Базар'), findsOneWidget);

        await tester.enterText(find.byType(TextField).at(1), '5');
        await tester.pump();
        await tester.ensureVisible(find.text('Сохранить'));
        await tester.tap(find.text('Сохранить'));
        await tester.pump();

        final sent = verify(
                () => stock.createStockMovement(any(), any(), captureAny()))
            .captured
            .single as Map<String, dynamic>;
        expect(sent['supplierId'], 'sup-1');
        await tester.pumpAndSettle();
      });

      testWidgets('should pass the new stock on to the list behind',
          (tester) async {
        await open(tester);
        final received = Product(
          id: 'prod-1',
          storeId: 'store-1',
          name: 'Чай',
          sellPrice: 15,
          quantity: 9,
          createdAt: DateTime.utc(2026),
        );
        when(() => stock.createStockMovement(any(), any(), any()))
            .thenAnswer((_) async => _Movement());
        when(() => products.getProduct(any(), 'prod-1'))
            .thenAnswer((_) async => received);

        await tester.enterText(find.byType(TextField).at(1), '5');
        await tester.pump();
        await tester.ensureVisible(find.text('Сохранить'));
        await tester.tap(find.text('Сохранить'));
        await tester.pumpAndSettle();

        verify(() => productListBloc.add(ProductListItemChanged(received)))
            .called(1);
      });

      testWidgets('should receive ten and a half kilograms', (tester) async {
        await open(tester, product: mkProduct(unit: 'KG', quantity: 4.25));
        when(() => stock.createStockMovement(any(), any(), any()))
            .thenThrow(Exception('stop here'));
        expect(find.text('Остаток: 4,25 кг'), findsOneWidget);

        final field = find.byType(TextField).at(1);
        await tester.enterText(field, '1,2345');
        await tester.pump();
        expect(
            find.text('Не больше трёх знаков после запятой'), findsOneWidget);
        await tester.enterText(field, '10,5');
        await tester.pump();
        expect(find.text('Не больше трёх знаков после запятой'), findsNothing);
        await tester.ensureVisible(find.text('Сохранить'));
        await tester.tap(find.text('Сохранить'));
        await tester.pump();

        final sent = verify(
                () => stock.createStockMovement(any(), any(), captureAny()))
            .captured
            .single as Map<String, dynamic>;
        expect(sent['quantity'], 10.5);
        await tester.pumpAndSettle();
      });

      testWidgets('should refuse half of a piece', (tester) async {
        await open(tester);

        await tester.enterText(find.byType(TextField).at(1), '10,5');
        await tester.pump();

        expect(find.text('Только целое число'), findsOneWidget);
        await tester.tap(find.text('Сохранить'));
        verifyNever(() => stock.createStockMovement(any(), any(), any()));
      });
    });
  });
}
