import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:dukonpro/core/errors/app_message.dart';
import 'package:dukonpro/core/errors/exceptions.dart';
import 'package:dukonpro/domain/entities/sale.dart';
import 'package:dukonpro/domain/repositories/sale_repository.dart';
import 'package:dukonpro/presentation/blocs/sales/sales_history_bloc.dart';
import 'package:dukonpro/presentation/blocs/sales/sales_history_event.dart';
import 'package:dukonpro/presentation/blocs/sales/sales_history_state.dart';

class MockSaleRepository extends Mock implements SaleRepository {}

Sale _makeSale({
  String id = 's1',
  String receiptNo = 'R-001',
  double total = 100,
  DateTime? createdAt,
}) {
  return Sale(
    id: id,
    storeId: 'store-1',
    receiptNo: receiptNo,
    subtotal: total,
    total: total,
    paymentType: 'CASH',
    paidAmount: total,
    createdAt: createdAt ?? DateTime(2026, 1, 1),
  );
}

SalesPage _page(
  List<Sale> sales, {
  int total = 1,
  int totalPages = 1,
  int skippedRows = 0,
  SalesSummary? summary,
}) {
  return (
    data: sales,
    total: total,
    totalPages: totalPages,
    skippedRows: skippedRows,
    summary: summary,
  );
}

