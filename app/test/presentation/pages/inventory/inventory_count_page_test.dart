// The count never reached the server: the page read the line's own id where
// the API wants the product's, and names from a field that is not there. The
// fake answers with the shapes InventoryCountsService really returns.
import 'package:bloc_test/bloc_test.dart';
import 'package:dio/dio.dart' show Options, RequestOptions, Response;
import 'package:dukonpro/core/network/dio_client.dart';
import 'package:dukonpro/injection.dart';
import 'package:dukonpro/l10n/app_localizations.dart';
import 'package:dukonpro/presentation/blocs/product/product_list_bloc.dart';
import 'package:dukonpro/presentation/blocs/product/product_list_event.dart';
import 'package:dukonpro/presentation/blocs/product/product_list_state.dart';
import 'package:dukonpro/presentation/pages/inventory/inventory_count_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockProductListBloc extends MockBloc<ProductListEvent, ProductListState>
    implements ProductListBloc {}

class _FakeServer extends Fake implements DioClient {
  /// Stock now. A test lowers it to stand for a sale during the count.
  final stock = <String, num>{'bread': 10, 'milk': 5};
  final expected = <String, num>{'bread': 10, 'milk': 5};
  final units = {'bread': 'PCS', 'milk': 'PCS'};
  final sent = <(String, num)>[];
  bool offline = false;
  int applied = 0;

  Map<String, dynamic> get _count => {
        'id': 'count-1',
        'items': [
          for (final (id, name) in [('bread', 'Хлеб'), ('milk', 'Молоко')])
            {
              'id': 'line-$id',
              'productId': id,
              'expectedQty': expected[id],
              'actualQty': null,
              'product': {
                'id': id,
                'name': name,
                'barcode': '10$id',
                'unit': units[id],
              },
            },
        ],
      };

  Response<T> _ok<T>(Object? data) =>
      Response(requestOptions: RequestOptions(), data: data as T);

  @override
  Future<Response<T>> get<T>(String path,
          {Map<String, dynamic>? queryParameters, Options? options}) async =>
      _ok(_count);

  @override
  Future<Response<T>> post<T>(String path,
      {dynamic data,
      Map<String, dynamic>? queryParameters,
      Options? options}) async {
    if (path.endsWith('/apply')) applied++;
    return _ok(_count);
  }

  @override
  Future<Response<T>> put<T>(String path,
      {dynamic data,
      Map<String, dynamic>? queryParameters,
      Options? options}) async {
    if (offline) throw Exception('offline');
    for (final item in (data as Map)['items'] as List) {
      final id = item['productId'] as String;
      if (!stock.containsKey(id)) throw Exception('not in this count: $id');
      sent.add((id, item['actualQty'] as num));
      expected[id] = stock[id]!;
    }
    return _ok(_count);
  }
}

void main() {
  late _FakeServer server;
  late _MockProductListBloc productList;

  setUp(() {
    server = _FakeServer();
    productList = _MockProductListBloc();
    sl.registerSingleton<DioClient>(server);
  });
  tearDown(() => sl.unregister<DioClient>());

  Future<void> startCount(WidgetTester tester) async {
    await tester.pumpWidget(BlocProvider<ProductListBloc>.value(
      value: productList,
      child: const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: Locale('ru'),
        home: InventoryCountPage(storeId: 's1'),
      ),
    ));
    await tester.tap(find.text('Начать инвентаризацию'));
    await tester.pumpAndSettle();
  }

  testWidgets('should send a line as soon as the next one is touched',
      (tester) async {
    await startCount(tester);
    expect(find.text('Хлеб'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, '8');
    expect(server.sent, isEmpty);
    await tester.tap(find.byType(TextFormField).last);
    await tester.pumpAndSettle();

    expect(server.sent, [('bread', 8)]);
  });

  testWidgets('should count milk by the litre', (tester) async {
    server.units['milk'] = 'L';
    server.stock['milk'] = server.expected['milk'] = 10.5;
    await startCount(tester);
    final milk = find.byType(TextFormField).last;
    expect(find.text('Ожидается: 10,5 л'), findsOneWidget);
    expect(find.text('Ожидается: 10 шт'), findsOneWidget);
    expect(find.text('10,5'), findsOneWidget);

    // Leaving the line as it is used to count 11.
    await tester.tap(milk);
    await tester.pump();
    await tester.tap(find.byType(TextFormField).first);
    await tester.pumpAndSettle();
    expect(server.sent, [('milk', 10.5)]);

    await tester.enterText(milk, '9,125');
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();
    expect(server.sent.last, ('milk', 9.125));
    expect(find.text('Результаты'), findsOneWidget);
    expect(find.text('Молоко'), findsOneWidget);
    expect(find.text('л'), findsOneWidget);
    expect(find.text('10,5'), findsOneWidget);
    expect(find.text('9,125'), findsOneWidget);
    expect(find.text('-1,375'), findsOneWidget);
  });

  // Cut off from the left, 1234,567 reads as 34,567.
  testWidgets('should show every digit of a long weight on a narrow phone',
      (tester) async {
    tester.view.physicalSize = const Size(320, 711);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    server.units['milk'] = 'L';
    await startCount(tester);

    final milk = find.byType(TextFormField).last;
    await tester.enterText(milk, '1234,567');
    await tester.pump();

    final field = tester.state<EditableTextState>(
        find.descendant(of: milk, matching: find.byType(EditableText)));
    expect(field.renderEditable.maxScrollExtent, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('should refuse a fraction instead of counting ten times more',
      (tester) async {
    await startCount(tester);

    await tester.enterText(find.byType(TextFormField).first, '1,5');
    await tester.tap(find.byType(TextFormField).last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Только целое число'), findsOneWidget);
    expect(server.sent, isEmpty);
    await tester.pumpAndSettle();
  });

  testWidgets('should compare with the stock at the time of counting',
      (tester) async {
    await startCount(tester);
    server.stock['bread'] = 7; // three sold before anyone got to that shelf
    await tester.enterText(find.byType(TextFormField).first, '7');
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();

    expect(find.text('Результаты'), findsOneWidget);
    expect(find.text('+0'), findsOneWidget);
    // Nobody counted the milk, so it is not part of the result.
    expect(find.text('Молоко'), findsNothing);
    expect(server.sent, [('bread', 7)]);

    const reload = ProductListLoadRequested(storeId: 's1');
    verifyNever(() => productList.add(reload));
    await tester.tap(find.text('Применить'));
    await tester.pumpAndSettle();
    expect(server.applied, 1);
    // The list behind still has the stock from before the count.
    verify(() => productList.add(reload)).called(1);
  });

  testWidgets('should keep a line that did not get through and send it on save',
      (tester) async {
    await startCount(tester);
    server.offline = true;
    await tester.enterText(find.byType(TextFormField).first, '8');
    await tester.tap(find.byType(TextFormField).last);
    await tester.pumpAndSettle();
    expect(server.sent, isEmpty);
    expect(find.byIcon(Icons.cloud_upload_outlined), findsOneWidget);

    server.offline = false;
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();
    // The milk was focused, which counts it with its number unchanged.
    expect(server.sent, unorderedEquals([('bread', 8), ('milk', 5)]));
    expect(find.text('Результаты'), findsOneWidget);
  });

  testWidgets('should not move on when nothing was counted', (tester) async {
    await startCount(tester);
    await tester.tap(find.text('Сохранить'));
    await tester.pump();

    expect(find.textContaining('хотя бы один товар'), findsOneWidget);
    expect(find.text('Результаты'), findsNothing);
  });
}
