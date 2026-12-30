import 'package:uuid/uuid.dart';
import '../../core/errors/exceptions.dart';
import '../../core/network/network_info.dart';
import '../../domain/entities/expense.dart';
import '../../domain/repositories/expense_repository.dart';
import '../datasources/remote/expense_remote_datasource.dart';
import '../sync/sync_queue.dart';

class ExpenseRepositoryImpl implements ExpenseRepository {
  final ExpenseRemoteDatasource _remoteDatasource;
  final NetworkInfo _networkInfo;
  final SyncQueue _syncQueue;

  ExpenseRepositoryImpl({
    required ExpenseRemoteDatasource remoteDatasource,
    required NetworkInfo networkInfo,
    required SyncQueue syncQueue,
  })  : _remoteDatasource = remoteDatasource,
        _networkInfo = networkInfo,
        _syncQueue = syncQueue;

  @override
  Future<({List<Expense> data, int total, int totalPages, double? totalAmount})> getExpenses(
    String storeId, {
    int page = 1,
    int limit = 20,
    String? category,
    DateTime? startDate,
    DateTime? endDate,
    String? search,
  }) {
    return _remoteDatasource.getExpenses(
      storeId,
      page: page,
      limit: limit,
      category: category,
      startDate: startDate,
      endDate: endDate,
      search: search,
    );
  }

  @override
  Future<Expense> getExpense(String storeId, String id) {
    return _remoteDatasource.getExpense(storeId, id);
  }

  @override
  Future<Expense> createExpense(
      String storeId, Map<String, dynamic> data) async {
    // The server answers a repeated localId with the expense it already has.
    final payload = {...data, 'localId': data['localId'] ?? const Uuid().v4()};

    try {
      if (await _networkInfo.isConnected) {
        return await _remoteDatasource.createExpense(storeId, payload);
      }
    } on NetworkException {
      // Kept for later, as below.
    }

    final now = DateTime.now();
    final date = payload['date'] as String?;
    final expense = Expense(
      id: 'temp_${now.millisecondsSinceEpoch}',
      storeId: storeId,
      category: payload['category'] as String,
      amount: (payload['amount'] as num).toDouble(),
      description: payload['description'] as String?,
      notes: payload['notes'] as String?,
      date: date == null ? now : DateTime.parse(date).toLocal(),
      createdAt: now,
    );
    await _syncQueue.enqueue(
      entityType: 'expense',
      entityId: '$storeId:${expense.id}',
      operation: 'CREATE',
      payload: payload,
    );
    return expense;
  }

  @override
  Future<Expense> updateExpense(String storeId, String id, Map<String, dynamic> data) {
    return _remoteDatasource.updateExpense(storeId, id, data);
  }

  @override
  Future<void> deleteExpense(String storeId, String id) {
    return _remoteDatasource.deleteExpense(storeId, id);
  }
}
