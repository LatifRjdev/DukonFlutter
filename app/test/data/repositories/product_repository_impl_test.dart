import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:dukonpro/core/errors/exceptions.dart';
import 'package:dukonpro/core/network/network_info.dart';
import 'package:dukonpro/data/datasources/local/product_local_datasource.dart';
import 'package:dukonpro/data/datasources/remote/product_remote_datasource.dart';
import 'package:dukonpro/data/repositories/product_repository_impl.dart';
import 'package:dukonpro/data/sync/sync_queue.dart';
import 'package:dukonpro/domain/entities/product.dart';

class _MockRemote extends Mock implements ProductRemoteDatasource {}

class _MockLocal extends Mock implements ProductLocalDatasource {}

class _MockNetworkInfo extends Mock implements NetworkInfo {}

class _MockSyncQueue extends Mock implements SyncQueue {}

class _FakeProduct extends Fake implements Product {}

void main() {
  setUpAll(() {
    registerFallbackValue(_FakeProduct());
  });

  late _MockRemote remote;
  late _MockLocal local;
  late _MockNetworkInfo network;
  late _MockSyncQueue syncQueue;
  late ProductRepositoryImpl repo;

  Product mkProduct({String id = 'p1', String storeId = 'store-1'}) => Product(
        id: id,
        storeId: storeId,
        name: 'Apple',
        sellPrice: 12.5,
        createdAt: DateTime.utc(2026, 4, 1),
      );

  setUp(() {
    remote = _MockRemote();
    local = _MockLocal();
    network = _MockNetworkInfo();
    syncQueue = _MockSyncQueue();
    repo = ProductRepositoryImpl(
      remoteDatasource: remote,
      localDatasource: local,
      networkInfo: network,
      syncQueue: syncQueue,
    );

    when(() => local.saveProducts(any())).thenAnswer((_) async {});
    when(() => local.saveProduct(any())).thenAnswer((_) async {});
    when(() => local.deleteProduct(any())).thenAnswer((_) async {});
    when(() => syncQueue.enqueue(
          entityType: any(named: 'entityType'),
          entityId: any(named: 'entityId'),
          operation: any(named: 'operation'),
          payload: any(named: 'payload'),
        )).thenAnswer((_) async {});
  });

  group('ProductRepositoryImpl', () {
    test('getProducts returns local cache when offline', () async {
      when(() => network.isConnected).thenAnswer((_) async => false);
      final cached = [mkProduct(id: 'p1'), mkProduct(id: 'p2')];
      when(() => local.getProducts('store-1')).thenAnswer((_) async => cached);

      final result = await repo.getProducts('store-1');

      expect(result.data, cached);
      expect(result.total, 2);
      expect(result.totalPages, 1);
      // Critical: no remote call when offline.
      verifyNever(() => remote.getProducts(any(),
          page: any(named: 'page'),
          limit: any(named: 'limit'),
          search: any(named: 'search'),
          categoryId: any(named: 'categoryId'),
          inStock: any(named: 'inStock'),
          lowStock: any(named: 'lowStock'),
          sortBy: any(named: 'sortBy'),
          sortOrder: any(named: 'sortOrder')));
    });

    test('getProducts hits remote when online and caches first page locally',
        () async {
      when(() => network.isConnected).thenAnswer((_) async => true);
      final remoteProducts = [mkProduct(id: 'p1'), mkProduct(id: 'p2')];
      when(() => remote.getProducts(
            'store-1',
            page: 1,
            limit: 20,
            search: null,
            categoryId: null,
            inStock: null,
            lowStock: null,
            sortBy: null,
            sortOrder: null,
          )).thenAnswer((_) async => (
            data: remoteProducts,
            total: 2,
            totalPages: 1,
            summary: null,
          ));

      final result = await repo.getProducts('store-1');

      expect(result.data, remoteProducts);
      expect(result.total, 2);
      // First page with no filter must populate local cache for offline reads.
      verify(() => local.saveProducts(remoteProducts)).called(1);
    });

    test('getProducts searches the saved products when offline', () async {
      Product named(String id, String name, {double quantity = 5}) => Product(
            id: id,
            storeId: 'store-1',
            name: name,
            barcode: '478$id',
            sellPrice: 1,
            quantity: quantity,
            minQuantity: 2,
            createdAt: DateTime(2026),
          );
      when(() => network.isConnected).thenAnswer((_) async => false);
      when(() => local.getProducts('store-1')).thenAnswer((_) async => [
            named('1', 'Сахар'),
            named('2', 'Соль', quantity: 0),
            named('3', 'Чай', quantity: 1),
          ]);

      Future<List<String>> names({String? search, String? stock}) async =>
          (await repo.getProducts('store-1', search: search, stock: stock))
              .data
              .map((p) => p.name)
              .toList();

      expect(await names(search: 'сах'), ['Сахар']);
      expect(await names(search: '4783'), ['Чай']);
      expect(await names(stock: 'attention'), ['Соль', 'Чай']);
      expect(await names(stock: 'in'), ['Сахар', 'Чай']);
    });

    test('getProducts saves every page of the catalogue but no filtered one',
        () async {
      when(() => network.isConnected).thenAnswer((_) async => true);
      when(() => remote.getProducts('store-1',
          page: any(named: 'page'),
          stock: any(named: 'stock'))).thenAnswer((_) async => (
            data: [mkProduct(id: 'p21')],
            total: 21,
            totalPages: 2,
            summary: null,
          ));

      await repo.getProducts('store-1', stock: 'out');
      verifyNever(() => local.saveProducts(any()));

      await repo.getProducts('store-1', page: 2);
      verify(() => local.saveProducts(any())).called(1);
    });

    test('createProduct enqueues sync queue item with composite id when offline',
        () async {
      when(() => network.isConnected).thenAnswer((_) async => false);

      final created = await repo.createProduct('store-1', {
        'name': 'New SKU',
        'sellPrice': 10,
      });

      // Optimistic local product persisted immediately.
      expect(created.storeId, 'store-1');
      expect(created.name, 'New SKU');
      expect(created.id, startsWith('temp_'));
      verify(() => local.saveProduct(any())).called(1);

      // Composite id passed to sync queue must follow "storeId:entityId".
      final captured = verify(() => syncQueue.enqueue(
            entityType: 'product',
            entityId: captureAny(named: 'entityId'),
            operation: 'CREATE',
            payload: any(named: 'payload'),
          )).captured;
      expect(captured.single, startsWith('store-1:temp_'));
    });

    test('should mark what waits for the network, new or edited', () async {
      when(() => network.isConnected).thenAnswer((_) async => false);
      when(() => local.getProduct('p1')).thenAnswer((_) async => mkProduct());

      final created = await repo.createProduct('store-1', {'name': 'Чай'});
      final edited =
          await repo.updateProduct('store-1', 'p1', {'sellPrice': 20});

      expect([created.isPending, edited.isPending], [true, true]);
      // Seen at once, and nothing else of it is lost.
      expect([edited.name, edited.sellPrice], ['Apple', 20.0]);
      verify(() => local.saveProduct(edited)).called(1);
    });

    test('should keep every field when the network fails half-way', () async {
      when(() => network.isConnected).thenAnswer((_) async => true);
      when(() => remote.createProduct(any(), any()))
          .thenThrow(const NetworkException());

      final created = await repo.createProduct(
          'store-1', {'name': 'Чай', 'barcode': '111', 'quantity': 4});

      expect([created.barcode, created.quantity], ['111', 4]);
    });

    test('createProduct posts to remote when online and caches result', () async {
      when(() => network.isConnected).thenAnswer((_) async => true);
      final remoteProduct = mkProduct(id: 'real-id');
      when(() => remote.createProduct('store-1', any()))
          .thenAnswer((_) async => remoteProduct);

      final created = await repo.createProduct('store-1', {
        'name': 'Apple',
        'sellPrice': 12.5,
      });

      expect(created, remoteProduct);
      verify(() => remote.createProduct('store-1', any())).called(1);
      verify(() => local.saveProduct(remoteProduct)).called(1);
      // Online path must NOT enqueue — that would double-write on next sync.
      verifyNever(() => syncQueue.enqueue(
            entityType: any(named: 'entityType'),
            entityId: any(named: 'entityId'),
            operation: any(named: 'operation'),
            payload: any(named: 'payload'),
          ));
    });

    test('deleteProduct soft-deletes locally and enqueues DELETE when offline',
        () async {
      when(() => network.isConnected).thenAnswer((_) async => false);

      await repo.deleteProduct('store-1', 'p1');

      verify(() => local.deleteProduct('p1')).called(1);
      verify(() => syncQueue.enqueue(
            entityType: 'product',
            entityId: 'store-1:p1',
            operation: 'DELETE',
            payload: any(named: 'payload'),
          )).called(1);
      // No remote call while offline.
      verifyNever(() => remote.deleteProduct(any(), any()));
    });

    test('deleteProduct hits remote and clears local cache when online',
        () async {
      when(() => network.isConnected).thenAnswer((_) async => true);
      when(() => remote.deleteProduct('store-1', 'p1'))
          .thenAnswer((_) async {});

      await repo.deleteProduct('store-1', 'p1');

      verify(() => remote.deleteProduct('store-1', 'p1')).called(1);
      verify(() => local.deleteProduct('p1')).called(1);
      verifyNever(() => syncQueue.enqueue(
            entityType: any(named: 'entityType'),
            entityId: any(named: 'entityId'),
            operation: any(named: 'operation'),
            payload: any(named: 'payload'),
          ));
    });
  });
}
