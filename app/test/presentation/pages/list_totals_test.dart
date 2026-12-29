import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:dukonpro/core/utils/money.dart';
import 'package:dukonpro/domain/entities/customer.dart';
import 'package:dukonpro/domain/entities/expense.dart';
import 'package:dukonpro/domain/entities/product.dart';
import 'package:dukonpro/domain/entities/supplier.dart';
import 'package:dukonpro/domain/repositories/customer_repository.dart';
import 'package:dukonpro/domain/repositories/expense_repository.dart';
import 'package:dukonpro/domain/repositories/product_repository.dart';
import 'package:dukonpro/domain/repositories/supplier_repository.dart';
import 'package:dukonpro/presentation/blocs/category/category_bloc.dart';
import 'package:dukonpro/presentation/blocs/category/category_event.dart';
import 'package:dukonpro/presentation/blocs/category/category_state.dart';
import 'package:dukonpro/presentation/blocs/customer/customer_list_bloc.dart';
import 'package:dukonpro/presentation/blocs/expense/expense_bloc.dart';
import 'package:dukonpro/presentation/blocs/product/product_list_bloc.dart';
import 'package:dukonpro/presentation/blocs/product/product_list_event.dart';
import 'package:dukonpro/presentation/blocs/store/store_bloc.dart';
import 'package:dukonpro/presentation/blocs/supplier/supplier_list_bloc.dart';
import 'package:dukonpro/presentation/pages/customer/customer_list_page.dart';
import 'package:dukonpro/presentation/pages/finance/expense_list_page.dart';
import 'package:dukonpro/presentation/pages/product/product_list_page.dart';
import 'package:dukonpro/presentation/pages/supplier/supplier_list_page.dart';

import '../../fixtures/mock_blocs.dart';
import '../../helpers/golden_pump_helper.dart';

class _Categories extends MockBloc<CategoryEvent, CategoryState>
    implements CategoryBloc {}

class _Products extends Mock implements ProductRepository {}

class _Customers extends Mock implements CustomerRepository {}

class _Suppliers extends Mock implements SupplierRepository {}

class _Expenses extends Mock implements ExpenseRepository {}

const _store = 'test-store-id';
final _day = DateTime(2026, 6, 1);

Product _product(String name) => Product(
      id: name,
      storeId: _store,
      name: name,
      sellPrice: 10,
      costPrice: 4,
      quantity: 1,
      createdAt: _day,
    );

