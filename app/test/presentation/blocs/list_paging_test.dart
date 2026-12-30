import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:dukonpro/core/errors/exceptions.dart';
import 'package:dukonpro/domain/entities/customer.dart';
import 'package:dukonpro/domain/entities/expense.dart';
import 'package:dukonpro/domain/entities/investment.dart';
import 'package:dukonpro/domain/entities/product.dart';
import 'package:dukonpro/domain/entities/supplier.dart';
import 'package:dukonpro/domain/repositories/customer_repository.dart';
import 'package:dukonpro/domain/repositories/expense_repository.dart';
import 'package:dukonpro/domain/repositories/investment_repository.dart';
import 'package:dukonpro/domain/repositories/product_repository.dart';
import 'package:dukonpro/domain/repositories/supplier_repository.dart';
import 'package:dukonpro/presentation/blocs/customer/customer_list_bloc.dart';
import 'package:dukonpro/presentation/blocs/customer/customer_list_event.dart';
import 'package:dukonpro/presentation/blocs/customer/customer_list_state.dart';
import 'package:dukonpro/presentation/blocs/expense/expense_bloc.dart';
import 'package:dukonpro/presentation/blocs/expense/expense_event.dart';
import 'package:dukonpro/presentation/blocs/expense/expense_state.dart';
import 'package:dukonpro/presentation/blocs/investment/investment_bloc.dart';
import 'package:dukonpro/presentation/blocs/investment/investment_event.dart';
import 'package:dukonpro/presentation/blocs/investment/investment_state.dart';
import 'package:dukonpro/presentation/blocs/product/product_list_bloc.dart';
import 'package:dukonpro/presentation/blocs/product/product_list_event.dart';
import 'package:dukonpro/presentation/blocs/product/product_list_state.dart';
import 'package:dukonpro/presentation/blocs/supplier/supplier_list_bloc.dart';
import 'package:dukonpro/presentation/blocs/supplier/supplier_list_event.dart';
import 'package:dukonpro/presentation/blocs/supplier/supplier_list_state.dart';

class _Products extends Mock implements ProductRepository {}

class _Customers extends Mock implements CustomerRepository {}

class _Suppliers extends Mock implements SupplierRepository {}

class _Expenses extends Mock implements ExpenseRepository {}

class _Investments extends Mock implements InvestmentRepository {}

final _day = DateTime(2026, 6, 1);

Product _product(String id) => Product(
    id: id, storeId: 's', name: id, sellPrice: 10, createdAt: _day);
Customer _customer(String id) =>
    Customer(id: id, storeId: 's', name: id, createdAt: _day);
Supplier _supplier(String id) =>
    Supplier(id: id, storeId: 's', name: id);
Expense _expense(String id, {DateTime? date, double amount = 5}) => Expense(
    id: id,
    storeId: 's',
    category: 'OTHER',
    amount: amount,
    date: date ?? _day,
    createdAt: _day);
Investment _investment(String id) => Investment(
    id: id,
    storeId: 's',
    name: id,
    amount: 1,
    investorName: 'i',
    status: 'ACTIVE',
    startDate: _day,
    createdAt: _day);

Future<void> _settle() => Future<void>.delayed(const Duration(milliseconds: 1));

