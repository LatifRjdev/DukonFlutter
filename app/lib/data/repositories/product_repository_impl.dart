import '../../core/errors/exceptions.dart';
import '../../core/network/network_info.dart';
import '../../domain/entities/product.dart';
import '../../domain/repositories/product_repository.dart';
import '../datasources/local/product_local_datasource.dart';
import '../datasources/remote/product_remote_datasource.dart';
import '../sync/sync_queue.dart';

class ProductRepositoryImpl implements ProductRepository {
  final ProductRemoteDatasource _remoteDatasource;
  final ProductLocalDatasource _localDatasource;
  final NetworkInfo _networkInfo;
  final SyncQueue _syncQueue;

  ProductRepositoryImpl({
    required ProductRemoteDatasource remoteDatasource,
    required ProductLocalDatasource localDatasource,
    required NetworkInfo networkInfo,
    required SyncQueue syncQueue,
  })  : _remoteDatasource = remoteDatasource,
        _localDatasource = localDatasource,
        _networkInfo = networkInfo,
        _syncQueue = syncQueue;

  @override
  Future<({List<Product> data, int total, int totalPages, StockSummary? summary})> getProducts(
    String storeId, {
    int page = 1,
    int limit = 20,
    String? search,
    String? categoryId,
    bool? inStock,
    bool? lowStock,
    String? stock,
    String? sortBy,
    String? sortOrder,
  }) async {
    try {
      if (await _networkInfo.isConnected) {
        final result = await _remoteDatasource.getProducts(
          storeId,
          page: page,
          limit: limit,
          search: search,
          categoryId: categoryId,
          inStock: inStock,
          lowStock: lowStock,
          stock: stock,
          sortBy: sortBy,
          sortOrder: sortOrder,
        );

        // Kept for selling without a network, every page the shop scrolls to.
        if ((search ?? '').isEmpty && categoryId == null && stock == null) {
          await _localDatasource.saveProducts(result.data);
        }

        return result;
      } else {
        return _localPage(storeId, search, categoryId, stock);
      }
    } on NetworkException {
      return _localPage(storeId, search, categoryId, stock);
    }
  }

  /// Everything kept on the phone that matches, as a single page.
  Future<
      ({
        List<Product> data,
        int total,
        int totalPages,
        StockSummary? summary
      })> _localPage(
    String storeId,
    String? search,
    String? categoryId,
    String? stock,
  ) async {
    final query = (search ?? '').trim().toLowerCase();
    bool found(String? text) => text != null && text.toLowerCase().contains(query);
    final products = [
      for (final product in await _localDatasource.getProducts(storeId))
        if ((query.isEmpty ||
                found(product.name) ||
                found(product.sku) ||
                found(product.barcode)) &&
            (categoryId == null || product.categoryId == categoryId) &&
            _isInStock(product, stock))
          product,
    ];
    return (
      data: products,
      total: products.length,
      totalPages: 1,
      summary: null,
    );
  }

  bool _isInStock(Product product, String? stock) => switch (stock) {
        'in' => product.quantity > 0,
        'low' => product.isLowStock,
        'out' => product.isOutOfStock,
        'attention' => product.isLowStock || product.isOutOfStock,
        _ => true,
      };

  @override
  Future<Product> getProduct(String storeId, String id) async {
    try {
      if (await _networkInfo.isConnected) {
        final product = await _remoteDatasource.getProduct(storeId, id);
        await _localDatasource.saveProduct(product);
        return product;
      } else {
        final localProduct = await _localDatasource.getProduct(id);
        if (localProduct != null) return localProduct;
        throw const CacheException('Product not found in local storage');
      }
    } on NetworkException {
      final localProduct = await _localDatasource.getProduct(id);
      if (localProduct != null) return localProduct;
      throw const CacheException('Product not found in local storage');
    }
  }

  @override
  Future<Product> getProductByBarcode(String storeId, String barcode) async {
    try {
      if (await _networkInfo.isConnected) {
        final product =
            await _remoteDatasource.getProductByBarcode(storeId, barcode);
        await _localDatasource.saveProduct(product);
        return product;
      } else {
        final localProduct =
            await _localDatasource.getProductByBarcode(storeId, barcode);
        if (localProduct != null) return localProduct;
        throw const CacheException(
          'Product not found by barcode in local storage',
        );
      }
    } on NetworkException {
      final localProduct =
          await _localDatasource.getProductByBarcode(storeId, barcode);
      if (localProduct != null) return localProduct;
      throw const CacheException(
        'Product not found by barcode in local storage',
      );
    }
  }