/// Lists longer than the page of 20 the app loads at first.
void main() {
  late MockStoreBloc storeBloc;

  setUp(() {
    storeBloc = MockStoreBloc();
    when(() => storeBloc.state).thenReturn(fakeStoreLoaded());
  });

  Future<void> open(
    WidgetTester tester,
    Widget page,
    List<BlocProvider> blocs,
  ) async {
    await pumpPageWithTheme(
      tester,
      page,
      brightness: Brightness.light,
      wrap: (child) => MultiBlocProvider(
        providers: [
          BlocProvider<StoreBloc>.value(value: storeBloc),
          ...blocs,
        ],
        child: child,
      ),
    );
    await tester.pumpAndSettle();
  }

  group('ProductListPage', () {
    late _Products repository;
    late ProductListBloc bloc;
    late List<BlocProvider> blocs;

    // Not in setUp: a bloc made there runs outside the test's clock.
    void makeBlocs() {
      bloc = ProductListBloc(productRepository: repository);
      addTearDown(bloc.close);
      final categories = _Categories();
      when(() => categories.state).thenReturn(CategoryInitial());
      blocs = [
        BlocProvider<CategoryBloc>.value(value: categories),
        BlocProvider<ProductListBloc>.value(value: bloc),
      ];
    }

    void answer({String? search, String? stock, required List<String> names}) {
      when(() => repository.getProducts(_store,
              page: any(named: 'page'), search: search, stock: stock))
          .thenAnswer((call) async {
        final page = call.namedArguments[#page] as int;
        return (
          data: names.skip((page - 1) * 20).take(20).map(_product).toList(),
          total: names.length,
          totalPages: (names.length / 20).ceil(),
          summary: page == 1 ? (value: 5686.5, cost: 3000.25) : null,
        );
      });
    }

    setUp(() {
      repository = _Products();
      answer(names: [for (var i = 1; i <= 45; i++) 'Товар $i']);
    });

    testWidgets('should total the whole catalogue, not the first page',
        (tester) async {
      makeBlocs();
      await open(tester, const ProductListPage(), blocs);

      expect(find.text('${formatMoney(5686.50)} TJS'), findsOneWidget);
      expect(find.text('${formatMoney(3000.25)} TJS'), findsOneWidget);
    });

    testWidgets('should reach the last product by scrolling', (tester) async {
      makeBlocs();
      await open(tester, const ProductListPage(), blocs);

      await tester.scrollUntilVisible(find.text('Товар 45'), 400,
          scrollable: find.byType(Scrollable).last, maxScrolls: 100);

      expect(find.text('Товар 45'), findsOneWidget);
    });

    testWidgets('should let the server filter by stock, and search within it',
        (tester) async {
      makeBlocs();
      answer(stock: 'out', names: ['Нет такого']);
      answer(stock: 'out', search: 'соль', names: ['Соль']);
      await open(tester, const ProductListPage(), blocs);

      await tester.ensureVisible(find.text('Нет в наличии'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Нет в наличии'));
      await tester.pumpAndSettle();
      expect(find.text('Нет такого'), findsOneWidget);
      expect(find.text('Товар 1'), findsNothing);

      await tester.enterText(find.byType(TextField), 'соль');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.text('Соль'), findsOneWidget);
    });

    testWidgets('should show its own list again after the till searched',
        (tester) async {
      makeBlocs();
      answer(search: 'чай', names: ['Чай']);
      await open(tester, const ProductListPage(isActive: false), blocs);
      bloc.add(const ProductListSearchChanged('чай', immediate: true));
      await tester.pumpAndSettle();
      expect(find.text('Чай'), findsOneWidget);

      await open(tester, const ProductListPage(isActive: true), blocs);

      expect(find.text('Товар 1'), findsOneWidget);
      expect(find.text('Чай'), findsNothing);
    });
  });

  testWidgets('CustomerListPage should count and filter on the server',
      (tester) async {
    final repository = _Customers();
    for (final filter in [null, 'debt']) {
      when(() => repository.getCustomers(_store,
              page: any(named: 'page'), filter: filter))
          .thenAnswer((call) async => (
                data: [
                  for (var i = 0; i < 20; i++)
                    Customer(
                        id: '${call.namedArguments[#page]}-$i',
                        storeId: _store,
                        name: '${filter ?? 'Клиент'} $i',
                        debt: 1),
                ],
                total: filter == null ? 28 : 25,
                totalPages: 2,
                totalDebt: 62.5,
              ));
    }
    final bloc = CustomerListBloc(customerRepository: repository);
    addTearDown(bloc.close);
    await open(tester, const CustomerListPage(),
        [BlocProvider<CustomerListBloc>.value(value: bloc)]);
    expect(find.textContaining('28'), findsOneWidget);
    expect(find.textContaining('${formatMoney(62.50)} TJS'), findsOneWidget);

    await tester.tap(find.text('С долгом'));
    await tester.pumpAndSettle();

    expect(find.text('debt 0'), findsOneWidget);
    expect(find.textContaining('25'), findsOneWidget);
  });

  testWidgets('SupplierListPage should total the debt to every supplier',
      (tester) async {
    final repository = _Suppliers();
    when(() => repository.getSuppliers(_store, page: any(named: 'page')))
        .thenAnswer((_) async => (
              data: [
                const Supplier(
                    id: 's', storeId: _store, name: 'Базар', debt: 10.1),
              ],
              total: 25,
              totalPages: 2,
              totalDebt: 252.5,
            ));
    final bloc = SupplierListBloc(supplierRepository: repository);
    addTearDown(bloc.close);
    await open(tester, const SupplierListPage(),
        [BlocProvider<SupplierListBloc>.value(value: bloc)]);

    expect(find.text('${formatMoney(252.50)} TJS'), findsOneWidget);
  });

  testWidgets('ExpenseListPage should total every expense', (tester) async {
    final repository = _Expenses();
    when(() => repository.getExpenses(_store, page: any(named: 'page')))
        .thenAnswer((call) async => (
              data: [
                Expense(
                  id: 'e${call.namedArguments[#page]}',
                  storeId: _store,
                  category: 'OTHER',
                  amount: 10,
                  date: _day,
                  createdAt: _day,
                ),
              ],
              total: 2,
              totalPages: 2,
              totalAmount: 253.75,
            ));
    final bloc = ExpenseBloc(expenseRepository: repository);
    addTearDown(bloc.close);
    await open(tester, const ExpenseListPage(storeId: _store),
        [BlocProvider<ExpenseBloc>.value(value: bloc)]);

    expect(find.text('-${formatMoney(253.75)} TJS'), findsOneWidget);
    expect((bloc.state as dynamic).expenses, hasLength(2));
  });
}