void main() {
  late MockSaleRepository repository;

  setUpAll(() {
    registerFallbackValue(DateTime(2026, 1, 1));
  });

  setUp(() {
    repository = MockSaleRepository();
  });

  void onGetSales(Future<SalesPage> Function() answer) =>
      when(() => repository.getSales(
            any(),
            page: any(named: 'page'),
            dateFrom: any(named: 'dateFrom'),
            dateTo: any(named: 'dateTo'),
            paymentType: any(named: 'paymentType'),
            status: any(named: 'status'),
          )).thenAnswer((_) => answer());

  group('SalesHistoryBloc', () {
    test('initial state is SalesHistoryInitial', () {
      final bloc = SalesHistoryBloc(saleRepository: repository);
      expect(bloc.state, isA<SalesHistoryInitial>());
    });

    group('SalesHistoryLoadRequested', () {
      blocTest<SalesHistoryBloc, SalesHistoryState>(
        'emits Loading then Loaded with sales data on success',
        setUp: () {
          when(() => repository.getSales(
                any(),
                page: any(named: 'page'),
                dateFrom: any(named: 'dateFrom'),
                dateTo: any(named: 'dateTo'),
                paymentType: any(named: 'paymentType'),
                status: any(named: 'status'),
              )).thenAnswer((_) async => _page([_makeSale()], total: 1, totalPages: 1));
        },
        build: () => SalesHistoryBloc(saleRepository: repository),
        act: (bloc) => bloc.add(const SalesHistoryLoadRequested(storeId: 'store-1')),
        expect: () => [
          isA<SalesHistoryLoading>(),
          isA<SalesHistoryLoaded>()
              .having((s) => s.sales.length, 'sales.length', 1)
              .having((s) => s.total, 'total', 1)
              .having((s) => s.currentPage, 'currentPage', 1)
              .having((s) => s.skippedRows, 'skippedRows', 0),
        ],
      );

      blocTest<SalesHistoryBloc, SalesHistoryState>(
        'emits Loading then Error with a mapped user-facing message on '
        'repository failure',
        setUp: () {
          when(() => repository.getSales(
                any(),
                page: any(named: 'page'),
                dateFrom: any(named: 'dateFrom'),
                dateTo: any(named: 'dateTo'),
                paymentType: any(named: 'paymentType'),
                status: any(named: 'status'),
              )).thenThrow(const NetworkException());
        },
        build: () => SalesHistoryBloc(saleRepository: repository),
        act: (bloc) => bloc.add(const SalesHistoryLoadRequested(storeId: 'store-1')),
        expect: () => [
          isA<SalesHistoryLoading>(),
          isA<SalesHistoryError>()
              .having((s) => s.message, 'message', AppMessage.offline),
        ],
      );

      blocTest<SalesHistoryBloc, SalesHistoryState>(
        'never leaks a raw exception message into SalesHistoryError',
        setUp: () {
          when(() => repository.getSales(
                any(),
                page: any(named: 'page'),
                dateFrom: any(named: 'dateFrom'),
                dateTo: any(named: 'dateTo'),
                paymentType: any(named: 'paymentType'),
                status: any(named: 'status'),
              )).thenThrow(Exception('DioException [bad response]: http://10.0.2.2/sales'));
        },
        build: () => SalesHistoryBloc(saleRepository: repository),
        act: (bloc) => bloc.add(const SalesHistoryLoadRequested(storeId: 'store-1')),
        expect: () => [
          isA<SalesHistoryLoading>(),
          // SalesHistoryError.message is an AppMessage, so it cannot contain
          // Dio text or an internal host — that is now a type guarantee, not
          // a runtime check. Assert the member instead.
          isA<SalesHistoryError>()
              .having((s) => s.message, 'message', AppMessage.unknownError),
        ],
      );

      blocTest<SalesHistoryBloc, SalesHistoryState>(
        'surfaces skippedRows from the repository result (BUG #28 parser '
        'resilience) instead of dropping it',
        setUp: () {
          when(() => repository.getSales(
                any(),
                page: any(named: 'page'),
                dateFrom: any(named: 'dateFrom'),
                dateTo: any(named: 'dateTo'),
                paymentType: any(named: 'paymentType'),
                status: any(named: 'status'),
              )).thenAnswer((_) async => _page([_makeSale()], total: 3, skippedRows: 1));
        },
        build: () => SalesHistoryBloc(saleRepository: repository),
        act: (bloc) => bloc.add(const SalesHistoryLoadRequested(storeId: 'store-1')),
        expect: () => [
          isA<SalesHistoryLoading>(),
          isA<SalesHistoryLoaded>().having((s) => s.skippedRows, 'skippedRows', 1),
        ],
      );

      blocTest<SalesHistoryBloc, SalesHistoryState>(
        'should query with the filters it is given and forget the old ones',
        setUp: () => onGetSales(() async => _page([_makeSale()])),
        build: () => SalesHistoryBloc(saleRepository: repository),
        seed: () => const SalesHistoryLoaded(
          sales: [],
          total: 0,
          totalPages: 5,
          currentPage: 3,
          paymentType: 'CARD',
        ),
        act: (bloc) => bloc.add(SalesHistoryLoadRequested(
          storeId: 'store-1',
          dateFrom: DateTime(2026, 2, 1),
          dateTo: DateTime(2026, 2, 28),
          status: 'RETURNED',
        )),
        expect: () => [
          isA<SalesHistoryLoading>(),
          isA<SalesHistoryLoaded>()
              .having((s) => s.dateFrom, 'dateFrom', DateTime(2026, 2, 1))
              .having((s) => s.dateTo, 'dateTo', DateTime(2026, 2, 28))
              .having((s) => s.status, 'status', 'RETURNED')
              .having((s) => s.paymentType, 'paymentType', isNull)
              .having((s) => s.currentPage, 'currentPage', 1),
        ],
        verify: (_) {
          verify(() => repository.getSales(
                'store-1',
                dateFrom: DateTime(2026, 2, 1),
                dateTo: DateTime(2026, 2, 28),
                paymentType: null,
                status: 'RETURNED',
              )).called(1);
        },
      );
    });

    group('answers that arrive late', () {
      late List<Completer<SalesPage>> answers;

      Future<void> settle() => Future<void>.delayed(Duration.zero);
      SalesHistoryLoaded loaded(SalesHistoryBloc bloc) =>
          bloc.state as SalesHistoryLoaded;
      List<String> ids(SalesHistoryBloc bloc) =>
          [for (final s in loaded(bloc).sales) s.id];

      setUp(() {
        answers = [];
        onGetSales(() {
          answers.add(Completer());
          return answers.last.future;
        });
      });

      test('should keep the newest list when an older one arrives after it',
          () async {
        final bloc = SalesHistoryBloc(saleRepository: repository);
        addTearDown(bloc.close);
        bloc.add(const SalesHistoryLoadRequested(storeId: 'store-1'));
        await settle();
        bloc.add(const SalesHistoryLoadRequested(
            storeId: 'store-1', paymentType: 'CARD'));
        await settle();
        answers[1].complete(_page([_makeSale(id: 'new')]));
        await settle();
        answers[0].complete(_page([_makeSale(id: 'old')]));
        await settle();

        expect(ids(bloc), ['new']);
        expect(loaded(bloc).paymentType, 'CARD');
      });

      test('should not show an error of an older list', () async {
        final bloc = SalesHistoryBloc(saleRepository: repository);
        addTearDown(bloc.close);
        bloc.add(const SalesHistoryLoadRequested(storeId: 'store-1'));
        await settle();
        bloc.add(const SalesHistoryLoadRequested(
            storeId: 'store-1', paymentType: 'CARD'));
        await settle();
        answers[1].complete(_page([_makeSale(id: 'new')]));
        await settle();
        answers[0].completeError(const NetworkException());
        await settle();

        expect(ids(bloc), ['new']);
      });

      for (final fails in [false, true]) {
        test(
            'should ignore the next page of the old list when it '
            '${fails ? 'fails' : 'arrives'} after a filter change', () async {
          final bloc = SalesHistoryBloc(saleRepository: repository);
          addTearDown(bloc.close);
          bloc.add(const SalesHistoryLoadRequested(storeId: 'store-1'));
          await settle();
          answers[0].complete(_page([_makeSale(id: 'old')], totalPages: 2));
          await settle();
          bloc.add(SalesHistoryLoadMore());
          await settle();
          bloc.add(const SalesHistoryLoadRequested(
              storeId: 'store-1', paymentType: 'CARD'));
          await settle();
          answers[2].complete(_page([_makeSale(id: 'new')], totalPages: 2));
          await settle();
          fails
              ? answers[1].completeError(const NetworkException())
              : answers[1].complete(_page([_makeSale(id: 'old-2')]));
          await settle();

          expect(ids(bloc), ['new']);
          expect(loaded(bloc).currentPage, 1);
          expect(loaded(bloc).loadMoreFailed, isFalse);
        });
      }

      test('should keep a running refund running when a page arrives', () async {
        // The refund page takes "no longer refunding" as "refunded".
        final refund = Completer<Sale>();
        when(() => repository.refundSale(any(), any(), any()))
            .thenAnswer((_) => refund.future);
        final bloc = SalesHistoryBloc(saleRepository: repository);
        addTearDown(bloc.close);
        bloc.add(const SalesHistoryLoadRequested(storeId: 'store-1'));
        await settle();
        answers[0].complete(_page([_makeSale(id: 's1')], totalPages: 2));
        await settle();
        bloc.add(SalesHistoryLoadMore());
        await settle();
        bloc.add(const SalesHistoryRefundSale(
            storeId: 'store-1', saleId: 's1', refundData: {}));
        await settle();

        answers[1].complete(_page([_makeSale(id: 's2')], totalPages: 2));
        await settle();
        expect(loaded(bloc).isRefunding, isTrue);

        refund.complete(_makeSale(id: 's1', total: 7));
        await settle();
        expect(loaded(bloc).isRefunding, isFalse);
        expect(ids(bloc), ['s1', 's2'], reason: 'the new page must survive');
        expect(loaded(bloc).sales.first.total, 7);
      });
    });

    test('should take a refund off the period total', () async {
      Sale after(String status, double refunded) => Sale(
            id: 's1',
            storeId: 'store-1',
            receiptNo: 'R-001',
            subtotal: 100,
            total: 100,
            refundedAmount: refunded,
            status: status,
            paymentType: 'CASH',
            paidAmount: 100,
            createdAt: DateTime(2026, 1, 1),
          );
      onGetSales(() async => _page(
            [_makeSale()],
            summary: (count: 50, netRevenue: 1000.5),
          ));
      final bloc = SalesHistoryBloc(saleRepository: repository);
      addTearDown(bloc.close);
      Future<SalesSummary> refundTo(Sale sale) async {
        when(() => repository.refundSale(any(), any(), any()))
            .thenAnswer((_) async => sale);
        bloc.add(const SalesHistoryRefundSale(
            storeId: 'store-1', saleId: 's1', refundData: {}));
        await Future<void>.delayed(Duration.zero);
        return (bloc.state as SalesHistoryLoaded).summary;
      }

      bloc.add(const SalesHistoryLoadRequested(storeId: 'store-1'));
      await Future<void>.delayed(Duration.zero);

      expect(await refundTo(after('PARTIALLY_RETURNED', 30.3)),
          (count: 50, netRevenue: 970.2));
      expect(await refundTo(after('RETURNED', 100)),
          (count: 49, netRevenue: 900.5));
    });

    group('SalesHistoryLoadMore', () {
      blocTest<SalesHistoryBloc, SalesHistoryState>(
        'appends the next page of results and increments currentPage when '
        'hasMore is true',
        setUp: () {
          when(() => repository.getSales(
                any(),
                page: any(named: 'page'),
                dateFrom: any(named: 'dateFrom'),
                dateTo: any(named: 'dateTo'),
                paymentType: any(named: 'paymentType'),
                status: any(named: 'status'),
              )).thenAnswer((_) async => _page([_makeSale(id: 's2', receiptNo: 'R-002')]));
        },
        build: () => SalesHistoryBloc(saleRepository: repository),
        seed: () => SalesHistoryLoaded(
          sales: [_makeSale(id: 's1', receiptNo: 'R-001')],
          total: 2,
          totalPages: 2,
          currentPage: 1,
          dateFrom: DateTime(2026, 1, 1),
          dateTo: DateTime(2026, 1, 31),
          paymentType: 'CARD',
          status: 'RETURNED',
        ),
        act: (bloc) => bloc.add(SalesHistoryLoadMore()),
        expect: () => [
          isA<SalesHistoryLoaded>().having((s) => s.isLoadingMore, 'isLoadingMore', true),
          isA<SalesHistoryLoaded>()
              .having((s) => s.sales.length, 'sales.length', 2)
              .having((s) => s.sales.map((e) => e.receiptNo), 'order', ['R-001', 'R-002'])
              .having((s) => s.currentPage, 'currentPage', 2)
              .having((s) => s.isLoadingMore, 'isLoadingMore reset', false)
              .having((s) => s.status, 'status carried into next page', 'RETURNED'),
        ],
        verify: (_) {
          // A pull-to-refresh-style "load more" must keep applying the
          // active filters, not silently drop them on page 2+ (same bug
          // class as SPEC.md #9/#10, different entry point).
          verify(() => repository.getSales(
                any(),
                page: 2,
                dateFrom: DateTime(2026, 1, 1),
                dateTo: DateTime(2026, 1, 31),
                paymentType: 'CARD',
                status: 'RETURNED',
              )).called(1);
        },
      );

      blocTest<SalesHistoryBloc, SalesHistoryState>(
        'should show a sale once when a new one pushed it onto the next page',
        setUp: () => onGetSales(() async => _page(
              [_makeSale(id: 's1'), _makeSale(id: 's2')],
              total: 3,
              totalPages: 2,
            )),
        build: () => SalesHistoryBloc(saleRepository: repository),
        seed: () => SalesHistoryLoaded(
          sales: [_makeSale(id: 's1')],
          total: 2,
          totalPages: 2,
        ),
        act: (bloc) => bloc.add(SalesHistoryLoadMore()),
        skip: 1,
        expect: () => [
          isA<SalesHistoryLoaded>()
              .having((s) => s.sales.map((e) => e.id), 'ids', ['s1', 's2']),
        ],
      );

      blocTest<SalesHistoryBloc, SalesHistoryState>(
        'does nothing when hasMore is false (currentPage >= totalPages)',
        build: () => SalesHistoryBloc(saleRepository: repository),
        seed: () => SalesHistoryLoaded(
          sales: [_makeSale()],
          total: 1,
          totalPages: 1,
          currentPage: 1,
        ),
        act: (bloc) => bloc.add(SalesHistoryLoadMore()),
        expect: () => [],
        verify: (_) {
          verifyNever(() => repository.getSales(
                any(),
                page: any(named: 'page'),
                dateFrom: any(named: 'dateFrom'),
                dateTo: any(named: 'dateTo'),
                paymentType: any(named: 'paymentType'),
                status: any(named: 'status'),
              ));
        },
      );

      blocTest<SalesHistoryBloc, SalesHistoryState>(
        'does nothing when a load-more is already in flight (isLoadingMore '
        'guard prevents duplicate requests)',
        build: () => SalesHistoryBloc(saleRepository: repository),
        seed: () => SalesHistoryLoaded(
          sales: [_makeSale()],
          total: 2,
          totalPages: 2,
          currentPage: 1,
          isLoadingMore: true,
        ),
        act: (bloc) => bloc.add(SalesHistoryLoadMore()),
        expect: () => [],
        verify: (_) {
          verifyNever(() => repository.getSales(
                any(),
                page: any(named: 'page'),
                dateFrom: any(named: 'dateFrom'),
                dateTo: any(named: 'dateTo'),
                paymentType: any(named: 'paymentType'),
                status: any(named: 'status'),
              ));
        },
      );

      blocTest<SalesHistoryBloc, SalesHistoryState>(
        'should keep the sales and say so when the next page fails to load',
        setUp: () {
          when(() => repository.getSales(
                any(),
                page: any(named: 'page'),
                dateFrom: any(named: 'dateFrom'),
                dateTo: any(named: 'dateTo'),
                paymentType: any(named: 'paymentType'),
                status: any(named: 'status'),
              )).thenThrow(const ServerException('boom', statusCode: 500));
        },
        build: () => SalesHistoryBloc(saleRepository: repository),
        seed: () => SalesHistoryLoaded(
          sales: [_makeSale()],
          total: 2,
          totalPages: 2,
          currentPage: 1,
        ),
        act: (bloc) => bloc.add(SalesHistoryLoadMore()),
        expect: () => [
          isA<SalesHistoryLoaded>().having((s) => s.isLoadingMore, 'isLoadingMore', true),
          isA<SalesHistoryLoaded>()
              .having((s) => s.isLoadingMore, 'isLoadingMore reset', false)
              .having((s) => s.loadMoreFailed, 'loadMoreFailed', true)
              .having((s) => s.sales.length, 'sales preserved', 1)
              .having((s) => s.currentPage, 'currentPage unchanged', 1),
        ],
      );
    });

    group('SalesHistoryRefundSale', () {
      blocTest<SalesHistoryBloc, SalesHistoryState>(
        'should still refund when the history was never loaded',
        setUp: () {
          when(() => repository.refundSale(any(), any(), any()))
              .thenAnswer((_) async => _makeSale(id: 's1', receiptNo: 'R-001'));
        },
        build: () => SalesHistoryBloc(saleRepository: repository),
        act: (bloc) => bloc.add(const SalesHistoryRefundSale(
          storeId: 'store-1',
          saleId: 's1',
          refundData: {},
        )),
        expect: () => [
          isA<SalesHistoryLoaded>().having((s) => s.isRefunding, 'busy', true),
          isA<SalesHistoryLoaded>().having((s) => s.isRefunding, 'busy', false),
        ],
      );

      blocTest<SalesHistoryBloc, SalesHistoryState>(
        'replaces the refunded sale in-place and clears isRefunding on '
        'success',
        setUp: () {
          when(() => repository.refundSale(any(), any(), any())).thenAnswer(
            (_) async => _makeSale(id: 's1', receiptNo: 'R-001', total: 0),
          );
        },
        build: () => SalesHistoryBloc(saleRepository: repository),
        seed: () => SalesHistoryLoaded(
          sales: [
            _makeSale(id: 's1', receiptNo: 'R-001', total: 100),
            _makeSale(id: 's2', receiptNo: 'R-002', total: 50),
          ],
          total: 2,
          totalPages: 1,
        ),
        act: (bloc) => bloc.add(const SalesHistoryRefundSale(
          storeId: 'store-1',
          saleId: 's1',
          refundData: {'reason': 'damaged'},
        )),
        expect: () => [
          isA<SalesHistoryLoaded>().having((s) => s.isRefunding, 'isRefunding', true),
          isA<SalesHistoryLoaded>()
              .having((s) => s.isRefunding, 'isRefunding reset', false)
              .having(
                (s) => s.sales.firstWhere((e) => e.id == 's1').total,
                'refunded sale total updated',
                0,
              )
              .having((s) => s.sales.length, 'sales.length unchanged', 2),
        ],
        verify: (_) {
          verify(() => repository.refundSale('store-1', 's1', {'reason': 'damaged'})).called(1);
        },
      );

      blocTest<SalesHistoryBloc, SalesHistoryState>(
        'resets isRefunding to false, leaves the sales list untouched, and '
        'surfaces a mapped user-facing refundError when the refund call '
        'fails (SPEC.md #12: this used to be swallowed silently)',
        setUp: () {
          when(() => repository.refundSale(any(), any(), any()))
              .thenThrow(const NetworkException());
        },
        build: () => SalesHistoryBloc(saleRepository: repository),
        seed: () => SalesHistoryLoaded(
          sales: [_makeSale(id: 's1', receiptNo: 'R-001', total: 100)],
          total: 1,
          totalPages: 1,
        ),
        act: (bloc) => bloc.add(const SalesHistoryRefundSale(
          storeId: 'store-1',
          saleId: 's1',
          refundData: {},
        )),
        expect: () => [
          isA<SalesHistoryLoaded>()
              .having((s) => s.isRefunding, 'isRefunding', true)
              .having((s) => s.refundError, 'refundError cleared on start', isNull),
          isA<SalesHistoryLoaded>()
              .having((s) => s.isRefunding, 'isRefunding reset', false)
              .having((s) => s.sales.first.total, 'total unchanged', 100)
              .having(
                (s) => s.refundError,
                'refundError',
                AppMessage.offline,
              ),
        ],
      );

      blocTest<SalesHistoryBloc, SalesHistoryState>(
        'never leaks a raw exception message into refundError',
        setUp: () {
          when(() => repository.refundSale(any(), any(), any())).thenThrow(
            Exception('DioException [bad response]: http://10.0.2.2/refund'),
          );
        },
        build: () => SalesHistoryBloc(saleRepository: repository),
        seed: () => SalesHistoryLoaded(
          sales: [_makeSale(id: 's1', receiptNo: 'R-001', total: 100)],
          total: 1,
          totalPages: 1,
        ),
        act: (bloc) => bloc.add(const SalesHistoryRefundSale(
          storeId: 'store-1',
          saleId: 's1',
          refundData: {},
        )),
        expect: () => [
          isA<SalesHistoryLoaded>().having((s) => s.isRefunding, 'isRefunding', true),
          // refundError is an AppMessage? for the same reason: no text, so
          // nothing to leak. Assert the member it maps to.
          isA<SalesHistoryLoaded>().having(
              (s) => s.refundError, 'refundError', AppMessage.unknownError),
        ],
      );

      blocTest<SalesHistoryBloc, SalesHistoryState>(
        'clears a stale refundError from a prior failed attempt once a '
        'retry succeeds',
        setUp: () {
          when(() => repository.refundSale(any(), any(), any())).thenAnswer(
            (_) async => _makeSale(id: 's1', receiptNo: 'R-001', total: 0),
          );
        },
        build: () => SalesHistoryBloc(saleRepository: repository),
        seed: () => SalesHistoryLoaded(
          sales: [_makeSale(id: 's1', receiptNo: 'R-001', total: 100)],
          total: 1,
          totalPages: 1,
          refundError: AppMessage.offline,
        ),
        act: (bloc) => bloc.add(const SalesHistoryRefundSale(
          storeId: 'store-1',
          saleId: 's1',
          refundData: {'reason': 'damaged'},
        )),
        expect: () => [
          isA<SalesHistoryLoaded>()
              .having((s) => s.isRefunding, 'isRefunding', true)
              .having((s) => s.refundError, 'refundError cleared on start', isNull),
          isA<SalesHistoryLoaded>()
              .having((s) => s.isRefunding, 'isRefunding reset', false)
              .having((s) => s.refundError, 'refundError cleared on success', isNull),
        ],
      );
    });
  });
}
