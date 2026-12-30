import 'package:bloc_test/bloc_test.dart';
import 'package:dukonpro/domain/entities/category.dart';
import 'package:dukonpro/l10n/app_localizations.dart';
import 'package:dukonpro/presentation/blocs/category/category_bloc.dart';
import 'package:dukonpro/presentation/blocs/category/category_event.dart';
import 'package:dukonpro/presentation/blocs/category/category_state.dart';
import 'package:dukonpro/presentation/blocs/product/product_list_bloc.dart';
import 'package:dukonpro/presentation/blocs/product/product_list_event.dart';
import 'package:dukonpro/presentation/blocs/product/product_list_state.dart';
import 'package:dukonpro/presentation/blocs/store/store_bloc.dart';
import 'package:dukonpro/presentation/pages/product/product_list_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../../fixtures/mock_blocs.dart';

class MockCategoryBloc extends MockBloc<CategoryEvent, CategoryState>
    implements CategoryBloc {}

class MockProductListBloc extends MockBloc<ProductListEvent, ProductListState>
    implements ProductListBloc {}

void main() {
  late MockProductListBloc listBloc;
  late MockCategoryBloc categoryBloc;

  setUpAll(() {
    registerFallbackValue(ProductListLoadMore());
    registerFallbackValue(const CategoryLoadRequested('s'));
  });

  Future<void> pump(WidgetTester tester) async {
    final store = MockStoreBloc();
    when(() => store.state).thenReturn(fakeStoreLoaded());
    categoryBloc = MockCategoryBloc();
    when(() => categoryBloc.state).thenReturn(const CategoryLoaded([
      Category(id: 'c1', storeId: 's', name: 'Напитки'),
      Category(id: 'c2', storeId: 's', name: 'Хлеб'),
    ]));
    listBloc = MockProductListBloc();
    when(() => listBloc.state).thenReturn(const ProductListLoaded(
      products: [],
      total: 0,
      totalPages: 0,
    ));
    final router = GoRouter(routes: [
      GoRoute(path: '/', builder: (_, _) => const ProductListPage()),
      GoRoute(
        path: '/products/import',
        builder: (context, _) => Scaffold(
          body: TextButton(
            onPressed: context.pop,
            child: const Text('imported'),
          ),
        ),
      ),
    ]);
    await tester.pumpWidget(MultiBlocProvider(
      providers: [
        BlocProvider<StoreBloc>.value(value: store),
        BlocProvider<CategoryBloc>.value(value: categoryBloc),
        BlocProvider<ProductListBloc>.value(value: listBloc),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('ru'),
      ),
    ));
    await tester.pumpAndSettle();
    clearInteractions(listBloc);
    clearInteractions(categoryBloc);
  }

  ProductListLoadRequested loaded() => verify(() =>
          listBloc.add(captureAny(that: isA<ProductListLoadRequested>())))
      .captured
      .last as ProductListLoadRequested;

  testWidgets('should list one category, and keep to it when searching',
      (tester) async {
    await pump(tester);

    await tester.tap(find.byTooltip('Фильтры'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Напитки'));
    await tester.pumpAndSettle();
    expect(loaded().categoryId, 'c1');
    // The sheet is gone, and the name says why the list is short.
    expect(find.text('Хлеб'), findsNothing);
    expect(find.text('Напитки'), findsOneWidget);

    await tester.tap(find.text('Нет в наличии'));
    final request = loaded();
    expect([request.categoryId, request.stock], ['c1', 'out']);

    await tester.enterText(find.byType(TextField), 'чай');
    final search = verify(() =>
            listBloc.add(captureAny(that: isA<ProductListSearchChanged>())))
        .captured
        .last as ProductListSearchChanged;
    expect(search.categoryId, 'c1');
  });

  testWidgets('should go back to every category', (tester) async {
    await pump(tester);
    await tester.tap(find.byTooltip('Фильтры'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Хлеб'));
    await tester.pumpAndSettle();

    // Straight from the chip.
    await tester.tap(find.text('Хлеб'));
    await tester.pumpAndSettle();

    expect(find.text('Хлеб'), findsNothing);
    expect(loaded().categoryId, isNull);
  });

  testWidgets('should show what an import has added', (tester) async {
    await pump(tester);
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Импорт из Excel'));
    await tester.pumpAndSettle();
    verifyNever(() => listBloc.add(any()));

    await tester.tap(find.text('imported'));
    await tester.pumpAndSettle();

    loaded();
    // An import makes categories too.
    verify(() => categoryBloc.add(any(that: isA<CategoryLoadRequested>())))
        .called(1);
  });
}
