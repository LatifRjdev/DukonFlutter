import '../entities/sale.dart';

/// How many sales count and what the shop kept of them, over everything the
/// filters match rather than one page.
typedef SalesSummary = ({int count, double netRevenue});

/// [summary] is null when nobody counted: an API older than the field, or the
/// offline cache.
typedef SalesPage = ({
  List<Sale> data,
  int total,
  int totalPages,
  int skippedRows,
  SalesSummary? summary,
});

abstract class SaleRepository {
  Future<Sale> createSale(String storeId, Map<String, dynamic> data);

  Future<SalesPage> getSales(
    String storeId, {
    int page = 1,
    int limit = 20,
    String? customerId,
    String? status,
    String? paymentType,
    DateTime? dateFrom,
    DateTime? dateTo,
  });

  Future<Sale> getSale(String storeId, String id);

  Future<Sale> refundSale(String storeId, String id, Map<String, dynamic> data);

  // Local
  Future<List<Sale>> getLocalSales(String storeId);
  Future<void> saveSaleLocally(Sale sale);
}
