// Staff without `finances.view` must not see profit, purchase prices or the
// sections that would only answer 403.
import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dukonpro/core/network/network_info.dart';
import 'package:dukonpro/core/errors/app_message.dart';
import 'package:dukonpro/domain/entities/finance_summary.dart';
import 'package:dukonpro/domain/entities/store.dart';
import 'package:dukonpro/domain/entities/product.dart';
import 'package:dukonpro/presentation/blocs/store/store_state.dart';
import 'package:dukonpro/data/datasources/local/cart_local_datasource.dart';
import 'package:dukonpro/data/sync/sync_engine.dart';
import 'package:dukonpro/data/sync/sync_queue.dart';
import 'package:dukonpro/injection.dart';
import 'package:dukonpro/l10n/app_localizations.dart';
import 'package:dukonpro/presentation/blocs/category/category_bloc.dart';
import 'package:dukonpro/presentation/blocs/category/category_event.dart';
import 'package:dukonpro/presentation/blocs/category/category_state.dart';
import 'package:dukonpro/presentation/blocs/customer/customer_list_bloc.dart';
import 'package:dukonpro/presentation/blocs/customer/customer_list_event.dart';
import 'package:dukonpro/presentation/blocs/customer/customer_list_state.dart';
import 'package:dukonpro/presentation/blocs/dashboard/dashboard_bloc.dart';
import 'package:dukonpro/presentation/blocs/dashboard/dashboard_event.dart';
import 'package:dukonpro/presentation/blocs/dashboard/dashboard_state.dart';
import 'package:dukonpro/presentation/blocs/finance/finance_bloc.dart';
import 'package:dukonpro/presentation/blocs/finance/finance_event.dart';
import 'package:dukonpro/presentation/blocs/finance/finance_state.dart';
import 'package:dukonpro/presentation/blocs/pos/cart_bloc.dart';
import 'package:dukonpro/presentation/blocs/pos/cart_event.dart';
import 'package:dukonpro/presentation/blocs/pos/cart_state.dart';
import 'package:dukonpro/presentation/blocs/pos/checkout_bloc.dart';
import 'package:dukonpro/presentation/blocs/pos/checkout_event.dart';
import 'package:dukonpro/presentation/blocs/pos/checkout_state.dart';
import 'package:dukonpro/presentation/blocs/product/product_list_bloc.dart';
import 'package:dukonpro/presentation/blocs/product/product_list_event.dart';
import 'package:dukonpro/presentation/blocs/product/product_list_state.dart';
import 'package:dukonpro/presentation/blocs/store/store_bloc.dart';
import 'package:dukonpro/presentation/blocs/subscription/subscription_bloc.dart';
import 'package:dukonpro/presentation/blocs/subscription/subscription_event.dart';
import 'package:dukonpro/presentation/blocs/subscription/subscription_state.dart';
import 'package:dukonpro/presentation/pages/dashboard/home_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../fixtures/mock_blocs.dart';

// ── Bloc mocks ────────────────────────────────────────────────────────────────

class MockDashboardBloc extends MockBloc<DashboardEvent, DashboardState>
    implements DashboardBloc {}

class MockProductListBloc extends MockBloc<ProductListEvent, ProductListState>
    implements ProductListBloc {}

class MockCategoryBloc extends MockBloc<CategoryEvent, CategoryState>
    implements CategoryBloc {}

class MockCartBloc extends MockBloc<CartEvent, CartState>
    implements CartBloc {}

class MockCheckoutBloc extends MockBloc<CheckoutEvent, CheckoutState>
    implements CheckoutBloc {}

class MockFinanceBloc extends MockBloc<FinanceEvent, FinanceState>
    implements FinanceBloc {}

class MockCustomerListBloc
    extends MockBloc<CustomerListEvent, CustomerListState>
    implements CustomerListBloc {}

class _MockSubscriptionBloc
    extends MockBloc<SubscriptionEvent, SubscriptionState>
    implements SubscriptionBloc {}

const _featuresWithZakat = SubscriptionFeatures(
  hasReportsAll: false,
  hasExport: false,
  hasTelegram: false,
  hasAllPush: false,
  hasDelivery: false,
  hasInventory: false,
  hasZakat: true,
  hasInvestments: false,
  hasLoyalty: false,
  hasBatchProfitability: false,
  hasEcommerceIntegration: false,
);

const _subscriptionLoaded = SubscriptionLoaded(
  plan: 'BUSINESS',
  status: 'ACTIVE',
  limits: SubscriptionLimits(maxProducts: 500, maxStaff: 2, maxDiscounts: 0),
  features: _featuresWithZakat,
  payments: [],
  availablePlans: [],
);

// ── GetIt fakes for OfflineBanner ─────────────────────────────────────────────

class _FakeNetworkInfo implements NetworkInfo {
  @override
  Future<bool> get isConnected async => true;

  @override
  Stream<bool> get onConnectivityChanged => const Stream.empty();
}

