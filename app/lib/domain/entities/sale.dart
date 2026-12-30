import 'dart:math';

import 'package:equatable/equatable.dart';
import '../../core/utils/money.dart';
import 'sale_item.dart';

class Sale extends Equatable {
  final String id;
  final String storeId;
  final String? customerId;
  final String? customerName;
  final String? staffId;

  /// Who made the sale. Server-only, like [refundedAmount].
  final String? staffName;
  final String? shiftId;
  final String receiptNo;
  final double subtotal;
  final double discount;
  final String? discountType;
  final double total;

  /// Handed back so far. Like [SaleItem.refundedQuantity], server-only.
  final double refundedAmount;
  final String paymentType;
  final double paidAmount;
  final double change;
  final double debtAmount;
  final DateTime? dueDate;
  final String status;
  final String? notes;
  final List<SaleItem> items;
  final DateTime createdAt;
  final int pointsEarned;
  final int pointsBalance;

  const Sale({
    required this.id,
    required this.storeId,
    this.customerId,
    this.customerName,
    this.staffId,
    this.staffName,
    this.shiftId,
    required this.receiptNo,
    required this.subtotal,
    this.discount = 0,
    this.discountType,
    required this.total,
    this.refundedAmount = 0,
    required this.paymentType,
    required this.paidAmount,
    this.change = 0,
    this.debtAmount = 0,
    this.dueDate,
    this.status = 'COMPLETED',
    this.notes,
    this.items = const [],
    required this.createdAt,
    this.pointsEarned = 0,
    this.pointsBalance = 0,
  });

  /// Nothing was sold in the end, so it does not count as a sale.
  bool get isUndone => status == 'RETURNED' || status == 'CANCELLED';

  bool get isPartlyReturned => status == 'PARTIALLY_RETURNED';

  /// What the shop kept of it, which is what the server counts as revenue.
  double get keptAmount => isUndone ? 0 : roundMoney(total - refundedAmount);

  /// What to hand back for [quantities] (sale item id → how much).
  ///
  /// Mirrors `SalesService.refund`: the discount on the whole sale is spread
  /// over the lines, and returning everything that is left returns exactly
  /// what is left of the money, so rounding never adds up to a cent more.
  double refundAmountFor(Map<String, double> quantities) {
    final left = roundMoney(total - refundedAmount);
    if (items.every((i) => (quantities[i.id] ?? 0) >= i.refundableQuantity)) {
      return left;
    }
    final paidShare = subtotal > 0 ? 1 - discount / subtotal : 1.0;
    var amount = 0.0;
    for (final item in items) {
      if (item.quantity == 0) continue;
      amount += item.total / item.quantity * (quantities[item.id] ?? 0);
    }
    return min(roundMoney(amount * paidShare), left);
  }

  @override
  List<Object?> get props => [
        id,
        storeId,
        customerId,
        customerName,
        staffId,
        staffName,
        shiftId,
        receiptNo,
        subtotal,
        discount,
        discountType,
        total,
        refundedAmount,
        paymentType,
        paidAmount,
        change,
        debtAmount,
        dueDate,
        status,
        notes,
        items,
        createdAt,
        pointsEarned,
        pointsBalance,
      ];
}
