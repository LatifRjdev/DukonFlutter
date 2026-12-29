import 'package:dukonpro/domain/entities/receipt_template.dart';
import 'package:dukonpro/domain/repositories/receipt_template_repository.dart';

class FakeReceiptTemplates implements ReceiptTemplateRepository {
  FakeReceiptTemplates([this.template = const ReceiptTemplate()]);

  ReceiptTemplate template;

  @override
  Future<ReceiptTemplate> load(String storeId) async => template;

  @override
  Future<ReceiptTemplate> current(String storeId) async => template;

  @override
  Future<void> save(String storeId, ReceiptTemplate template) async =>
      this.template = template;
}
