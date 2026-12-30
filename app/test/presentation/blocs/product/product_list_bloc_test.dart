import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:dukonpro/core/errors/app_message.dart';
import 'package:dukonpro/core/errors/exceptions.dart';
import 'package:dukonpro/domain/entities/product.dart';
import 'package:dukonpro/domain/repositories/product_repository.dart';
import 'package:dukonpro/presentation/blocs/product/product_list_bloc.dart';
import 'package:dukonpro/presentation/blocs/product/product_list_event.dart';
import 'package:dukonpro/presentation/blocs/product/product_list_state.dart';

class MockProductRepository extends Mock implements ProductRepository {}

void main() {
  late MockProductRepository repository;

  Product mkProduct({String id = 'p1', String storeId = 'store-1'}) =>
      Product(
        id: id,
        storeId: storeId,
        name: 'Apple',
        sellPrice: 10,
        createdAt: DateTime.utc(2026, 1, 1),
      );

  setUp(() {
    repository = MockProductRepository();
  });

  group('ProductListBloc', () {
    test('initial state is ProductListInitial', () {
      final bloc = ProductListBloc(productRepository: repository);
      expect(bloc.state, isA<ProductListInitial>());
    });

    blocTest<ProductListBloc, ProductListState>(
      'should replace a changed product where it stands',
      build: () => ProductListBloc(productRepository: repository),
      seed: () => ProductListLoaded(
        products: [mkProduct(), mkProduct(id: 'p2')],
        total: 2,
        totalPages: 1,
      ),
      act: (bloc) => bloc
        ..add(ProductListItemChanged(Product(
          id: 'p2',
          storeId: 'store-1',
          name: 'Pear',
          sellPrice: 3,
          createdAt: DateTime.utc(2026),
        )))
        ..add(ProductListItemChanged(mkProduct(id: 'elsewhere'))),
      verify: (bloc) => expect(
        (bloc.state as ProductListLoaded).products.map((p) => p.name),
        ['Apple', 'Pear'],
      ),
    );

    blocTest<ProductListBloc, ProductListState>(
      'should search within the chosen category',
      build: () {
        when(() => repository.getProducts(
              any(),
              page: any(named: 'page'),
              search: any(named: 'search'),
              categoryId: any(named: 'categoryId'),
              stock: any(named: 'stock'),
            )).thenAnswer((_) async => (
              data: <Product>[],
              total: 0,
              totalPages: 0,
              summary: null,
            ));
        return ProductListBloc(productRepository: repository);
      },
      act: (bloc) => bloc.add(const ProductListSearchChanged('чай',
          immediate: true, categoryId: 'c1')),
      verify: (_) => verify(() => repository.getProducts(
            any(),
            page: 1,
            search: 'чай',
            categoryId: 'c1',
            stock: null,
          )).called(1),
    );

    group('ProductListLoadRequested', () {
      blocTest<ProductListBloc, ProductListState>(
        'emits [Loading, Loaded] with products/total/totalPages/currentPage on success',
        setUp: () {
          when(() => repository.getProducts(
                'store-1',
                page: 1,
                limit: 20,
                search: null,
                categoryId: null,
                inStock: null,
                lowStock: null,
                sortBy: null,
                sortOrder: null,
              )).thenAnswer((_) async => (
                data: [mkProduct(id: 'p1'), mkProduct(id: 'p2')],
                total: 2,
                totalPages: 1,
                summary: null,
              ));
        },
        build: () => ProductListBloc(productRepository: repository),
        act: (bloc) => bloc.add(const ProductListLoadRequested(storeId: 'store-1')),
        expect: () => [
          isA<ProductListLoading>(),
          predicate<ProductListState>((s) =>
              s is ProductListLoaded &&
              s.products.length == 2 &&
              s.total == 2 &&
              s.totalPages == 1 &&
              s.currentPage == 1 &&
              s.search == null &&
              s.categoryId == null),
        ],
      );

      blocTest<ProductListBloc, ProductListState>(
        'passes through search/categoryId/page to the repository and the resulting state',
        setUp: () {
          when(() => repository.getProducts(
                'store-1',
                page: 3,
                limit: 20,
                search: 'apple',
                categoryId: 'cat-1',
                inStock: null,
                lowStock: null,
                sortBy: null,
                sortOrder: null,
              )).thenAnswer((_) async => (
                data: [mkProduct()],
                total: 41,
                totalPages: 3,
                summary: null,
              ));
        },
        build: () => ProductListBloc(productRepository: repository),
        act: (bloc) => bloc.add(const ProductListLoadRequested(
          storeId: 'store-1',
          search: 'apple',
          categoryId: 'cat-1',
          page: 3,
        )),
        expect: () => [
          isA<ProductListLoading>(),
          predicate<ProductListState>((s) =>
              s is ProductListLoaded &&
              s.search == 'apple' &&
              s.categoryId == 'cat-1' &&
              s.currentPage == 3 &&
              s.totalPages == 3 &&
              s.total == 41),
        ],
      );

      blocTest<ProductListBloc, ProductListState>(
        'emits [Loading, Error] with a mapped message when the repository throws',
        setUp: () {
          when(() => repository.getProducts(
                'store-1',
                page: 1,
                limit: 20,
                search: null,
                categoryId: null,
                inStock: null,
                lowStock: null,
                sortBy: null,
                sortOrder: null,
              )).thenThrow(const NetworkException());
        },
        build: () => ProductListBloc(productRepository: repository),
        act: (bloc) => bloc.add(const ProductListLoadRequested(storeId: 'store-1')),
        expect: () => [
          isA<ProductListLoading>(),
          const ProductListError(AppMessage.offline),
        ],
      );

      blocTest<ProductListBloc, ProductListState>(
        'maps a 500 ServerException to the server-error message',
        setUp: () {
          when(() => repository.getProducts(
                'store-1',
                page: 1,
                limit: 20,
                search: null,
                categoryId: null,
                inStock: null,
                lowStock: null,
                sortBy: null,
                sortOrder: null,
              )).thenThrow(
                  const ServerException('boom', statusCode: 500));
        },
        build: () => ProductListBloc(productRepository: repository),
        act: (bloc) => bloc.add(const ProductListLoadRequested(storeId: 'store-1')),
        expect: () => [
          isA<ProductListLoading>(),
          const ProductListError(AppMessage.serverError),
        ],
      );
    });

    group('ProductListSearchChanged', () {
      blocTest<ProductListBloc, ProductListState>(
        'reloads with the new search query using the store id from the last load',
        setUp: () {
          when(() => repository.getProducts(
                'store-1',
                page: 1,
                limit: 20,
                search: null,
                categoryId: null,
                inStock: null,
                lowStock: null,
                sortBy: null,
                sortOrder: null,
              )).thenAnswer((_) async => (
                data: <Product>[],
                total: 0,
                totalPages: 0,
                summary: null,
              ));
          when(() => repository.getProducts(
                'store-1',
                page: 1,
                limit: 20,
                search: 'bread',
                categoryId: null,
                inStock: null,
                lowStock: null,
                sortBy: null,
                sortOrder: null,
              )).thenAnswer((_) async => (
                data: [mkProduct()],
                total: 1,
                totalPages: 1,
                summary: null,
              ));
        },
        build: () => ProductListBloc(productRepository: repository),
        act: (bloc) async {
          bloc.add(const ProductListLoadRequested(storeId: 'store-1'));
          await Future<void>.delayed(Duration.zero);
          bloc.add(const ProductListSearchChanged('bread'));
        },
        wait: ProductListBloc.searchDelay * 2,
        expect: () => [
          isA<ProductListLoading>(),
          isA<ProductListLoaded>(),
          isA<ProductListLoading>(),
          predicate<ProductListState>(
              (s) => s is ProductListLoaded && s.search == 'bread'),
        ],
        verify: (_) {
          verify(() => repository.getProducts(
                'store-1',
                page: 1,
                limit: 20,
                search: 'bread',
                categoryId: null,
                inStock: null,
                lowStock: null,
                sortBy: null,
                sortOrder: null,
              )).called(1);
        },
      );

      blocTest<ProductListBloc, ProductListState>(
        'uses an empty store id when no load has happened yet',
        setUp: () {
          when(() => repository.getProducts(
                '',
                page: 1,
                limit: 20,
                search: 'x',
                categoryId: null,
                inStock: null,
                lowStock: null,
                sortBy: null,
                sortOrder: null,
              )).thenAnswer((_) async => (
                data: <Product>[],
                total: 0,
                totalPages: 0,
                summary: null,
              ));
        },
        build: () => ProductListBloc(productRepository: repository),
        act: (bloc) => bloc.add(const ProductListSearchChanged('x')),
        wait: ProductListBloc.searchDelay * 2,
        expect: () => [
          isA<ProductListLoading>(),
          isA<ProductListLoaded>(),
        ],
      );
    });

    group('typing a search', () {
      late List<String?> asked;
      late Map<String, Completer<({List<Product> data, int total, int totalPages, StockSummary? summary})>>
          answers;

      ({List<Product> data, int total, int totalPages, StockSummary? summary}) found(String id) =>
          (data: [mkProduct(id: id)], total: 1, totalPages: 1, summary: null);

      setUp(() {
        asked = [];
        answers = {};
        when(() => repository.getProducts(
              any(),
              page: any(named: 'page'),
              limit: any(named: 'limit'),
              search: any(named: 'search'),
              categoryId: any(named: 'categoryId'),
              inStock: any(named: 'inStock'),
              lowStock: any(named: 'lowStock'),
              sortBy: any(named: 'sortBy'),
              sortOrder: any(named: 'sortOrder'),
            )).thenAnswer((call) {
          final search = call.namedArguments[#search] as String?;
          asked.add(search);
          return (answers[search ?? ''] = Completer()).future;
        });
      });

      ProductListBloc open() {
        final bloc = ProductListBloc(productRepository: repository);
        addTearDown(bloc.close);
        return bloc;
      }

      test('should ask the server once when letters follow each other quickly',
          () async {
        final bloc = open();
        for (final text in ['м', 'мо', 'мол']) {
          bloc.add(ProductListSearchChanged(text));
          await Future<void>.delayed(const Duration(milliseconds: 20));
        }
        await Future<void>.delayed(ProductListBloc.searchDelay * 2);

        expect(asked, ['мол']);
      });

      test('should not wait when the search is a scanned barcode', () async {
        final bloc = open();
        // The scan also lands in the text field, which reports it as typing.
        bloc.add(const ProductListSearchChanged('4700'));
        bloc.add(const ProductListSearchChanged('4700', immediate: true));
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(asked, ['4700']);

        await Future<void>.delayed(ProductListBloc.searchDelay * 2);
        expect(asked, ['4700']);
      });

      test('should drop a waiting search when the list is loaded meanwhile',
          () async {
        final bloc = open();
        bloc.add(const ProductListSearchChanged('мол'));
        bloc.add(const ProductListLoadRequested(storeId: 'store-1'));
        await Future<void>.delayed(ProductListBloc.searchDelay * 2);

        expect(asked, [null]);
      });

      test('should keep the newest result when an older answer comes later',
          () async {
        final bloc = open();
        bloc.add(const ProductListSearchChanged('хл', immediate: true));
        await Future<void>.delayed(Duration.zero);
        bloc.add(const ProductListSearchChanged('хлеб', immediate: true));
        await Future<void>.delayed(Duration.zero);

        answers['хлеб']!.complete(found('bread'));
        await Future<void>.delayed(Duration.zero);
        answers['хл']!.complete(found('other'));
        await Future<void>.delayed(Duration.zero);

        final state = bloc.state as ProductListLoaded;
        expect(state.search, 'хлеб');
        expect(state.products.single.id, 'bread');
      });
    });

    group('ProductListCategoryFilterChanged', () {
      blocTest<ProductListBloc, ProductListState>(
        'reloads with the new categoryId and drops any active search filter',
        setUp: () {
          when(() => repository.getProducts(
                'store-1',
                page: 1,
                limit: 20,
                search: 'apple',
                categoryId: null,
                inStock: null,
                lowStock: null,
                sortBy: null,
                sortOrder: null,
              )).thenAnswer((_) async => (
                data: [mkProduct()],
                total: 1,
                totalPages: 1,
                summary: null,
              ));
          when(() => repository.getProducts(
                'store-1',
                page: 1,
                limit: 20,
                search: null,
                categoryId: 'cat-9',
                inStock: null,
                lowStock: null,
                sortBy: null,
                sortOrder: null,
              )).thenAnswer((_) async => (
                data: [mkProduct(), mkProduct(id: 'p2')],
                total: 2,
                totalPages: 1,
                summary: null,
              ));
        },
        build: () => ProductListBloc(productRepository: repository),
        act: (bloc) async {
          bloc.add(const ProductListLoadRequested(storeId: 'store-1', search: 'apple'));
          await Future<void>.delayed(Duration.zero);
          bloc.add(const ProductListCategoryFilterChanged('cat-9'));
        },
        expect: () => [
          isA<ProductListLoading>(),
          predicate<ProductListState>(
              (s) => s is ProductListLoaded && s.search == 'apple'),
          isA<ProductListLoading>(),
          predicate<ProductListState>((s) =>
              s is ProductListLoaded &&
              s.categoryId == 'cat-9' &&
              s.search == null &&
              s.products.length == 2),
        ],
      );
    });

    group('ProductDeleteRequested', () {
      blocTest<ProductListBloc, ProductListState>(
        'deletes the product then reloads the list for the given store',
        setUp: () {
          when(() => repository.deleteProduct('store-1', 'p1'))
              .thenAnswer((_) async {});
          when(() => repository.getProducts(
                'store-1',
                page: 1,
                limit: 20,
                search: null,
                categoryId: null,
                inStock: null,
                lowStock: null,
                sortBy: null,
                sortOrder: null,
              )).thenAnswer((_) async => (
                data: <Product>[],
                total: 0,
                totalPages: 0,
                summary: null,
              ));
        },
        build: () => ProductListBloc(productRepository: repository),
        act: (bloc) => bloc
            .add(const ProductDeleteRequested(storeId: 'store-1', productId: 'p1')),
        expect: () => [
          isA<ProductListLoading>(),
          isA<ProductListLoaded>(),
        ],
        verify: (_) {
          verify(() => repository.deleteProduct('store-1', 'p1')).called(1);
        },
      );

      blocTest<ProductListBloc, ProductListState>(
        'emits Error and never reloads when deleteProduct throws',
        setUp: () {
          when(() => repository.deleteProduct('store-1', 'p1'))
              .thenThrow(const ServerException('nope', statusCode: 403));
        },
        build: () => ProductListBloc(productRepository: repository),
        act: (bloc) => bloc
            .add(const ProductDeleteRequested(storeId: 'store-1', productId: 'p1')),
        expect: () => [
          const ProductListError(AppMessage.forbidden),
        ],
        verify: (_) {
          verifyNever(() => repository.getProducts(
                any(),
                page: any(named: 'page'),
                limit: any(named: 'limit'),
                search: any(named: 'search'),
                categoryId: any(named: 'categoryId'),
                inStock: any(named: 'inStock'),
                lowStock: any(named: 'lowStock'),
                sortBy: any(named: 'sortBy'),
                sortOrder: any(named: 'sortOrder'),
              ));
        },
      );
    });

    group('duplicate load requests', () {
      // Товары and the POS till share this bloc and both load it, and both are
      // mounted at once inside HomePage's IndexedStack — so a store change
      // fired two identical requests for the slowest list in the app.
      test('should issue one request when the same load is dispatched twice '
          'before the first completes', () async {
        final gate = Completer<
            ({List<Product> data, int total, int totalPages, StockSummary? summary})>();
        var calls = 0;
        when(() => repository.getProducts(
              any(),
              page: any(named: 'page'),
              limit: any(named: 'limit'),
              search: any(named: 'search'),
              categoryId: any(named: 'categoryId'),
              inStock: any(named: 'inStock'),
              lowStock: any(named: 'lowStock'),
              sortBy: any(named: 'sortBy'),
              sortOrder: any(named: 'sortOrder'),
            )).thenAnswer((_) {
          calls++;
          return gate.future;
        });

        final bloc = ProductListBloc(productRepository: repository);
        addTearDown(bloc.close);

        bloc.add(const ProductListLoadRequested(storeId: 'store-1'));
        bloc.add(const ProductListLoadRequested(storeId: 'store-1'));
        await Future<void>.delayed(Duration.zero);

        expect(calls, 1);

        gate.complete((data: [mkProduct()], total: 1, totalPages: 1, summary: null));
        await bloc.stream.firstWhere((s) => s is ProductListLoaded);
      });

      test('should still issue a request when a search differs from the one '
          'in flight', () async {
        final gate = Completer<
            ({List<Product> data, int total, int totalPages, StockSummary? summary})>();
        var calls = 0;
        when(() => repository.getProducts(
              any(),
              page: any(named: 'page'),
              limit: any(named: 'limit'),
              search: any(named: 'search'),
              categoryId: any(named: 'categoryId'),
              inStock: any(named: 'inStock'),
              lowStock: any(named: 'lowStock'),
              sortBy: any(named: 'sortBy'),
              sortOrder: any(named: 'sortOrder'),
            )).thenAnswer((_) {
          calls++;
          return gate.future;
        });

        final bloc = ProductListBloc(productRepository: repository);
        addTearDown(bloc.close);

        bloc.add(const ProductListLoadRequested(storeId: 'store-1'));
        bloc.add(const ProductListLoadRequested(storeId: 'store-1', search: 'a'));
        await Future<void>.delayed(Duration.zero);

        expect(calls, 2);

        gate.complete((data: [mkProduct()], total: 1, totalPages: 1, summary: null));
        await bloc.stream.firstWhere((s) => s is ProductListLoaded);
      });

      test('should issue a request again once the previous one has finished',
          () async {
        var calls = 0;
        when(() => repository.getProducts(
              any(),
              page: any(named: 'page'),
              limit: any(named: 'limit'),
              search: any(named: 'search'),
              categoryId: any(named: 'categoryId'),
              inStock: any(named: 'inStock'),
              lowStock: any(named: 'lowStock'),
              sortBy: any(named: 'sortBy'),
              sortOrder: any(named: 'sortOrder'),
            )).thenAnswer((_) async {
          calls++;
          return (data: [mkProduct()], total: 1, totalPages: 1, summary: null);
        });

        final bloc = ProductListBloc(productRepository: repository);
        addTearDown(bloc.close);

        bloc.add(const ProductListLoadRequested(storeId: 'store-1'));
        await bloc.stream.firstWhere((s) => s is ProductListLoaded);
        bloc.add(const ProductListLoadRequested(storeId: 'store-1'));
        await bloc.stream.firstWhere((s) => s is ProductListLoaded);

        expect(calls, 2, reason: 'pull to refresh must keep working');
      });
    });
  });
}
