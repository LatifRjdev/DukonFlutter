import '../entities/receipt_template.dart';

abstract class ReceiptTemplateRepository {
  /// The template as the server has it.
  Future<ReceiptTemplate> load(String storeId);

  Future<void> save(String storeId, ReceiptTemplate template);

  /// For a receipt being made right now: never fails and never keeps the
  /// cashier waiting, offline included.
  Future<ReceiptTemplate> current(String storeId);
}
