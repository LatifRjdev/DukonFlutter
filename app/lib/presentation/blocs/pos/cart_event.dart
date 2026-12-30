import 'package:equatable/equatable.dart';
import '../../../domain/entities/product.dart';
import 'cart_state.dart';

abstract class CartEvent extends Equatable {
  const CartEvent();
  @override
  List<Object?> get props => [];
}

class CartItemAdded extends CartEvent {
  final Product product;
  final double quantity;
  const CartItemAdded({required this.product, this.quantity = 1});
  @override
  List<Object?> get props => [product, quantity];
}

class CartItemRemoved extends CartEvent {
  final String productId;
  const CartItemRemoved(this.productId);
  @override
  List<Object?> get props => [productId];
}

class CartItemQuantityChanged extends CartEvent {
  final String productId;
  final double quantity;
  const CartItemQuantityChanged({required this.productId, required this.quantity});
  @override
  List<Object?> get props => [productId, quantity];
}

class CartDiscountApplied extends CartEvent {
  final double discount;
  final String type;

  /// The smallest order the discount is for.
  final double minTotal;
  const CartDiscountApplied({
    required this.discount,
    required this.type,
    this.minTotal = 0,
  });
  @override
  List<Object?> get props => [discount, type, minTotal];
}

class CartCleared extends CartEvent {}

class CartCustomerSelected extends CartEvent {
  final String? customerId;
  final String? customerName;
  final String? storeId;
  const CartCustomerSelected({this.customerId, this.customerName, this.storeId});
  @override
  List<Object?> get props => [customerId, storeId];
}

class LoyaltyBalanceLoaded extends CartEvent {
  /// Whose balance this is. It arrives later than the choice of customer, who
  /// may have been changed by then.
  final String customerId;
  final int points;
  final double pointValue;
  final double birthdayDiscountPercent;
  const LoyaltyBalanceLoaded({
    required this.customerId,
    required this.points,
    required this.pointValue,
    this.birthdayDiscountPercent = 0,
  });
  @override
  List<Object?> get props =>
      [customerId, points, pointValue, birthdayDiscountPercent];
}

class RedemptionPointsChanged extends CartEvent {
  final int points;
  const RedemptionPointsChanged(this.points);
  @override
  List<Object?> get props => [points];
}

// E.4: emitted when the user accepts the "restore previous cart?"
// prompt at app cold start. Replaces the empty CartState with the
// previously-persisted one.
class CartRestored extends CartEvent {
  final CartState state;
  const CartRestored(this.state);
  @override
  List<Object?> get props => [state];
}
