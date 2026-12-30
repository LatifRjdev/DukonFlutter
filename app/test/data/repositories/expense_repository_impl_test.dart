import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:dukonpro/core/errors/exceptions.dart';
import 'package:dukonpro/core/network/network_info.dart';
import 'package:dukonpro/data/datasources/remote/expense_remote_datasource.dart';
import 'package:dukonpro/data/repositories/expense_repository_impl.dart';
import 'package:dukonpro/data/sync/sync_queue.dart';
import 'package:dukonpro/domain/entities/expense.dart';

class _MockExpenseRemoteDatasource extends Mock
    implements ExpenseRemoteDatasource {}

class _MockNetworkInfo extends Mock implements NetworkInfo {}

class _MockSyncQueue extends Mock implements SyncQueue {}

void main() {
  late ExpenseRepositoryImpl repo;
  late _MockExpenseRemoteDatasource remote;
  late _MockNetworkInfo network;
  late _MockSyncQueue queue;

  final expense = Expense(
    id: 'exp-1',
    storeId: 'store-1',
    category: 'RENT',
    amount: 500,
    date: DateTime(2026, 1, 1),
    createdAt: DateTime(2026, 1, 1),
  );

  setUp(() {
    remote = _MockExpenseRemoteDatasource();
    network = _MockNetworkInfo();
    queue = _MockSyncQueue();
    when(() => network.isConnected).thenAnswer((_) async => true);
    when(() => queue.enqueue(
          entityType: any(named: 'entityType'),
          entityId: any(named: 'entityId'),
          operation: any(named: 'operation'),
          payload: any(named: 'payload'),
        )).thenAnswer((_) async {});
    repo = ExpenseRepositoryImpl(
      remoteDatasource: remote,
      networkInfo: network,
      syncQueue: queue,
    );
  });

  group('ExpenseRepositoryImpl.getExpenses', () {
    test('delegates to remote datasource and returns its result', () async {
      when(() => remote.getExpenses(
            any(),
            page: any(named: 'page'),
            limit: any(named: 'limit'),
            category: any(named: 'category'),
            startDate: any(named: 'startDate'),
            endDate: any(named: 'endDate'),
            search: any(named: 'search'),
          )).thenAnswer((_) async => (data: [expense], total: 1, totalPages: 1, totalAmount: null));

      final result = await repo.getExpenses('store-1');

      expect(result.data, [expense]);
      expect(result.total, 1);
      expect(result.totalPages, 1);
    });

    test('passes all filter params through unchanged', () async {
      when(() => remote.getExpenses(
            any(),
            page: any(named: 'page'),
            limit: any(named: 'limit'),
            category: any(named: 'category'),
            startDate: any(named: 'startDate'),
            endDate: any(named: 'endDate'),
            search: any(named: 'search'),
          )).thenAnswer((_) async => (data: <Expense>[], total: 0, totalPages: 0, totalAmount: null));
      final start = DateTime(2026, 1, 1);
      final end = DateTime(2026, 1, 31);

      await repo.getExpenses(
        'store-9',
        page: 2,
        limit: 10,
        category: 'RENT',
        startDate: start,
        endDate: end,
        search: 'office',
      );

      verify(() => remote.getExpenses(
            'store-9',
            page: 2,
            limit: 10,
            category: 'RENT',
            startDate: start,
            endDate: end,
            search: 'office',
          )).called(1);
    });

    test('propagates NetworkException from the remote datasource', () async {
      when(() => remote.getExpenses(
            any(),
            page: any(named: 'page'),
            limit: any(named: 'limit'),
            category: any(named: 'category'),
            startDate: any(named: 'startDate'),
            endDate: any(named: 'endDate'),
            search: any(named: 'search'),
          )).thenThrow(const NetworkException());

      expect(
        () => repo.getExpenses('store-1'),
        throwsA(isA<NetworkException>()),
      );
    });

    test('propagates ServerException from the remote datasource', () async {
      when(() => remote.getExpenses(
            any(),
            page: any(named: 'page'),
            limit: any(named: 'limit'),
            category: any(named: 'category'),
            startDate: any(named: 'startDate'),
            endDate: any(named: 'endDate'),
            search: any(named: 'search'),
          )).thenThrow(const ServerException('boom', statusCode: 500));

      expect(
        () => repo.getExpenses('store-1'),
        throwsA(isA<ServerException>()),
      );
    });
  });

  group('ExpenseRepositoryImpl.getExpense', () {
    test('delegates to remote datasource', () async {
      when(() => remote.getExpense(any(), any()))
          .thenAnswer((_) async => expense);

      final result = await repo.getExpense('store-1', 'exp-1');

      expect(result, expense);
      verify(() => remote.getExpense('store-1', 'exp-1')).called(1);
    });

    test('propagates ServerException on 404', () async {
      when(() => remote.getExpense(any(), any()))
          .thenThrow(const ServerException('not found', statusCode: 404));

      expect(
        () => repo.getExpense('store-1', 'missing'),
        throwsA(isA<ServerException>()),
      );
    });
  });

  group('ExpenseRepositoryImpl.createExpense', () {
    test('delegates data through to remote datasource', () async {
      final data = {'category': 'RENT', 'amount': 500};
      when(() => remote.createExpense(any(), any()))
          .thenAnswer((_) async => expense);

      final result = await repo.createExpense('store-1', data);

      expect(result, expense);
      final sent = verify(() => remote.createExpense('store-1', captureAny()))
          .captured
          .single as Map<String, dynamic>;
      expect(sent, containsPair('category', 'RENT'));
      expect(sent, containsPair('amount', 500));
      expect(sent['localId'], isNotEmpty);
    });

    test('should keep the expense for later when there is no connection',
        () async {
      when(() => network.isConnected).thenAnswer((_) async => false);

      final result = await repo.createExpense('store-1', {
        'category': 'RENT',
        'amount': 500,
        'description': 'Аренда',
        'date': '2026-12-29T10:00:00.000Z',
      });

      expect(result.id, startsWith('temp_'));
      expect(result.amount, 500);
      expect(result.description, 'Аренда');
      expect(result.date, DateTime.utc(2026, 12, 29, 10).toLocal());
      verifyNever(() => remote.createExpense(any(), any()));
      final queued = verify(() => queue.enqueue(
            entityType: 'expense',
            entityId: 'store-1:${result.id}',
            operation: 'CREATE',
            payload: captureAny(named: 'payload'),
          )).captured.single as Map<String, dynamic>;
      expect(queued['amount'], 500);
      expect(queued['localId'], isNotEmpty);
    });

    test('should send the same localId again when the reply was lost',
        () async {
      when(() => remote.createExpense(any(), any()))
          .thenThrow(const NetworkException());

      await repo.createExpense('store-1', {'category': 'RENT', 'amount': 500});

      final sent = verify(() => remote.createExpense('store-1', captureAny()))
          .captured
          .single as Map<String, dynamic>;
      final queued = verify(() => queue.enqueue(
            entityType: 'expense',
            entityId: any(named: 'entityId'),
            operation: 'CREATE',
            payload: captureAny(named: 'payload'),
          )).captured.single as Map<String, dynamic>;
      expect(queued['localId'], sent['localId']);
    });

    test('propagates ServerException from the remote datasource', () async {
      when(() => remote.createExpense(any(), any()))
          .thenThrow(const ServerException('invalid', statusCode: 400));

      expect(
        () => repo.createExpense('store-1', {'amount': -1}),
        throwsA(isA<ServerException>()),
      );
    });
  });

  group('ExpenseRepositoryImpl.updateExpense', () {
    test('delegates data through to remote datasource', () async {
      final data = {'amount': 600};
      when(() => remote.updateExpense(any(), any(), any()))
          .thenAnswer((_) async => expense);

      final result = await repo.updateExpense('store-1', 'exp-1', data);

      expect(result, expense);
      verify(() => remote.updateExpense('store-1', 'exp-1', data)).called(1);
    });

    test('propagates UnauthorizedException from the remote datasource',
        () async {
      when(() => remote.updateExpense(any(), any(), any()))
          .thenThrow(const UnauthorizedException());

      expect(
        () => repo.updateExpense('store-1', 'exp-1', {'amount': 1}),
        throwsA(isA<UnauthorizedException>()),
      );
    });
  });

  group('ExpenseRepositoryImpl.deleteExpense', () {
    test('delegates to remote datasource', () async {
      when(() => remote.deleteExpense(any(), any()))
          .thenAnswer((_) async {});

      await repo.deleteExpense('store-1', 'exp-1');

      verify(() => remote.deleteExpense('store-1', 'exp-1')).called(1);
    });

    test('propagates ServerException from the remote datasource', () async {
      when(() => remote.deleteExpense(any(), any()))
          .thenThrow(const ServerException('boom', statusCode: 500));

      expect(
        () => repo.deleteExpense('store-1', 'exp-1'),
        throwsA(isA<ServerException>()),
      );
    });
  });
}