void main() {
  group('products', () {
    late _Products repository;
    late ProductListBloc bloc;

    setUp(() {
      repository = _Products();
      bloc = ProductListBloc(productRepository: repository);
      for (final page in [1, 2]) {
        when(() => repository.getProducts('s',
                page: page, search: 'a', stock: 'low'))
            .thenAnswer((_) async => (
                  // p2 moved to the second page meanwhile.
                  data: page == 1
                      ? [_product('p1'), _product('p2')]
                      : [_product('p2'), _product('p3')],
                  total: 3,
                  totalPages: 2,
                  summary: page == 1 ? (value: 30.0, cost: 12.0) : null,
                ));
      }
      bloc.add(const ProductListLoadRequested(
          storeId: 's', search: 'a', stock: 'low'));
    });

    tearDown(() => bloc.close());

    ProductListLoaded loaded() => bloc.state as ProductListLoaded;

    test('should append the next page of the same search and filter', () async {
      await _settle();
      expect(loaded().hasMore, isTrue);

      bloc.add(ProductListLoadMore());
      await _settle();

      expect(loaded().products.map((p) => p.id), ['p1', 'p2', 'p3']);
      expect(loaded().hasMore, isFalse);
      // Counted by the server over everything, and sent with the first page.
      expect(loaded().summary, (value: 30.0, cost: 12.0));
    });

    test('should keep the rows and offer another try when a page fails',
        () async {
      when(() => repository.getProducts('s',
          page: 2,
          search: 'a',
          stock: 'low')).thenThrow(const NetworkException('off'));
      await _settle();

      bloc.add(ProductListLoadMore());
      await _settle();

      expect(loaded().products, hasLength(2));
      expect(loaded().loadMoreFailed, isTrue);
    });

    test('should drop a page of the list that was replaced meanwhile',
        () async {
      final late = Completer<
          ({
            List<Product> data,
            int total,
            int totalPages,
            StockSummary? summary
          })>();
      when(() => repository.getProducts('s', page: 2, search: 'a', stock: 'low'))
          .thenAnswer((_) => late.future);
      when(() => repository.getProducts('s')).thenAnswer((_) async => (
            data: [_product('all')],
            total: 1,
            totalPages: 1,
            summary: null,
          ));
      await _settle();
      bloc.add(ProductListLoadMore());
      await _settle();
      bloc.add(const ProductListLoadRequested(storeId: 's'));
      await _settle();

      late.complete((
        data: [_product('p3')],
        total: 3,
        totalPages: 2,
        summary: null,
      ));
      await _settle();

      expect(loaded().products.map((p) => p.id), ['all']);
    });

    test('should ask for a page once however often the end is reached',
        () async {
      await _settle();
      bloc.add(ProductListLoadMore());
      bloc.add(ProductListLoadMore());
      await _settle();

      verify(() =>
              repository.getProducts('s', page: 2, search: 'a', stock: 'low'))
          .called(1);
    });
  });

  test('should append the next page of customers and keep the filter',
      () async {
    final repository = _Customers();
    for (final page in [1, 2]) {
      when(() => repository.getCustomers('s', page: page, filter: 'debt'))
          .thenAnswer((_) async => (
                data: [_customer('c$page')],
                total: 2,
                totalPages: 2,
                totalDebt: 70.5,
              ));
    }
    final bloc = CustomerListBloc(customerRepository: repository);
    addTearDown(bloc.close);
    bloc.add(const CustomerListLoadRequested(storeId: 's', filter: 'debt'));
    await _settle();
    bloc.add(CustomerListLoadMore());
    await _settle();

    final state = bloc.state as CustomerListLoaded;
    expect(state.customers.map((c) => c.id), ['c1', 'c2']);
    expect(state.totalDebt, 70.5);
    expect(state.hasMore, isFalse);
  });

  group('suppliers', () {
    late _Suppliers repository;
    late SupplierListBloc bloc;

    setUp(() {
      repository = _Suppliers();
      bloc = SupplierListBloc(supplierRepository: repository);
      addTearDown(bloc.close);
    });

    test('should append the next page', () async {
      for (final page in [1, 2]) {
        when(() => repository.getSuppliers('s', page: page))
            .thenAnswer((_) async => (
                  data: [_supplier('s$page')],
                  total: 2,
                  totalPages: 2,
                  totalDebt: 252.5,
                ));
      }
      bloc.add(const SupplierListLoadRequested(storeId: 's'));
      await _settle();
      bloc.add(SupplierListLoadMore());
      await _settle();

      final state = bloc.state as SupplierListLoaded;
      expect(state.suppliers.map((s) => s.id), ['s1', 's2']);
      expect(state.totalDebt, 252.5);
    });

    test('should show the answer to the last search, not the slowest one',
        () async {
      final slow = Completer<
          ({
            List<Supplier> data,
            int total,
            int totalPages,
            double? totalDebt
          })>();
      when(() => repository.getSuppliers('s', search: 'a'))
          .thenAnswer((_) => slow.future);
      when(() => repository.getSuppliers('s', search: 'al'))
          .thenAnswer((_) async => (
                data: [_supplier('al')],
                total: 1,
                totalPages: 1,
                totalDebt: null,
              ));
      bloc.add(const SupplierListLoadRequested(storeId: 's', search: 'a'));
      bloc.add(const SupplierListLoadRequested(storeId: 's', search: 'al'));
      await _settle();
      slow.complete(
          (data: [_supplier('a')], total: 1, totalPages: 1, totalDebt: null));
      await _settle();

      expect((bloc.state as SupplierListLoaded).suppliers.single.id, 'al');
    });
  });

  group('expenses', () {
    late _Expenses repository;
    late ExpenseBloc bloc;

    setUp(() {
      repository = _Expenses();
      bloc = ExpenseBloc(expenseRepository: repository);
      addTearDown(bloc.close);
    });

    test('should append the next page of the same category', () async {
      for (final page in [1, 2]) {
        when(() => repository.getExpenses('s', page: page, category: 'RENT'))
            .thenAnswer((_) async => (
                  data: [_expense('e$page')],
                  total: 2,
                  totalPages: 2,
                  totalAmount: 253.75,
                ));
      }
      bloc.add(const ExpenseListRequested(storeId: 's', category: 'RENT'));
      await _settle();
      bloc.add(ExpenseLoadMore());
      await _settle();

      final state = bloc.state as ExpenseLoaded;
      expect(state.expenses.map((e) => e.id), ['e1', 'e2']);
      expect(state.totalAmount, 253.75);
      expect(state.hasMore, isFalse);
    });

    test('should ask for the sum of today when today does not fit on a page',
        () async {
      final now = DateTime.now();
      final midnight = DateTime(now.year, now.month, now.day);
      when(() => repository.getExpenses('s')).thenAnswer((_) async => (
            data: [_expense('e1', date: now), _expense('e2', date: now)],
            total: 40,
            totalPages: 2,
            totalAmount: 1000.0,
          ));
      when(() => repository.getExpenses('s', startDate: midnight, limit: 1))
          .thenAnswer((_) async => (
                data: [_expense('e1', date: now)],
                total: 30,
                totalPages: 30,
                totalAmount: 150.0,
              ));
      bloc.add(const ExpenseListRequested(storeId: 's'));
      await _settle();

      expect((bloc.state as ExpenseLoaded).todayAmount, 150);
    });
  });

  test('should append the next page of investments', () async {
    final repository = _Investments();
    for (final page in [1, 2]) {
      when(() => repository.getInvestments('s', page: page, status: 'ACTIVE'))
          .thenAnswer((_) async => (
                data: [_investment('i$page')],
                total: 2,
                totalPages: 2,
              ));
    }
    final bloc = InvestmentBloc(investmentRepository: repository);
    addTearDown(bloc.close);
    bloc.add(const InvestmentListRequested(storeId: 's', status: 'ACTIVE'));
    await _settle();
    bloc.add(InvestmentLoadMore());
    await _settle();

    final state = bloc.state as InvestmentLoaded;
    expect(state.investments.map((i) => i.id), ['i1', 'i2']);
    expect(state.hasMore, isFalse);
  });
}
