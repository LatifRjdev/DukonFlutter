import 'package:equatable/equatable.dart';

import '../../core/utils/quantity.dart';

class SaleItem extends Equatable {
  final String id;
  final String saleId;
  final String productId;
  final String productName;
  final double quantity;

  /// The unit it was sold in. The product may have another one by now.
  final String unit;
  final double unitPrice;
  final double? costPrice;
  final double discount;
  final double total;

  /// How much is already returned. Known only for sales read from the server; the
  /// local cache does not keep it, and refunds need a connection anyway.
  final double refundedQuantity;

  const SaleItem({
    required this.id,
    required this.saleId,
    required this.productId,
    required this.productName,
    required this.quantity,
    this.unit = 'PCS',
    required this.unitPrice,
    this.costPrice,
    this.discount = 0,
    required this.total,
    this.refundedQuantity = 0,
  });

  double get refundableQuantity => roundQuantity(quantity - refundedQuantity);

  @override
  List<Object?> get props => [
        id,
        saleId,
        productId,
        productName,
        quantity,
        unit,
        unitPrice,
        costPrice,
        discount,
        total,
        refundedQuantity,
      ];
}
