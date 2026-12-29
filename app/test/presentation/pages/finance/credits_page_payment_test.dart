import 'package:dio/dio.dart' show Options, RequestOptions, Response;
import 'package:dukonpro/core/network/dio_client.dart';
import 'package:dukonpro/injection.dart';
import 'package:dukonpro/l10n/app_localizations.dart';
import 'package:dukonpro/presentation/pages/finance/credits_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _Dio extends Fake implements DioClient {
  int loads = 0;

  @override
  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    loads++;
    return Response<T>(
      requestOptions: RequestOptions(path: path),
      data: {
        'receivables': {
          'totalAmount': 50,
          'count': 1,
          'customers': [
            {'id': 'c1', 'name': 'Алишер', 'phone': '+992900000001', 'debt': 50},
          ],
        },
        'payables': {
          'totalAmount': 70,
          'count': 1,
          'suppliers': [
            {'id': 's1', 'name': 'Склад', 'phone': '', 'debt': 70},
          ],
        },
      } as T,
    );
  }
}

// The dialog here never worked: a customer pays off a particular receipt, and
// it had none to send. The debts screens know the receipts.
void main() {
  late _Dio dio;
  Object? opened;

  setUp(() {
    dio = _Dio();
    opened = null;
    sl.registerSingleton<DioClient>(dio);
  });
  tearDown(() => sl.unregister<DioClient>());

  Future<void> open(WidgetTester tester) async {
    Widget detail(BuildContext context, GoRouterState state) {
      opened = (state.uri.path, state.extra);
      return Scaffold(appBar: AppBar(leading: const BackButton()));
    }

    await tester.pumpWidget(MaterialApp.router(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('ru'),
      routerConfig: GoRouter(
        initialLocation: '/credits',
        routes: [
          GoRoute(
              path: '/credits',
              builder: (_, _) => const CreditsPage(storeId: 'store-1')),
          GoRoute(path: '/debts/customer', builder: detail),
          GoRoute(path: '/debts/supplier', builder: detail),
        ],
      ),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('should open the receipts a customer owes for', (tester) async {
    await open(tester);

    await tester.tap(find.text('Алишер'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Принять платёж'));
    await tester.pumpAndSettle();

    final (path, extra) = opened! as (String, Object?);
    expect(path, '/debts/customer');
    expect(extra, {
      'storeId': 'store-1',
      'customerId': 'c1',
      'customerName': 'Алишер',
      'customerPhone': '+992900000001',
    });

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(dio.loads, 2, reason: 'the debt has changed meanwhile');
  });

  testWidgets('should open the debt to a supplier', (tester) async {
    await open(tester);

    await tester.tap(find.byType(Tab).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Склад'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.payment_outlined));
    await tester.pumpAndSettle();

    final (path, extra) = opened! as (String, Object?);
    expect(path, '/debts/supplier');
    expect(extra,
        {'storeId': 'store-1', 'supplierId': 's1', 'supplierName': 'Склад'});
  });
}
