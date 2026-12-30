import 'package:dio/dio.dart';
import 'package:dukonpro/core/network/dio_client.dart';
import 'package:dukonpro/core/network/network_info.dart';
import 'package:dukonpro/data/datasources/remote/finance_remote_datasource.dart';
import 'package:dukonpro/data/datasources/remote/product_remote_datasource.dart';
import 'package:dukonpro/data/datasources/remote/sale_remote_datasource.dart';
import 'package:dukonpro/data/models/product_model.dart';
import 'package:dukonpro/data/models/sale_item_model.dart';
import 'package:dukonpro/data/models/stock_movement_model.dart';
import 'package:dukonpro/data/repositories/stock_repository_impl.dart';
import 'package:dukonpro/data/sync/sync_queue.dart';
import 'package:dukonpro/domain/entities/z_report.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockDioClient extends Mock implements DioClient {}

class _MockNetworkInfo extends Mock implements NetworkInfo {}

class _MockSyncQueue extends Mock implements SyncQueue {}

const _at = '2026-12-30T10:00:00.000Z';

const _rice = {
  'id': 'rice',
  'storeId': 'store',
  'name': 'Рис',
  'unit': 'KG',
  'sellPrice': 12.5,
  'quantity': 10.5,
  'minQuantity': 0.75,
  'createdAt': _at,
};

const _line = {
  'id': 'line',
  'saleId': 'sale',
  'productId': 'rice',
  'productName': 'Рис',
  'unit': 'KG',
  'quantity': 1.5,
  'refundedQuantity': 0.5,
  'unitPrice': 12.5,
  'total': 18.75,
};

const _move = {
  'id': 'move',
  'productId': 'rice',
  'type': 'PURCHASE',
  'quantity': 10.5,
  'createdAt': _at,
};

/// Every answer that carries a quantity used to be cut to a whole number, or
/// not read at all.
void main() {
  late _MockDioClient dio;

  setUp(() => dio = _MockDioClient());

  void answer(Object data) {
    final response = Response<dynamic>(
      requestOptions: RequestOptions(path: ''),
      data: data,
    );
    when(() => dio.get<dynamic>(any(),
            queryParameters: any(named: 'queryParameters')))
        .thenAnswer((_) async => response);
    when(() => dio.get<dynamic>(any())).thenAnswer((_) async => response);
    when(() => dio.post<dynamic>(any(), data: any(named: 'data')))
        .thenAnswer((_) async => response);
  }

  test('should read the stock of a weighed product', () async {
    answer(_rice);

    final rice = await ProductRemoteDatasourceImpl(dioClient: dio)
        .getProduct('store', 'rice');

    expect((rice.quantity, rice.minQuantity), (10.5, 0.75));
  });

  test('should read the lines of a sale with their units', () async {
    answer({
      'id': 'sale',
      'storeId': 'store',
      'receiptNo': 'R-1',
      'subtotal': 18.75,
      'total': 18.75,
      'paymentType': 'CASH',
      'paidAmount': 18.75,
      'createdAt': _at,
      'items': [
        _line,
        // The list of sales leaves most of it out.
        {'id': 'old', 'productName': 'Лампа', 'quantity': 2, 'total': 10},
      ],
    });

    final sale = await SaleRemoteDatasourceImpl(dioClient: dio)
        .getSale('store', 'sale');

    final [rice, lamp] = sale.items;
    expect((rice.quantity, rice.refundedQuantity, rice.refundableQuantity),
        (1.5, 0.5, 1.0));
    expect((rice.unit, lamp.unit), ('KG', 'PCS'));
    expect((lamp.quantity, lamp.unitPrice), (2, 5));
  });

  test('should read stock movements, sent or waiting to be sent', () async {
    final network = _MockNetworkInfo();
    final queue = _MockSyncQueue();
    final stock = StockRepositoryImpl(
        dioClient: dio, networkInfo: network, syncQueue: queue);
    when(() => queue.enqueue(
          entityType: any(named: 'entityType'),
          entityId: any(named: 'entityId'),
          operation: any(named: 'operation'),
          payload: any(named: 'payload'),
        )).thenAnswer((_) async => 1);
    answer(_move);

    for (final online in [true, false]) {
      when(() => network.isConnected).thenAnswer((_) async => online);
      final move = await stock.createStockMovement(
          'store', 'rice', {'type': 'PURCHASE', 'quantity': 10.5});
      expect(move.quantity, 10.5, reason: 'online: $online');
    }
  });

  test('should read what sold best with its unit', () async {
    answer({
      'topProducts': [
        {
          'productId': 'rice',
          'productName': 'Рис',
          'unit': 'KG',
          'totalQuantity': 1.5,
          'totalRevenue': 18.75,
        },
      ],
    });

    final best = (await FinanceRemoteDatasourceImpl(dioClient: dio)
            .getDashboard('store'))
        .topProducts
        .single;

    expect((best.quantity, best.unit), (1.5, 'KG'));
  });

  test('should keep the unit of what a shift sold', () {
    final report = ZReport.fromJson({
      'shift': {'openedAt': _at, 'closedAt': _at},
      'topProducts': [
        {
          'productName': 'Рис',
          'unit': 'KG',
          'quantitySold': 1.5,
          'totalRevenue': 18.75,
        },
      ],
    });

    expect(report.topProducts.single,
        {'name': 'Рис', 'quantity': 1.5, 'unit': 'KG', 'total': 18.75});
  });

  test('should read fractions in the models too', () {
    expect(ProductModel.fromJson(_rice).toEntity().quantity, 10.5);
    expect(SaleItemModel.fromJson(_line).toEntity().quantity, 1.5);
    expect(SaleItemModel.fromJson(_line).toEntity().unit, 'KG');
    expect(StockMovementModel.fromJson(_move).toEntity().quantity, 10.5);
  });
}
