// What deliveries.service.ts answers: the receipt, the customer and the sum
// are those of the sale, under `sale`.
import 'package:dio/dio.dart' show Options, RequestOptions, Response;
import 'package:dukonpro/core/network/dio_client.dart';
import 'package:dukonpro/injection.dart';
import 'package:dukonpro/presentation/pages/delivery/create_delivery_page.dart';
import 'package:dukonpro/presentation/pages/delivery/delivery_detail_page.dart';
import 'package:dukonpro/presentation/pages/delivery/delivery_list_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/golden_pump_helper.dart';

class _Server extends Fake implements DioClient {
  Map<String, dynamic>? customer = {'id': 'c1', 'name': 'Фаррух'};

  Map<String, dynamic> get _delivery => {
        'id': 'ec406a6c',
        'saleId': 's1',
        'address': 'ул. Рудаки, 10',
        'status': 'NEW',
        'createdAt': '2026-12-29T10:00:00.000Z',
        'sale': {
          'id': 's1',
          'receiptNo': 'R-000007',
          'total': 14.5,
          'customer': customer,
          'items': [
            {
              'productName': 'Хлеб',
              'quantity': 3,
              'unitPrice': 4,
              'discount': 1,
              'total': 11,
            },
            {
              'productName': 'Чай',
              'unit': 'KG',
              'quantity': 0.35,
              'unitPrice': 3.5,
              'discount': 0,
              'total': 3.5,
            },
          ],
        },
      };

  @override
  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    final Object data;
    if (path.endsWith('/deliveries')) {
      data = {
        'data': [_delivery],
        'total': 1,
      };
    } else if (path.endsWith('/sales')) {
      data = {
        'data': [
          {'id': 's1', 'receiptNo': 'R-000007', 'total': 14.5, 'customer': customer},
          {'id': 's2', 'receiptNo': 'R-000008', 'total': 20, 'customer': null},
        ],
      };
    } else if (path.endsWith('/staff')) {
      data = <Map<String, dynamic>>[];
    } else {
      data = _delivery;
    }
    return Response<T>(
      requestOptions: RequestOptions(path: path),
      data: data as T,
    );
  }
}

void main() {
  late _Server server;

  setUp(() => sl.registerSingleton<DioClient>(server = _Server()));
  tearDown(() => sl.unregister<DioClient>());

  Future<void> open(WidgetTester tester, Widget page) => pumpPageWithTheme(
        tester,
        page,
        brightness: Brightness.light,
        size: const Size(412, 1200),
      );

  testWidgets('should name the receipt, the customer and the sum in the list',
      (tester) async {
    await open(tester, const DeliveryListPage(storeId: 'store-1'));

    expect(find.text('R-000007'), findsOneWidget);
    expect(find.text('Фаррух'), findsOneWidget);
    expect(find.text('14,50 TJS'), findsOneWidget);
  });

  testWidgets('should show what is being delivered', (tester) async {
    await open(
      tester,
      const DeliveryDetailPage(storeId: 'store-1', deliveryId: 'ec406a6c'),
    );

    expect(find.text('R-000007'), findsOneWidget);
    expect(find.text('Фаррух'), findsOneWidget);
    expect(find.text('Хлеб'), findsOneWidget);
    expect(find.text('3 шт'), findsOneWidget);
    expect(find.text('0,35 кг'), findsOneWidget);
    expect(find.text('11 TJS'), findsOneWidget);
    expect(find.text('14,50 TJS'), findsOneWidget);
  });

  testWidgets('should say so when the sale has no customer', (tester) async {
    server.customer = null;
    await open(tester, const DeliveryListPage(storeId: 'store-1'));

    expect(find.text('Без клиента'), findsOneWidget);
  });

  testWidgets('should tell the orders apart when one is chosen',
      (tester) async {
    await open(tester, const CreateDeliveryPage(storeId: 'store-1'));

    await tester.tap(find.byType(DropdownButton<String>).first);
    await tester.pumpAndSettle();

    expect(find.text('R-000007 · Фаррух · 14,50 TJS'), findsWidgets);
    expect(find.text('R-000008 · 20 TJS'), findsWidgets);
  });
}
