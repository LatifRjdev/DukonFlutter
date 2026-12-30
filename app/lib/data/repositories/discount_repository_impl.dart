import 'package:dio/dio.dart';

import '../../core/errors/exceptions.dart';
import '../../core/network/api_list_response.dart';
import '../../core/network/dio_client.dart';
import '../../domain/entities/discount.dart';
import '../../domain/repositories/discount_repository.dart';

class DiscountRepositoryImpl implements DiscountRepository {
  final DioClient _dioClient;

  DiscountRepositoryImpl({required DioClient dioClient})
      : _dioClient = dioClient;

  @override
  Future<List<Discount>> getApplicable(
    String storeId, {
    required double total,
  }) async {
    try {
      final response = await _dioClient.get(
        '/stores/$storeId/discounts/applicable',
        queryParameters: {'total': total},
      );
      // The rest are for one category or product, not for the whole order.
      return ApiListResponse.decode(response.data, (json) => json)
          .items
          .where((json) => json['condition'] == 'CART')
          .map(_mapDiscount)
          .where((discount) => discount.value > 0)
          .toList();
    } on DioException catch (e) {
      throw e.error is Exception
          ? e.error! as Exception
          : NetworkException(e.message ?? 'Discounts did not load');
    }
  }

  Discount _mapDiscount(Map<String, dynamic> json) => Discount(
        id: json['id'] as String,
        name: json['name'] as String? ?? '',
        isPercentage: json['type'] == 'PERCENTAGE',
        value: (json['value'] as num?)?.toDouble() ?? 0,
        minTotal: (json['minTotal'] as num?)?.toDouble() ?? 0,
      );
}
