// Regression coverage for SPEC.md #31: tapping delete on a discount used to
// delete it immediately with no confirmation step — a single accidental tap
// permanently destroyed data. This exercises the fix: a confirmation dialog
// (matching the shape already used for category deletion in
// categories_page.dart and product deletion in product_detail_page.dart)
// now gates the DELETE request.
import 'package:dio/dio.dart' show Options, Response, RequestOptions;
import 'package:dukonpro/core/network/dio_client.dart';
import 'package:dukonpro/injection.dart';
import 'package:dukonpro/l10n/app_localizations.dart';
import 'package:dukonpro/presentation/pages/settings/discounts_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeDioClient extends Fake implements DioClient {
  _FakeDioClient(this.discounts);

  final List<Map<String, dynamic>> discounts;
  int deleteCallCount = 0;
  final List<(String, Map<String, dynamic>)> saved = [];

  @override
  Future<Response<T>> post<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) =>
      put<T>(path, data: data);

  @override
  Future<Response<T>> put<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    saved.add((path, data as Map<String, dynamic>));
    return Response<T>(
      requestOptions: RequestOptions(path: path),
      statusCode: 200,
    );
  }

  String? lastDeletedPath;

  @override
  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    return Response<T>(
      requestOptions: RequestOptions(path: path),
      statusCode: 200,
      data: discounts as T,
    );
  }

  @override
  Future<Response<T>> delete<T>(
    String path, {
    dynamic data,
    Options? options,
  }) async {
    deleteCallCount++;
    lastDeletedPath = path;
    return Response<T>(
      requestOptions: RequestOptions(path: path),
      statusCode: 200,
    );
  }
}

void main() {
  late _FakeDioClient dioClient;

  final discount = {
    'id': 'disc-1',
    'name': 'Летняя скидка',
    'type': 'PERCENTAGE',
    'value': 10,
    'active': false,
    'condition': 'CART',
    'minTotal': 150,
  };

  setUp(() {
    dioClient = _FakeDioClient([discount]);
    if (sl.isRegistered<DioClient>()) {
      sl.unregister<DioClient>();
    }
    sl.registerSingleton<DioClient>(dioClient);
  });

  tearDown(() {
    if (sl.isRegistered<DioClient>()) {
      sl.unregister<DioClient>();
    }
  });

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('ru'),
        home: const DiscountsPage(storeId: 'test-store-id'),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
      'does not call DELETE until the confirm dialog\'s destructive button '
      'is tapped (SPEC.md #31)', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('Удалить скидку?'), findsOneWidget);
    expect(dioClient.deleteCallCount, 0);
  });

  testWidgets(
      'calls DELETE with the right discount after the destructive button '
      'is tapped (SPEC.md #31)', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Удалить'));
    await tester.pumpAndSettle();

    expect(dioClient.deleteCallCount, 1);
    expect(dioClient.lastDeletedPath, '/stores/test-store-id/discounts/disc-1');
  });

  testWidgets(
      'cancelling the confirm dialog closes it without calling DELETE '
      '(SPEC.md #31)', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Отмена'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(dioClient.deleteCallCount, 0);
  });

  testWidgets('should read a discount the way the server names it',
      (tester) async {
    await pumpApp(tester);

    expect(find.text('10%'), findsOneWidget);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    final (path, sent) = dioClient.saved.single;
    expect(path, '/stores/test-store-id/discounts/disc-1');
    expect(sent, {'active': true});
  });

  testWidgets('should stay a percentage with its smallest order when edited',
      (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    expect(find.text('150'), findsOneWidget);

    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();

    final sent = dioClient.saved.single.$2;
    expect(sent['type'], 'PERCENTAGE');
    expect(sent['value'], 10);
    expect(sent['minTotal'], 150);
    // Saving must not restart a discount that already runs.
    expect(sent, isNot(contains('startDate')));
  });

  testWidgets('should not create one that takes nothing off, or everything',
      (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    Future<void> create(String name, String value) async {
      await tester.enterText(find.byType(TextField).at(0), name);
      await tester.enterText(find.byType(TextField).at(1), value);
      await tester.tap(find.text('Создать'));
      await tester.pumpAndSettle();
    }

    await create('', '');
    await create('Летняя', '0');
    await create('Летняя', '150');
    expect(dioClient.saved, isEmpty);

    await create('Летняя', '15');
    expect(dioClient.saved.single.$2['value'], 15);
  });
}
