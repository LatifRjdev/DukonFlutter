import 'package:dio/dio.dart' show Options, RequestOptions, Response;
import 'package:dukonpro/core/network/dio_client.dart';
import 'package:dukonpro/injection.dart';
import 'package:dukonpro/presentation/pages/finance/currencies_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/golden_pump_helper.dart';

class _Rates extends Fake implements DioClient {
  @override
  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async =>
      Response<T>(
        requestOptions: RequestOptions(path: path),
        data: [
          {'currency': 'USD', 'nbtRate': 9.35},
          {'currency': 'RUB', 'nbtRate': 0.1126},
        ] as T,
      );
}

void main() {
  setUp(() => sl.registerSingleton<DioClient>(_Rates()));
  tearDown(() => sl.unregister<DioClient>());

  testWidgets('should show a rate as exactly as the bank gives it',
      (tester) async {
    await pumpPageWithTheme(
      tester,
      const CurrenciesPage(),
      brightness: Brightness.light,
      size: const Size(412, 1400),
    );

    expect(find.text('0,1126 TJS'), findsOneWidget);
    expect(find.text('9,35 TJS'), findsWidgets);
  });
}
