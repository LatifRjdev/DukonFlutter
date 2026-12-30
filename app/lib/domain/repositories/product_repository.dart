import '../entities/product.dart';

/// What the listed products are worth, counted over all of them and not just
/// the page. [cost] is null for whoever may not see purchase prices.
typedef StockSummary = ({double value, double? cost});

abstract class ProductRepository {
  Future<({List<Product> data, int total, int totalPages, StockSummary? summary})> getProducts(
    String storeId, {
    int page = 1,
    int limit = 20,
    String? search,
    String? categoryId,
    bool? inStock,
    bool? lowStock,

    /// `in`, `low`, `out` or `attention` (low or out).
    String? stock,
    String? sortBy,
    String? sortOrder,
  });

  Future<Product> getProduct(String storeId, String id);

  Future<Product> getProductByBarcode(String storeId, String barcode);

  Future<Product> createProduct(String storeId, Map<String, dynamic> data);

  Future<Product> updateProduct(String storeId, String id, Map<String, dynamic> data);

  /// Replaces the photo of a product. Needs the network.
  Future<void> uploadPhoto(String storeId, String id, String filePath);

  Future<void> deleteProduct(String storeId, String id);

  // Local
  Future<List<Product>> getLocalProducts(String storeId);
  Future<void> saveProductsLocally(List<Product> products);
}
