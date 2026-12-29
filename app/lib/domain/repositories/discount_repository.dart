import '../entities/discount.dart';

abstract class DiscountRepository {
  /// The discounts that may be taken off an order of [total] right now.
  Future<List<Discount>> getApplicable(String storeId, {required double total});
}
