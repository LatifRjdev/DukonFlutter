// The history stopped at the latest 20 sales, and its header added up only
// those. The page, bloc, repository and parser here are real; only HTTP is
// faked, because each side mocking the other is how this went unnoticed.
import 'package:dio/dio.dart';
import 'package:dukonpro/core/network/dio_client.dart';
import 'package:dukonpro/core/network/network_info.dart';
import 'package:dukonpro/data/datasources/local/sale_local_datasource.dart';
import 'package:dukonpro/data/datasources/remote/sale_remote_datasource.dart';
import 'package:dukonpro/data/repositories/sale_repository_impl.dart';
import 'package:dukonpro/data/sync/sync_queue.dart';
import 'package:dukonpro/presentation/blocs/sales/sales_history_bloc.dart';
import 'package:dukonpro/presentation/blocs/store/store_bloc.dart';
import 'package:dukonpro/presentation/pages/sales/sales_history_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../fixtures/mock_blocs.dart';
import '../../../helpers/golden_pump_helper.dart';

class _MockDio extends Mock implements DioClient {}

class _MockLocal extends Mock implements SaleLocalDatasource {}

class _MockNetwork extends Mock implements NetworkInfo {}

class _MockQueue extends Mock implements SyncQueue {}

void main() {
  late List<Map<String, dynamic>> requests;
  late bool online;
  late bool failNextPages;
  late int salesOnServer;
  int? brokenPage;
  Map<String, dynamic>? summary;

  setUp(() {
    requests = [];
    online = true;
    failNextPages = false;
    salesOnServer = 45;
    brokenPage = null;
    summary = {'count': 43, 'netRevenue': 426.5};
  });

  Map<String, dynamic> saleJson(int n) => {
        'id': 'sale-$n',
        'storeId': 's1',
        'receiptNo': 'R-$n',
        'subtotal': 10,
        'total': 10,
        'paidAmount': 10,
        'paymentType': 'CASH',
        'status': 'COMPLETED',
        'refundedAmount': 0,
        'createdAt': DateTime(2026, 12, 24).toUtc().toIso8601String(),
        'items': const [],
      };

  Future<void> open(WidgetTester tester, {Size? size}) async {
    final dio = _MockDio();
    when(() => dio.get<dynamic>(any(),
        queryParameters: any(named: 'queryParameters'))).thenAnswer((i) async {
      final query = i.namedArguments[#queryParameters] as Map<String, dynamic>;
      requests.add(query);
      final page = query['page'] as int;
      if (page > 1 && failNextPages) {
        throw DioException(
          requestOptions: RequestOptions(path: ''),
          type: DioExceptionType.connectionError,
        );
      }
      final from = (page - 1) * 20;
      return Response(
        requestOptions: RequestOptions(path: ''),
        statusCode: 200,
        data: <String, dynamic>{
          'data': [
            for (var n = from; n < from + 20 && n < salesOnServer; n++)
              page == brokenPage ? {'id': 'broken'} : saleJson(n + 1),
          ],
          'total': salesOnServer,
          'totalPages': (salesOnServer / 20).ceil(),
          'summary': ?summary,
        },
      );
    });
    final local = _MockLocal();
    when(() => local.saveSales(any())).thenAnswer((_) async {});
    when(() => local.getSales(any())).thenAnswer((_) async => []);
    final network = _MockNetwork();
    when(() => network.isConnected).thenAnswer((_) async => online);
    final storeBloc = MockStoreBloc();
    when(() => storeBloc.state).thenReturn(fakeStoreLoaded());

    await pumpPageWithTheme(
      tester,
      const SalesHistoryPage(),
      brightness: Brightness.light,
      size: size ?? const Size(390, 844),
      wrap: (child) => MultiBlocProvider(
        providers: [
          BlocProvider<StoreBloc>.value(value: storeBloc),
          BlocProvider(
            create: (_) => SalesHistoryBloc(
              saleRepository: SaleRepositoryImpl(
                remoteDatasource: SaleRemoteDatasourceImpl(dioClient: dio),
                localDatasource: local,
                networkInfo: network,
                syncQueue: _MockQueue(),
              ),
            ),
          ),
        ],
        child: child,
      ),
    );
  }

  final list = find.byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down);
  Future<void> scrollTo(WidgetTester tester, String text) =>
      tester.scrollUntilVisible(find.textContaining(text), 300,
          scrollable: list, maxScrolls: 60);
  List<int> pages() => [for (final r in requests) r['page'] as int];

  testWidgets('should load the next pages when scrolled to the end',
      (tester) async {
    await open(tester);
    expect(pages(), [1]);

    await scrollTo(tester, 'R-45');
    await tester.pumpAndSettle();

    expect(pages(), [1, 2, 3]);
  });

  testWidgets('should head the list with the whole period, not the loaded rows',
      (tester) async {
    await open(tester);
    expect(find.text('43 продажи  |  426,50 TJS'), findsOneWidget);
  });

  testWidgets('should add up the loaded rows when the API is older',
      (tester) async {
    summary = null;
    await open(tester);
    expect(find.text('20 продаж  |  200 TJS'), findsOneWidget);

    await scrollTo(tester, 'R-45');
    await tester.drag(list, const Offset(0, 10000));
    await tester.pumpAndSettle();
    expect(find.textContaining('45 продаж  |  450'), findsOneWidget);
  });

  testWidgets('should load on when the first page does not fill the screen',
      (tester) async {
    await open(tester, size: const Size(800, 3000));
    expect(pages(), containsAllInOrder([1, 2]));
  });

  testWidgets('should go on to the next page when one adds no rows',
      (tester) async {
    brokenPage = 2;
    await open(tester);
    await scrollTo(tester, 'R-45');
    expect(pages(), [1, 2, 3]);
  });

  testWidgets('should keep the rows and offer another try when a page fails',
      (tester) async {
    await open(tester);
    failNextPages = true;
    await scrollTo(tester, 'Загрузить ещё');
    await tester.pumpAndSettle();
    expect(pages(), [1, 2], reason: 'no hammering while it is down');

    failNextPages = false;
    await tester.tap(find.text('Загрузить ещё'));
    await scrollTo(tester, 'R-45');
    expect(find.textContaining('R-45'), findsOneWidget);
  });

  testWidgets('should ask for today when opened, as the selected chip says',
      (tester) async {
    await open(tester);
    final now = DateTime.now();
    expect(requests.single['dateFrom'],
        DateTime(now.year, now.month, now.day).toUtc().toIso8601String());
    // Open-ended: a phone clock that runs behind must not hide a new sale.
    expect(requests.single.containsKey('dateTo'), isFalse);
  });

  testWidgets('should include the whole last day of a picked range',
      (tester) async {
    await open(tester);
    await tester.tap(find.text('Выбрать'));
    await tester.pumpAndSettle();
    final now = DateTime.now();
    await tester.tap(find.text('${now.day}').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('${now.day}').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();

    final today = DateTime(now.year, now.month, now.day);
    expect(requests.last['dateFrom'], today.toUtc().toIso8601String());
    expect(
        requests.last['dateTo'],
        DateTime(now.year, now.month, now.day, 23, 59, 59, 999)
            .toUtc()
            .toIso8601String());
  });

  testWidgets('should apply every filter of the sheet at once', (tester) async {
    salesOnServer = 5;
    await open(tester);
    requests.clear();
    await tester.tap(find.byIcon(Icons.filter_list_outlined));
    await tester.pumpAndSettle();
    for (final chip in ['Карта', 'Выполнен']) {
      await tester.ensureVisible(find.text(chip));
      await tester.pumpAndSettle();
      await tester.tap(find.text(chip));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Применить'));
    await tester.pumpAndSettle();

    expect(requests.last['paymentType'], 'CARD');
    expect(requests.last['status'], 'COMPLETED');
    expect(requests.last['dateFrom'], isNotNull);
    expect(requests, hasLength(1));

    // A chip changes the period and leaves the rest alone.
    await tester.tap(find.text('Месяц'));
    await tester.pumpAndSettle();
    expect(requests.last['paymentType'], 'CARD');
    expect(requests.last['status'], 'COMPLETED');
  });
}
