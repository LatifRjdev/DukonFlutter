import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:dukonpro/core/network/dio_client.dart';
import 'package:dukonpro/core/network/network_info.dart';
import 'package:dukonpro/data/sync/sync_engine.dart';
import 'package:dukonpro/data/sync/sync_queue.dart';

class _MockDioClient extends Mock implements DioClient {}

class _Online implements NetworkInfo {
  @override
  Future<bool> get isConnected async => true;
  @override
  Stream<bool> get onConnectivityChanged => const Stream.empty();
}

/// The engine together with a real queue: what is left on the phone after the
/// server has answered.
void main() {
  late Database db;
  late SyncQueue queue;
  late SyncEngine engine;
  late _MockDioClient dio;

  setUp(() async {
    sqfliteFfiInit();
    db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    await SyncQueue.createTable(db);
    queue = SyncQueue(database: db);
    dio = _MockDioClient();
    engine = SyncEngine(
      syncQueue: queue,
      dioClient: dio,
      networkInfo: _Online(),
    );
  });

  tearDown(() async {
    await engine.dispose();
    await db.close();
  });

  Future<void> enqueue(String type, String id, Map<String, dynamic> payload) =>
      queue.enqueue(
        entityType: type,
        entityId: 'store-1:$id',
        operation: 'CREATE',
        payload: payload,
      );

  DioException answer(int status, String message) => DioException(
        requestOptions: RequestOptions(path: '/x'),
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: RequestOptions(path: '/x'),
          statusCode: status,
          data: {'message': message},
        ),
      );

  void onPost(String path, FutureOr<Object?> Function(dynamic data) reply) {
    when(() => dio.post(any(that: endsWith(path)), data: any(named: 'data')))
        .thenAnswer((call) async => Response(
              requestOptions: RequestOptions(path: path),
              statusCode: 201,
              data: await reply(call.namedArguments[#data]),
            ));
  }

  test('should keep an offline sale when another till sold the goods first',
      () async {
    await enqueue('sale', 'temp_1', {'paidAmount': 44});
    onPost('/sales',
        (_) => throw answer(400, 'Insufficient stock for Сахар. Available: 0'));

    // As many passes as used to delete it.
    for (var i = 0; i < SyncQueue.maxRetries + 1; i++) {
      await engine.processQueue();
    }

    final failed = (await queue.getFailedItems()).single;
    expect(failed.lastStatusCode, 400);
    expect(failed.lastError, 'Insufficient stock for Сахар. Available: 0');
  });

  test('should send the other sales when one is refused', () async {
    await enqueue('sale', 'temp_1', {'n': 1});
    await enqueue('sale', 'temp_2', {'n': 2});
    onPost('/sales', (data) {
      if ((data as Map)['n'] == 1) throw answer(400, 'no');
      return {'id': 'real-2'};
    });

    await engine.processQueue();

    expect((await queue.getFailedItems()).single.entityId, 'store-1:temp_1');
    expect(await queue.pendingCount(), 0);
  });

  test('should leave everything queued when the network goes away', () async {
    await enqueue('sale', 'temp_1', {});
    await enqueue('sale', 'temp_2', {});
    var calls = 0;
    onPost('/sales', (_) {
      calls++;
      throw DioException(
        requestOptions: RequestOptions(path: '/x'),
        type: DioExceptionType.connectionError,
      );
    });

    await engine.processQueue();

    expect(calls, 1, reason: 'the second one would only time out as well');
    final waiting = await queue.getPendingItems();
    expect(waiting.map((i) => i.retryCount), [0, 0]);
  });

  test('should leave a sale queued when the session has expired', () async {
    await enqueue('sale', 'temp_1', {});
    onPost('/sales', (_) => throw answer(401, 'Unauthorized'));

    await engine.processQueue();

    expect((await queue.getPendingItems()).single.retryCount, 0);
  });

  test('should sell a product that was also created offline', () async {
    await enqueue('product', 'temp_1', {'name': 'Чай'});
    await enqueue('sale', 'temp_2', {
      'items': [
        {'productId': 'temp_1', 'quantity': 1},
      ],
    });
    onPost('/products', (_) => {'id': 'real-1'});
    Object? sold;
    onPost('/sales', (data) {
      sold = data;
      return {'id': 'real-2'};
    });

    await engine.processQueue();

    expect(sold, {
      'items': [
        {'productId': 'real-1', 'quantity': 1},
      ],
    });
  });

  test('should send what was interrupted when the app was closed', () async {
    await enqueue('sale', 'temp_1', {});
    await queue.markProcessing((await queue.getPendingItems()).single.id!);
    onPost('/sales', (_) => {'id': 'real-1'});

    await engine.processQueue();

    expect(await queue.pendingCount(), 0);
  });
}
