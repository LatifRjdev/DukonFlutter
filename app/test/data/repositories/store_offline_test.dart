import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dukonpro/core/errors/exceptions.dart';
import 'package:dukonpro/data/datasources/local/store_local_datasource.dart';
import 'package:dukonpro/data/datasources/remote/store_remote_datasource.dart';
import 'package:dukonpro/data/repositories/store_repository_impl.dart';
import 'package:dukonpro/domain/entities/store.dart';

class _MockRemote extends Mock implements StoreRemoteDatasource {}

/// The till has to open without a connection, and it needs a store for that.
void main() {
  late _MockRemote remote;
  late StoreLocalDatasource local;
  late String? userId;

  final store = Store(
    id: 'store-1',
    ownerId: 'user-1',
    name: 'Садбарг',
    category: 'GROCERY',
    address: 'Гиждуван, 5',
    phone: '+992900000000',
    logoUrl: '/logo.png',
    settings: const {'bigSaleThreshold': 500},
    isActive: true,
    createdAt: DateTime.utc(2026, 1, 1).toLocal(),
    permissions: const ['sales.create'],
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    remote = _MockRemote();
    local = StoreLocalDatasource(await SharedPreferences.getInstance());
    userId = 'user-1';
  });

  StoreRepositoryImpl repo() => StoreRepositoryImpl(
        remoteDatasource: remote,
        localDatasource: local,
        currentUserId: () async => userId,
      );

  test('should open the last known stores when there is no network', () async {
    when(() => remote.getStores()).thenAnswer((_) async => [store]);
    await repo().getStores();
    when(() => remote.getStores()).thenThrow(const NetworkException());

    final stores = await repo().getStores();

    expect(stores, [store]);
    expect(stores.single.settings, {'bigSaleThreshold': 500});
    expect(stores.single.createdAt, store.createdAt);
  });

  test('should not show them to another account', () async {
    when(() => remote.getStores()).thenAnswer((_) async => [store]);
    await repo().getStores();
    when(() => remote.getStores()).thenThrow(const NetworkException());
    userId = 'user-2';

    expect(repo().getStores(), throwsA(isA<NetworkException>()));
  });

  test('should still fail when the server answers with an error', () async {
    when(() => remote.getStores()).thenAnswer((_) async => [store]);
    await repo().getStores();
    when(() => remote.getStores())
        .thenThrow(const ServerException('no', statusCode: 403));

    expect(repo().getStores(), throwsA(isA<ServerException>()));
  });

  test('should fail when nothing was ever loaded', () async {
    when(() => remote.getStores()).thenThrow(const NetworkException());

    expect(repo().getStores(), throwsA(isA<NetworkException>()));
  });
}
