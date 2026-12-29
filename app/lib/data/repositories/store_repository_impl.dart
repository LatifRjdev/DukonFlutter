import '../../core/errors/exceptions.dart';
import '../../domain/entities/store.dart';
import '../../domain/repositories/store_repository.dart';
import '../datasources/local/store_local_datasource.dart';
import '../datasources/remote/store_remote_datasource.dart';

class StoreRepositoryImpl implements StoreRepository {
  final StoreRemoteDatasource _remoteDatasource;
  final StoreLocalDatasource _localDatasource;
  final Future<String?> Function() _currentUserId;

  StoreRepositoryImpl({
    required StoreRemoteDatasource remoteDatasource,
    required StoreLocalDatasource localDatasource,
    required Future<String?> Function() currentUserId,
  })  : _remoteDatasource = remoteDatasource,
        _localDatasource = localDatasource,
        _currentUserId = currentUserId;

  @override
  Future<Store> createStore({
    required String name,
    required String category,
    String currency = 'TJS',
    String? address,
    String? phone,
  }) async {
    return await _remoteDatasource.createStore(
      name: name,
      category: category,
      currency: currency,
      address: address,
      phone: phone,
    );
  }

  @override
  Future<List<Store>> getStores() async {
    final userId = await _currentUserId();
    try {
      final stores = await _remoteDatasource.getStores();
      if (userId != null) await _localDatasource.save(userId, stores);
      return stores;
    } on NetworkException {
      final saved = userId == null ? null : _localDatasource.read(userId);
      if (saved == null) rethrow;
      return saved;
    }
  }

  @override
  Future<Store> getStore(String id) async {
    return await _remoteDatasource.getStore(id);
  }

  @override
  Future<Store> updateStore(String id, Map<String, dynamic> data) async {
    return await _remoteDatasource.updateStore(id, data);
  }

  @override
  Future<void> deleteStore(String id) async {
    await _remoteDatasource.deleteStore(id);
  }
}
