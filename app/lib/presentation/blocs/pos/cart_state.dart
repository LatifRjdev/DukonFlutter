import 'dart:math';

import 'package:equatable/equatable.dart';

import '../../../core/utils/money.dart';
import '../../../core/utils/quantity.dart';

class CartItem {
  final String productId;
  final String productName;
  final double unitPrice;
  final double? costPrice;
  final double quantity;
  final double discount;
  final String unit;
  // Stock on hand (Product.quantity) captured when this line item was
  // added/refreshed by CartBloc._onItemAdded. Null means unknown (e.g.
  // a hand-built CartItem in a test) — in that case CartBloc doesn't
  // clamp CartItemQuantityChanged. SPEC.md #6.
  final double? stockQuantity;

  const CartItem({
    required this.productId,
    required this.productName,
    required this.unitPrice,
    this.costPrice,
    required this.quantity,
    this.discount = 0,
    this.unit = 'PCS',
    this.stockQuantity,
  });

  double get total => roundMoney(lineTotal(unitPrice, quantity) - discount);

  CartItem copyWith({
    double? quantity,
    double? discount,
    double? stockQuantity,
  }) {
    return CartItem(
      productId: productId,
      productName: productName,
      unitPrice: unitPrice,
      costPrice: costPrice,
      quantity: quantity ?? this.quantity,
      discount: discount ?? this.discount,
      unit: unit,
      stockQuantity: stockQuantity ?? this.stockQuantity,
    );
  }
}

class CartState extends Equatable {
  final List<CartItem> items;
  final double discount;
  final String discountType;

  /// Below this subtotal the discount waits. An item may be taken out after
  /// it was applied.
  final double discountMinTotal;
  final String? customerId;
  final String? customerName;
  final int customerLoyaltyPoints;
  final double loyaltyPointValue;
  final int redemptionPoints;

  /// Percent off because it is the customer's birthday, otherwise 0.
  final double birthdayDiscountPercent;

  const CartState({
    this.items = const [],
    this.discount = 0,
    this.discountType = 'FIXED',
    this.discountMinTotal = 0,
    this.customerId,
    this.customerName,
    this.customerLoyaltyPoints = 0,
    this.loyaltyPointValue = 0,
    this.redemptionPoints = 0,
    this.birthdayDiscountPercent = 0,
  });

  double get subtotal =>
      roundMoney(items.fold(0, (sum, item) => sum + item.total));

  double get discountAmount {
    if (subtotal < discountMinTotal) return 0;
    final amount =
        discountType == 'PERCENTAGE' ? subtotal * discount / 100 : discount;
    // A line may be taken out after the discount was given.
    return roundMoney(min(amount, subtotal));
  }

  // The server works the price out in this order too: the cashier's discount,
  // the birthday on what is left, then points. Any other order and the
  // total shown here is not the one it accepts.
  double get birthdayDiscountAmount {
    final left = subtotal - discountAmount;
    return left > 0 ? roundMoney(left * birthdayDiscountPercent / 100) : 0;
  }

  /// What is left to pay with points or money.
  double get payableBeforePoints {
    final left = subtotal - discountAmount - birthdayDiscountAmount;
    return left > 0 ? roundMoney(left) : 0;
  }

  double get loyaltyRedemptionValue =>
      roundMoney(redemptionPoints * loyaltyPointValue);

  // Clamped at 0 — mirrors CheckoutBloc._onDiscountApplied's own
  // `newTotal > 0 ? newTotal : 0` clamp, so a discount (or loyalty
  // redemption) larger than the subtotal can't produce a negative total
  // here either. This getter is the single place CartState computes the
  // displayed/checkout total from, so clamping here covers every UI
  // surface that reads `cart.total` (POS cart screen, cash/credit payment
  // pages, PosCheckoutPage's CheckoutInitiated). SPEC.md #7.
  double get total {
    final rawTotal = payableBeforePoints - loyaltyRedemptionValue;
    return rawTotal > 0 ? roundMoney(rawTotal) : 0;
  }

  /// Goods sold by weight count once: a kilogram and a half is not two items.
  int get itemCount => items.fold(
      0,
      (sum, item) =>
          sum + (allowsFraction(item.unit) ? 1 : item.quantity.toInt()));

  bool get isEmpty => items.isEmpty;

  CartState copyWith({
    List<CartItem>? items,
    double? discount,
    String? discountType,
    double? discountMinTotal,
    String? customerId,
    String? customerName,
    int? customerLoyaltyPoints,
    double? loyaltyPointValue,
    int? redemptionPoints,
    double? birthdayDiscountPercent,
  }) {
    return CartState(
      items: items ?? this.items,
      discount: discount ?? this.discount,
      discountType: discountType ?? this.discountType,
      discountMinTotal: discountMinTotal ?? this.discountMinTotal,
      customerId: customerId ?? this.customerId,
      customerName: customerName ?? this.customerName,
      customerLoyaltyPoints: customerLoyaltyPoints ?? this.customerLoyaltyPoints,
      loyaltyPointValue: loyaltyPointValue ?? this.loyaltyPointValue,
      redemptionPoints: redemptionPoints ?? this.redemptionPoints,
      birthdayDiscountPercent:
          birthdayDiscountPercent ?? this.birthdayDiscountPercent,
    );
  }

  @override
  List<Object?> get props => [
        items,
        discount,
        discountType,
        discountMinTotal,
        customerId,
        customerName,
        customerLoyaltyPoints,
        loyaltyPointValue,
        redemptionPoints,
        birthdayDiscountPercent,
      ];
}
