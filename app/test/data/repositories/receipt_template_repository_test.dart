import 'dart:async';

import 'package:dio/dio.dart' show RequestOptions, Response;
import 'package:dukonpro/core/network/dio_client.dart';
import 'package:dukonpro/data/repositories/receipt_template_repository_impl.dart';
import 'package:dukonpro/domain/entities/receipt_template.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Dio extends Mock implements DioClient {}

void main() {
  const path = '/stores/store-1/receipt-template';
  const template = ReceiptTemplate(
    header: 'Дукони Алишер',
    footer: 'Ташаккур!',
    fontSize: ReceiptFontSize.large,
    paper: ReceiptPaper.mm58,
    showDate: false,
    showCashier: false,
    showDiscount: false,
  );
  const json = {
    'header': 'Дукони Алишер',
    'footer': 'Ташаккур!',
    'fontSize': 'large',
    'paperWidth': '58mm',
    'showDate': false,
    'showCashier': false,
    'showDiscount': false,
  };

  late _Dio dio;
  late ReceiptTemplateRepositoryImpl repository;

  Response<dynamic> answer(dynamic data) =>
      Response(requestOptions: RequestOptions(path: path), data: data);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    dio = _Dio();
    repository = ReceiptTemplateRepositoryImpl(
      dioClient: dio,
      prefs: await SharedPreferences.getInstance(),
    );
  });

  // Every save was refused: the app and the server named the fields
  // differently.
  test('should use the names the server knows', () async {
    when(() => dio.put(path, data: any(named: 'data')))
        .thenAnswer((_) async => answer(json));
    when(() => dio.get(path)).thenAnswer((_) async => answer(json));

    await repository.save('store-1', template);

    expect(verify(() => dio.put(path, data: captureAny(named: 'data')))
        .captured
        .single, json);
    expect(await repository.load('store-1'), template);
  });

  test('should fall back to the usual look for what was never set', () async {
    when(() => dio.get(path)).thenAnswer((_) async => answer({
          'storeName': '',
          'header': '',
          'footer': '',
          'showLogo': true,
        }));

    expect(await repository.load('store-1'), const ReceiptTemplate());
  });

  test('should print with the last known template when there is no network',
      () async {
    when(() => dio.put(path, data: any(named: 'data')))
        .thenAnswer((_) async => answer(json));
    await repository.save('store-1', template);
    when(() => dio.get(path)).thenThrow(Exception('offline'));

    expect(await repository.current('store-1'), template);
    // Another store has its own.
    when(() => dio.get('/stores/store-2/receipt-template'))
        .thenThrow(Exception('offline'));
    expect(await repository.current('store-2'), const ReceiptTemplate());
  });

  test('should not keep a receipt waiting for a server that does not answer',
      () async {
    when(() => dio.get(path)).thenAnswer((_) => Completer<Never>().future);

    expect(
      await repository
          .current('store-1')
          .timeout(ReceiptTemplateRepositoryImpl.patience * 2),
      const ReceiptTemplate(),
    );
  });
}