class _FakeSyncEngine implements SyncEngine {
  @override
  Stream<SyncStatus> get syncStatus => const Stream.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSyncQueue implements SyncQueue {
  @override
  Future<int> pendingCount() async => 0;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Fake CartLocalDatasource that always reports "nothing saved" so the
/// CartRestorePrompt is a no-op in golden tests. Bypasses the real
/// constructor (which needs SharedPreferences) by extending and
/// overriding only the methods the prompt touches.
class _FakeCartLocalDatasource implements CartLocalDatasource {
  @override
  ({CartState state, DateTime savedAt})? load() => null;

  @override
  Future<void> save(CartState state) async {}

  @override
  Future<void> clear() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// ── Tests ─────────────────────────────────────────────────────────────────────

class _AnyFinanceEvent extends Fake implements FinanceEvent {}

void main() {
  late MockStoreBloc storeBloc;
  late MockDashboardBloc dashboardBloc;
  late MockProductListBloc productListBloc;
  late MockCategoryBloc categoryBloc;
  late MockCartBloc cartBloc;
  late MockCheckoutBloc checkoutBloc;
  late MockFinanceBloc financeBloc;
  late MockCustomerListBloc customerListBloc;
  late _MockSubscriptionBloc subscriptionBloc;

  setUpAll(() => registerFallbackValue(_AnyFinanceEvent()));

  setUp(() {
    // Register GetIt fakes so OfflineBanner doesn't throw.
    if (!sl.isRegistered<NetworkInfo>()) {
      sl.registerSingleton<NetworkInfo>(_FakeNetworkInfo());
    }
    if (!sl.isRegistered<SyncEngine>()) {
      sl.registerSingleton<SyncEngine>(_FakeSyncEngine());
    }
    if (!sl.isRegistered<SyncQueue>()) {
      sl.registerSingleton<SyncQueue>(_FakeSyncQueue());
    }
    if (!sl.isRegistered<CartLocalDatasource>()) {
      sl.registerSingleton<CartLocalDatasource>(_FakeCartLocalDatasource());
    }

    storeBloc = MockStoreBloc();
    dashboardBloc = MockDashboardBloc();
    productListBloc = MockProductListBloc();
    categoryBloc = MockCategoryBloc();
    cartBloc = MockCartBloc();
    checkoutBloc = MockCheckoutBloc();
    financeBloc = MockFinanceBloc();
    customerListBloc = MockCustomerListBloc();
    subscriptionBloc = _MockSubscriptionBloc();

    when(() => storeBloc.state).thenReturn(fakeStoreLoaded());
    when(() => subscriptionBloc.state).thenReturn(_subscriptionLoaded);
    when(() => dashboardBloc.state).thenReturn(DashboardInitial());
    when(() => productListBloc.state).thenReturn(ProductListInitial());
    when(() => categoryBloc.state).thenReturn(CategoryInitial());
    when(() => cartBloc.state).thenReturn(const CartState());
    when(() => checkoutBloc.state).thenReturn(const CheckoutState());
    when(() => financeBloc.state).thenReturn(FinanceInitial());
    when(() => customerListBloc.state).thenReturn(CustomerListInitial());
  });

  tearDown(() {
    if (sl.isRegistered<NetworkInfo>()) sl.unregister<NetworkInfo>();
    if (sl.isRegistered<SyncEngine>()) sl.unregister<SyncEngine>();
    if (sl.isRegistered<SyncQueue>()) sl.unregister<SyncQueue>();
    if (sl.isRegistered<CartLocalDatasource>()) {
      sl.unregister<CartLocalDatasource>();
    }
  });

  const cashier = ['sales.manage', 'customers.manage', 'shifts.open'];

  void signInWith(List<String>? permissions) {
    final store = Store(
      id: 's1',
      ownerId: 'o1',
      name: 'Shop',
      category: 'GROCERY',
      createdAt: DateTime(2026),
      permissions: permissions,
    );
    when(() => storeBloc.state)
        .thenReturn(StoreLoaded(stores: [store], selectedStore: store));
  }

  Future<void> pumpHome(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('ru'),
      home: MultiBlocProvider(
        providers: [
          BlocProvider<StoreBloc>.value(value: storeBloc),
          BlocProvider<DashboardBloc>.value(value: dashboardBloc),
          BlocProvider<ProductListBloc>.value(value: productListBloc),
          BlocProvider<CategoryBloc>.value(value: categoryBloc),
          BlocProvider<CartBloc>.value(value: cartBloc),
          BlocProvider<CheckoutBloc>.value(value: checkoutBloc),
          BlocProvider<FinanceBloc>.value(value: financeBloc),
          BlocProvider<CustomerListBloc>.value(value: customerListBloc),
          BlocProvider<SubscriptionBloc>.value(value: subscriptionBloc),
        ],
        child: const HomePage(),
      ),
    ));
    await tester.pumpAndSettle();
  }

  Finder tab(String label) => find.bySemanticsLabel(label);

  testWidgets('should leave profit and the finance tab out for a cashier',
      (tester) async {
    signInWith(cashier);
    when(() => dashboardBloc.state).thenReturn(const DashboardLoaded(
        DashboardStats(todayRevenue: 20, canViewProfit: false)));
    await pumpHome(tester);

    expect(find.text('Прибыль'), findsNothing);
    expect(find.text('Себестоимость'), findsNothing);
    expect(find.text('Расходы'), findsNothing);
    expect(find.text('20 TJS'), findsOneWidget);
    expect(find.text('Инвентаризация'), findsNothing);
    expect(tab('Финансы'), findsNothing);
    // A hidden tab must not ask the server for what it will be refused.
    verifyNever(() => financeBloc.add(any()));

    await tester.tap(tab('Ещё'));
    await tester.pumpAndSettle();
    for (final hidden in [
      'Финансы',
      'Расходы',
      'Закят',
      'Зарплата',
      'Роли и права',
    ]) {
      expect(find.text(hidden), findsNothing, reason: hidden);
    }
    expect(find.text('История продаж'), findsOneWidget);
    expect(find.text('Смены'), findsOneWidget);
  });

  testWidgets('should keep everything for an owner', (tester) async {
    signInWith([...cashier, 'finances.view', 'expenses.write', 'zakat.manage',
        'payroll.manage', 'roles.manage', 'inventory.write']);
    when(() => dashboardBloc.state)
        .thenReturn(const DashboardLoaded(DashboardStats()));
    await pumpHome(tester);

    expect(find.text('Прибыль'), findsOneWidget);
    expect(find.text('Инвентаризация'), findsOneWidget);
    expect(tab('Финансы'), findsOneWidget);
    await tester.tap(tab('Ещё'));
    await tester.pumpAndSettle();
    expect(find.text('Зарплата'), findsOneWidget);
    expect(find.text('Роли и права'), findsOneWidget);
  });

  // The tab is built once and kept, so a refund made elsewhere passed it by.
  testWidgets('should bring the finance figures up to date on opening the tab',
      (tester) async {
    signInWith(null);
    await pumpHome(tester);
    verifyNever(() => financeBloc.add(const FinanceRefreshRequested()));

    await tester.tap(tab('Финансы'));
    await tester.pumpAndSettle();
    verify(() => financeBloc.add(const FinanceRefreshRequested())).called(1);

    // Something opened over the tab may have changed them as well.
    final navigator = tester.state<NavigatorState>(find.byType(Navigator).first);
    navigator.push(MaterialPageRoute<void>(builder: (_) => const SizedBox()));
    await tester.pumpAndSettle();
    navigator.pop();
    await tester.pumpAndSettle();
    verify(() => financeBloc.add(const FinanceRefreshRequested())).called(1);
  });

  testWidgets('should say why the finance figures are not up to date',
      (tester) async {
    signInWith(null);
    const summary = FinanceSummary(
        totalIncome: 100, totalExpenses: 40, salesCount: 5, avgCheck: 20);
    whenListen(
      financeBloc,
      Stream<FinanceState>.value(const FinanceLoaded(
          summary: summary, refreshError: AppMessage.offline)),
      initialState: const FinanceLoaded(summary: summary),
    );
    await pumpHome(tester);
    await tester.tap(tab('Финансы'));
    await tester.pump();
    expect(find.text('Нет подключения к интернету'), findsOneWidget);
    expect(find.text('100 TJS'), findsWidgets);
    await tester.pumpAndSettle();
  });

  testWidgets('should leave the finance tab when the permission goes away',
      (tester) async {
    final states = StreamController<StoreState>.broadcast();
    addTearDown(states.close);
    signInWith(null);
    final open = storeBloc.state;
    signInWith(cashier);
    final closed = storeBloc.state;
    whenListen(storeBloc, states.stream, initialState: open);
    await pumpHome(tester);
    await tester.tap(tab('Финансы'));
    await tester.pumpAndSettle();
    expect(tester.widget<IndexedStack>(find.byType(IndexedStack).first).index, 3);

    states.add(closed);
    await tester.pumpAndSettle();
    expect(tester.widget<IndexedStack>(find.byType(IndexedStack).first).index, 0);
  });

  testWidgets('should total purchase prices only for those who may see them',
      (tester) async {
    when(() => productListBloc.state).thenReturn(ProductListLoaded(
      total: 1,
      totalPages: 1,
      products: [
        Product(id: 'p', storeId: 's1', name: 'Хлеб', sellPrice: 10,
            costPrice: 7, quantity: 1, createdAt: DateTime(2026)),
      ],
    ));
    for (final seesCost in [false, true]) {
      signInWith([...cashier, if (seesCost) 'products.manage']);
      await tester.pumpWidget(const SizedBox());
      await pumpHome(tester);
      await tester.tap(tab('Товары'));
      await tester.pumpAndSettle();
      // Not the dashboard's own card of that name: that tab is offstage.
      expect(find.text('Себестоимость'),
          seesCost ? findsOneWidget : findsNothing);
    }
  });
}