  @override
  Future<Product> createProduct(
    String storeId,
    Map<String, dynamic> data,
  ) async {
    if (await _networkInfo.isConnected) {
      try {
        final product = await _remoteDatasource.createProduct(storeId, data);
        await _localDatasource.saveProduct(product);
        return product;
      } on NetworkException {
        // Kept on the phone instead, below.
      }
    }
    final product = _pendingProduct(
      storeId,
      'temp_${DateTime.now().millisecondsSinceEpoch}',
      data,
    );
    await _localDatasource.saveProduct(product);
    await _syncQueue.enqueue(
      entityType: 'product',
      entityId: '$storeId:${product.id}',
      operation: 'CREATE',
      payload: data,
    );
    return product;
  }

  @override
  Future<Product> updateProduct(
    String storeId,
    String id,
    Map<String, dynamic> data,
  ) async {
    if (await _networkInfo.isConnected) {
      try {
        final product =
            await _remoteDatasource.updateProduct(storeId, id, data);
        await _localDatasource.saveProduct(product);
        return product;
      } on NetworkException {
        // Kept on the phone instead, below.
      }
    }
    await _syncQueue.enqueue(
      entityType: 'product',
      entityId: '$storeId:$id',
      operation: 'UPDATE',
      payload: data,
    );
    final saved = await _localDatasource.getProduct(id);
    if (saved == null) {
      throw const CacheException('Product not found in local storage');
    }
    final product = _pendingProduct(storeId, id, data, before: saved);
    await _localDatasource.saveProduct(product);
    return product;
  }

  /// The product as it will be once [data] reaches the server.
  Product _pendingProduct(
    String storeId,
    String id,
    Map<String, dynamic> data, {
    Product? before,
  }) {
    T? field<T>(String key, T? old) =>
        data.containsKey(key) ? data[key] as T? : old;
    double? price(String key, double? old) =>
        field<num>(key, old)?.toDouble();
    return Product(
      id: id,
      storeId: storeId,
      name: field('name', before?.name) ?? '',
      sku: field('sku', before?.sku),
      barcode: field('barcode', before?.barcode),
      categoryId: field('categoryId', before?.categoryId),
      categoryName: before?.categoryName,
      supplierId: field('supplierId', before?.supplierId),
      description: field('description', before?.description),
      costPrice: price('costPrice', before?.costPrice),
      sellPrice: price('sellPrice', before?.sellPrice) ?? 0,
      wholesalePrice: price('wholesalePrice', before?.wholesalePrice),
      quantity: field<num>('quantity', before?.quantity)?.toDouble() ?? 0,
      minQuantity: field<num>('minQuantity', before?.minQuantity)?.toDouble() ?? 0,
      unit: field('unit', before?.unit) ?? 'PCS',
      imageUrl: before?.imageUrl,
      createdAt: before?.createdAt ?? DateTime.now(),
      isPending: true,
    );
  }

  @override
  Future<void> uploadPhoto(String storeId, String id, String filePath) =>
      _remoteDatasource.uploadPhoto(storeId, id, filePath);

  @override
  Future<void> deleteProduct(String storeId, String id) async {
    try {
      if (await _networkInfo.isConnected) {
        await _remoteDatasource.deleteProduct(storeId, id);
        await _localDatasource.deleteProduct(id);
      } else {
        await _localDatasource.deleteProduct(id);
        await _syncQueue.enqueue(
          entityType: 'product',
          entityId: '$storeId:$id',
          operation: 'DELETE',
        );
      }
    } on NetworkException {
      await _localDatasource.deleteProduct(id);
      await _syncQueue.enqueue(
        entityType: 'product',
        entityId: '$storeId:$id',
        operation: 'DELETE',
      );
    }
  }

  @override
  Future<List<Product>> getLocalProducts(String storeId) async {
    return await _localDatasource.getProducts(storeId);
  }

  @override
  Future<void> saveProductsLocally(List<Product> products) async {
    await _localDatasource.saveProducts(products);
  }
}
