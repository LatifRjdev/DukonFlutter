import 'package:equatable/equatable.dart';

class SaleItem extends Equatable {
  final String id;
  final String saleId;
  final String productId;
  final String productName;
  final int quantity;
  final double unitPrice;
  final double? costPrice;
  final double discount;
  final double total;

  /// Units already returned. Known only for sales read from the server; the
  /// local cache does not keep it, and refunds need a connection anyway.
  final int refundedQuantity;

  const SaleItem({
    required this.id,
    required this.saleId,
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.unitPrice,
    this.costPrice,
    this.discount = 0,
    required this.total,
    this.refundedQuantity = 0,
  });

  int get refundableQuantity => quantity - refundedQuantity;

  @override
  List<Object?> get props => [
        id,
        saleId,
        productId,
        productName,
        quantity,
        unitPrice,
        costPrice,
        discount,
        total,
        refundedQuantity,
      ];
}
