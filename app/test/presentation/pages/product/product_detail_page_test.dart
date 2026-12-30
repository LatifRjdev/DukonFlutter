import 'package:bloc_test/bloc_test.dart';
import 'package:dio/dio.dart';
import 'package:dukonpro/core/network/dio_client.dart';
import 'package:dukonpro/domain/entities/product.dart';
import 'package:dukonpro/injection.dart';
import 'package:dukonpro/l10n/app_localizations.dart';
import 'package:dukonpro/presentation/blocs/pos/cart_bloc.dart';
import 'package:dukonpro/presentation/blocs/pos/cart_event.dart';
import 'package:dukonpro/presentation/blocs/pos/cart_state.dart';
import 'package:dukonpro/presentation/blocs/product/product_list_bloc.dart';
import 'package:dukonpro/presentation/blocs/product/product_list_event.dart';
import 'package:dukonpro/presentation/blocs/product/product_list_state.dart';
import 'package:dukonpro/presentation/blocs/store/store_bloc.dart';
import 'package:dukonpro/presentation/blocs/subscription/subscription_bloc.dart';
import 'package:dukonpro/presentation/blocs/subscription/subscription_event.dart';
import 'package:dukonpro/presentation/blocs/subscription/subscription_state.dart';
import 'package:dukonpro/presentation/pages/product/product_detail_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../../fixtures/mock_blocs.dart';

class MockCartBloc extends MockBloc<CartEvent, CartState> implements CartBloc {}

class MockProductListBloc extends MockBloc<ProductListEvent, ProductListState>
    implements ProductListBloc {}

class MockSubscriptionBloc
    extends MockBloc<SubscriptionEvent, SubscriptionState>
    implements SubscriptionBloc {}

class _Dio extends Mock implements DioClient {}

Product _tea({
  double quantity = 20,
  double costPrice = 10.25,
  String unit = 'PCS',
}) => Product(
      id: 'p1',
      storeId: 'test-store-id',
      name: 'Чай',
      sellPrice: 20,
      costPrice: costPrice,
      quantity: quantity,
      minQuantity: unit == 'PCS' ? 0 : 0.75,
      unit: unit,
      createdAt: DateTime.utc(2026),
    );

void main() {
  late _Dio dio;
  late MockProductListBloc listBloc;
  late List<Map<String, dynamic>> movements;

  setUpAll(() => registerFallbackValue(ProductListLoadMore()));

  setUp(() {
    dio = _Dio();
    listBloc = MockProductListBloc();
    when(() => listBloc.state).thenReturn(ProductListInitial());
    movements = [];
    sl.registerSingleton<DioClient>(dio);
    when(() => dio.get<Map<String, dynamic>>(any(),
            queryParameters: any(named: 'queryParameters')))
        .thenAnswer((_) async => Response(
              requestOptions: RequestOptions(),
              data: {'data': movements},
            ));
  });

  tearDown(() => sl.reset());

  Future<void> pump(WidgetTester tester,
      {Product? received, Product? product}) async {
    await tester.binding.setSurfaceSize(const Size(400, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = MockStoreBloc();
    when(() => store.state).thenReturn(fakeStoreLoaded());
    final cart = MockCartBloc();
    when(() => cart.state).thenReturn(const CartState());
    final subscription = MockSubscriptionBloc();
    when(() => subscription.state).thenReturn(SubscriptionInitial());
    final router = GoRouter(
      initialLocation: '/products/p1',
      initialExtra: product ?? _tea(),
      routes: [
        GoRoute(
          path: '/products/:id',
          builder: (_, state) => const ProductDetailPage(productId: 'p1'),
        ),
        GoRoute(
          path: '/stock/intake',
          builder: (context, _) => Scaffold(
            body: TextButton(
              onPressed: () => context.pop(received),
              child: const Text('received'),
            ),
          ),
        ),
      ],
    );
    await tester.pumpWidget(MultiBlocProvider(
      providers: [
        BlocProvider<StoreBloc>.value(value: store),
        BlocProvider<CartBloc>.value(value: cart),
        BlocProvider<ProductListBloc>.value(value: listBloc),
        BlocProvider<SubscriptionBloc>.value(value: subscription),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('ru'),
      ),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('should show the stock and the movements of what is weighed',
      (tester) async {
    movements = [
      {'type': 'PURCHASE', 'quantity': 10.5},
      {'type': 'SALE', 'quantity': 1.5},
    ];
    await pump(tester, product: _tea(quantity: 9, unit: 'KG'));

    expect(find.text('Текущий остаток: 9 кг'), findsOneWidget);
    expect(find.text('Минимальный: 0,75 кг'), findsOneWidget);
    expect(find.text('+10,5'), findsOneWidget);
    expect(find.text('-1,5'), findsOneWidget);
  });

  testWidgets('should name every kind of movement and its direction',
      (tester) async {
    movements = [
      {'type': 'PURCHASE', 'quantity': 11},
      {'type': 'SALE', 'quantity': 12},
      {'type': 'RETURN', 'quantity': 13},
      {'type': 'ADJUSTMENT', 'quantity': -14},
      {'type': 'ADJUSTMENT', 'quantity': 15},
      {'type': 'WRITE_OFF', 'quantity': 16},
    ];
    await pump(tester);

    // "Приход" is also the button below.
    expect(find.text('Приход'), findsNWidgets(2));
    for (final text in [
      'Продано', 'Возврат от покупателя', 'Списание',
      '+11', '-12', '+13', '-14', '+15', '-16', //
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(find.text('Корректировка'), findsNWidgets(2));
  });

  testWidgets('should show the new stock and price after goods came in',
      (tester) async {
    final received = _tea(quantity: 40, costPrice: 12.5);
    await pump(tester, received: received);
    expect(find.textContaining('Текущий остаток: 20'), findsOneWidget);

    await tester.tap(find.text('Приход'));
    await tester.pumpAndSettle();
    movements = [
      {'type': 'PURCHASE', 'quantity': 20},
    ];
    await tester.tap(find.text('received'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Текущий остаток: 40'), findsOneWidget);
    expect(find.text('12,50 TJS'), findsOneWidget);
    expect(find.text('+20'), findsOneWidget);
  });
}
