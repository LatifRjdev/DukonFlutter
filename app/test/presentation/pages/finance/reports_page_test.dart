import 'package:dio/dio.dart';
import 'package:dukonpro/core/network/dio_client.dart';
import 'package:dukonpro/injection.dart';
import 'package:dukonpro/presentation/blocs/store/store_bloc.dart';
import 'package:dukonpro/presentation/pages/finance/reports_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../fixtures/mock_blocs.dart';
import '../../../helpers/golden_pump_helper.dart';

// Regression test for the 2026-09-21 manual QA finding: ReportsPage calls
// DioClient directly rather than going through a datasource with its own
// error mapping, so a raw DioException (e.g. 403 "Subscription is EXPIRED")
// used to reach mapErrorToAppMessage() unconverted and fall through to the
// same generic "Не удалось выполнить операцию" shown for every failure —
// network, 400, 403, 500 — with no way to tell a permanent failure from a
// transient one worth retrying. Fixed by converting DioException the same
// way every other remote datasource in the app does before mapping it.
class _Fake403DioClient extends Fake implements DioClient {
  @override
  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    throw DioException(
      requestOptions: RequestOptions(path: path),
      response: Response(
        requestOptions: RequestOptions(path: path),
        statusCode: 403,
        data: {'message': 'Subscription is EXPIRED'},
      ),
      type: DioExceptionType.badResponse,
    );
  }
}

// More expenses than one answer carries.
class _PagedExpensesDio extends Fake implements DioClient {
  @override
  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    final page = int.parse('${queryParameters?['page'] ?? 1}');
    return Response<T>(
      requestOptions: RequestOptions(path: path),
      data: (path.endsWith('/expenses')
          ? {
              'data': [
                {'category': 'RENT', 'amount': page == 1 ? 100 : 20.5},
              ],
              'total': 2,
              'totalPages': 2,
            }
          : <String, dynamic>{}) as T,
    );
  }
}

// What GET /stores/:id/reports/* answers (reports.service.ts).
class _ReportsDio extends Fake implements DioClient {
  @override
  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    final data = switch (path.split('/').last) {
      'sales' => {
          'byDate': [
            {
              'date': '2025-03-07T00:00:00.000Z',
              'count': 3,
              'revenue': 74.5,
              'avgCheck': 24.83,
            },
          ],
        },
      'products' => {
          'topByQuantity': [
            {
              'productId': 'p1',
              'productName': 'Хлеб',
              'totalQty': 12,
              'totalRevenue': 42,
            },
          ],
          'topByRevenue': [
            {
              'productId': 'p2',
              'productName': 'Рис',
              'unit': 'KG',
              'totalQty': 2.5,
              'totalRevenue': 1024,
            },
            {
              'productId': 'p1',
              'productName': 'Хлеб',
              'totalQty': 12,
              'totalRevenue': 42,
            },
          ],
          'deadStock': [
            {'id': 'p3', 'name': 'Чай', 'quantity': 12, 'sellPrice': 20},
          ],
          'totalStockValue': 1576.1,
        },
      'staff' => {
          'byStaff': [
            {
              'staffId': 's1',
              'staffName': 'Зарина',
              'role': 'CASHIER',
              'salesCount': 7,
              'totalRevenue': 300.5,
              'avgCheck': 42.93,
            },
          ],
        },
      _ => <String, dynamic>{},
    };
    return Response<T>(
      requestOptions: RequestOptions(path: path),
      data: data as T,
    );
  }
}

void main() {
  late MockStoreBloc storeBloc;

  setUp(() {
    storeBloc = MockStoreBloc();
    when(() => storeBloc.state).thenReturn(fakeStoreLoaded());

    if (sl.isRegistered<DioClient>()) sl.unregister<DioClient>();
    sl.registerSingleton<DioClient>(_Fake403DioClient());
  });

  tearDown(() {
    if (sl.isRegistered<DioClient>()) sl.unregister<DioClient>();
  });

  Widget page() => const ReportsPage(storeId: 'test-store-id');

  Widget wrapWithBlocs(Widget child) =>
      BlocProvider<StoreBloc>.value(value: storeBloc, child: child);

  testWidgets(
      'shows "Недостаточно прав" for a 403, not the generic fallback '
      'shown for every other error type', (tester) async {
    await pumpPageWithTheme(
      tester,
      page(),
      brightness: Brightness.light,
      wrap: wrapWithBlocs,
      size: const Size(412, 900),
    );
    tester.takeException();

    expect(find.textContaining('Недостаточно прав'), findsWidgets);
    expect(find.textContaining('Не удалось выполнить операцию'), findsNothing);
  });

  testWidgets('should add up every expense of the period, not the first page',
      (tester) async {
    sl
      ..unregister<DioClient>()
      ..registerSingleton<DioClient>(_PagedExpensesDio());
    await pumpPageWithTheme(
      tester,
      page(),
      brightness: Brightness.light,
      wrap: wrapWithBlocs,
      size: const Size(412, 900),
    );

    await tester.tap(find.widgetWithText(Tab, 'Расходы'));
    await tester.pumpAndSettle();

    expect(find.textContaining('120,50'), findsWidgets);
  });

  group('what the server sends', () {
    Future<void> openTab(WidgetTester tester, String? tab) async {
      sl
        ..unregister<DioClient>()
        ..registerSingleton<DioClient>(_ReportsDio());
      await pumpPageWithTheme(
        tester,
        page(),
        brightness: Brightness.light,
        wrap: wrapWithBlocs,
        size: const Size(412, 1400),
      );
      if (tab != null) {
        await tester.ensureVisible(find.widgetWithText(Tab, tab));
        await tester.tap(find.widgetWithText(Tab, tab));
      }
      await tester.pumpAndSettle();
    }

    testWidgets('should write the day of the sales the usual way',
        (tester) async {
      await openTab(tester, null);

      expect(find.text('07.03.2025'), findsOneWidget);
      expect(find.textContaining('T00:00'), findsNothing);
    });

    testWidgets('should show the best sellers and what the stock is worth',
        (tester) async {
      await openTab(tester, 'Товары');

      expect(find.text('1\u00a0576,10 TJS'), findsOneWidget);
      expect(find.text('Рис'), findsOneWidget);
      expect(find.text('2,5 кг'), findsOneWidget);
      expect(find.text('1\u00a0024 TJS'), findsOneWidget);
      expect(find.text('Чай'), findsOneWidget);
      expect(find.text('12 шт'), findsNWidgets(2)); // sold, and left unsold
    });

    testWidgets('should show what each employee sold', (tester) async {
      await openTab(tester, 'Сотрудники');

      expect(find.text('Нет данных'), findsNothing);
      expect(find.textContaining('Зарина'), findsWidgets);
      expect(find.textContaining('300,50 TJS'), findsWidgets);
    });
  });
}
