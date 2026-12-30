import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:dukonpro/data/sync/sync_queue.dart';

/// Real SQLite in memory: what is lost here is a sale the cashier already took
/// money for, and a mocked database cannot lose anything.
void main() {
  late Database db;
  late SyncQueue queue;

  setUp(() async {
    sqfliteFfiInit();
    db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    await SyncQueue.createTable(db);
    queue = SyncQueue(database: db);
  });

  tearDown(() => db.close());

  Future<int> enqueueSale({String id = 'temp_1', double? amount}) async {
    await queue.enqueue(
      entityType: 'sale',
      entityId: 'store-1:$id',
      operation: 'CREATE',
      payload: {'paidAmount': 44},
      amount: amount,
      summary: 'Сахар × 2',
    );
    return (await queue.getPendingItems()).last.id!;
  }

  test('should keep a refused sale when the server rejects it', () async {
    final id = await enqueueSale(amount: 44);

    await queue.markProcessing(id);
    await queue.markRejected(id,
        statusCode: 400, error: 'Insufficient stock for Сахар. Available: 0');

    expect(await queue.getPendingItems(), isEmpty);
    expect(await queue.pendingCount(), 0);
    expect(await queue.failedCount(), 1);
    final failed = (await queue.getFailedItems()).single;
    expect(failed.entityId, 'store-1:temp_1');
    expect(jsonDecode(failed.payload!), {'paidAmount': 44});
    expect(failed.amount, 44);
    expect(failed.summary, 'Сахар × 2');
    expect(failed.lastStatusCode, 400);
    expect(failed.lastError, contains('Сахар'));
  });

  test('should keep a sale when every retry has failed', () async {
    final id = await enqueueSale();

    for (var i = 0; i < SyncQueue.maxRetries; i++) {
      expect(await queue.failedCount(), 0);
      await queue.markProcessing(id);
      await queue.markFailed(id, statusCode: 500, error: 'boom');
    }

    expect(await queue.getPendingItems(), isEmpty);
    expect((await queue.getFailedItems()).single.lastStatusCode, 500);
  });

  test('should send a refused sale again when it is retried', () async {
    final id = await enqueueSale();
    await queue.markRejected(id, statusCode: 400, error: 'x');

    await queue.retryFailed();

    final item = (await queue.getPendingItems()).single;
    expect(item.id, id);
    expect(item.retryCount, 0);
    expect(await queue.failedCount(), 0);
  });

  test('should remove a refused sale only when it is discarded', () async {
    final id = await enqueueSale();
    await enqueueSale(id: 'temp_2');
    await queue.markRejected(id, statusCode: 400, error: 'x');

    await queue.discard(id);

    expect(await queue.failedCount(), 0);
    expect((await queue.getPendingItems()).single.entityId, 'store-1:temp_2');
  });

  test('should not spend a retry when the network was lost', () async {
    final id = await enqueueSale();
    await queue.markProcessing(id);

    await queue.release(id);

    expect((await queue.getPendingItems()).single.retryCount, 0);
  });

  test('should pick up a sale that was being sent when the app was closed',
      () async {
    final id = await enqueueSale();
    await queue.markProcessing(id);
    expect(await queue.getPendingItems(), isEmpty);

    await queue.recoverInterrupted();

    expect((await queue.getPendingItems()).single.id, id);
  });

  test('should still create the customer when it is edited before syncing',
      () async {
    await queue.enqueue(
      entityType: 'customer',
      entityId: 'store-1:temp_1',
      operation: 'CREATE',
      payload: {'name': 'Али', 'phone': '+992900000000'},
    );
    await queue.enqueue(
      entityType: 'customer',
      entityId: 'store-1:temp_1',
      operation: 'UPDATE',
      payload: {'name': 'Алишер'},
    );

    final item = (await queue.getPendingItems()).single;
    expect(item.operation, 'CREATE');
    expect(jsonDecode(item.payload!),
        {'name': 'Алишер', 'phone': '+992900000000'});
  });

  test('should point waiting operations at the real id once it is known',
      () async {
    await queue.enqueue(
      entityType: 'sale',
      entityId: 'store-1:temp_9',
      operation: 'CREATE',
      payload: {
        'customerId': 'temp_1',
        'items': [
          {'productId': 'temp_12', 'quantity': 1},
        ],
      },
    );
    await queue.enqueue(
      entityType: 'customer',
      entityId: 'store-1:temp_1',
      operation: 'UPDATE',
      payload: {'name': 'Али'},
    );

    await queue.replaceTempId('temp_1', 'real-1');

    final items = await queue.getPendingItems();
    final sale = jsonDecode(items.first.payload!) as Map<String, dynamic>;
    expect(sale['customerId'], 'real-1');
    // temp_1 is a prefix of temp_12: a plain text replace would break it.
    expect((sale['items'] as List).single['productId'], 'temp_12');
    expect(items.first.entityId, 'store-1:temp_9');
    expect(items.last.entityId, 'store-1:real-1');
  });

  test('should keep the queue of the previous version when it is upgraded',
      () async {
    final old = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(singleInstance: false),
    );
    addTearDown(old.close);
    await old.execute('''
      CREATE TABLE sync_queue (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        entity_type TEXT NOT NULL,
        entity_id TEXT NOT NULL,
        operation TEXT NOT NULL,
        payload TEXT,
        retry_count INTEGER NOT NULL DEFAULT 0,
        status TEXT NOT NULL DEFAULT 'PENDING',
        created_at TEXT NOT NULL
      )
    ''');
    Future<void> row(String id, int retries) => old.insert('sync_queue', {
          'entity_type': 'sale',
          'entity_id': 'store-1:$id',
          'operation': 'CREATE',
          'payload': '{}',
          'retry_count': retries,
          'created_at': '2026-12-28T10:00:00.000',
        });
    await row('temp_1', 1);
    await row('temp_2', 5);

    await SyncQueue.upgradeToV2(old);

    final upgraded = SyncQueue(database: old);
    expect((await upgraded.getPendingItems()).single.entityId, 'store-1:temp_1');
    expect((await upgraded.getFailedItems()).single.entityId, 'store-1:temp_2');
  });
}
