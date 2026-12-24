import '../entities/loyalty_analytics.dart';
import '../entities/loyalty_transaction.dart';

abstract class LoyaltyRepository {
  Future<Map<String, dynamic>> getSettings(String storeId);
  Future<Map<String, dynamic>> updateSettings(
      String storeId, Map<String, dynamic> data);

  /// `birthdayDiscount` is the percentage the customer gets today, 0 on any
  /// day but their birthday. The server decides which day it is.
  Future<
      ({
        int points,
        double birthdayDiscount,
        List<LoyaltyTransaction> transactions
      })>
      getCustomerBalance(String storeId, String customerId);
  Future<LoyaltyAnalytics> getAnalytics(
      String storeId, DateTime from, DateTime to);
}
