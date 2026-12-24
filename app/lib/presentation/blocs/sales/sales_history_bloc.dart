import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/errors/error_messages.dart';
import '../../../core/utils/money.dart';
import '../../../domain/entities/sale.dart';
import '../../../domain/repositories/sale_repository.dart';
import 'sales_history_event.dart';
import 'sales_history_state.dart';

class SalesHistoryBloc extends Bloc<SalesHistoryEvent, SalesHistoryState> {
  final SaleRepository _saleRepository;
  String _storeId = '';

  /// Counts the lists asked for. An answer to an earlier one is dropped, or a
  /// slow page of last month would land in today's list.
  int _listNo = 0;

  SalesHistoryBloc({required SaleRepository saleRepository})
      : _saleRepository = saleRepository,
        super(SalesHistoryInitial()) {
    on<SalesHistoryLoadRequested>(_onLoadRequested);
    on<SalesHistoryLoadMore>(_onLoadMore);
    on<SalesHistoryRefundSale>(_onRefundSale);
  }

  Future<void> _onLoadRequested(
      SalesHistoryLoadRequested event, Emitter<SalesHistoryState> emit) async {
    _storeId = event.storeId;
    final listNo = ++_listNo;
    emit(SalesHistoryLoading());
    try {
      final result = await _saleRepository.getSales(
        event.storeId,
        dateFrom: event.dateFrom,
        dateTo: event.dateTo,
        paymentType: event.paymentType,
        status: event.status,
      );
      if (listNo != _listNo) return;
      emit(SalesHistoryLoaded(
        sales: result.data,
        total: result.total,
        totalPages: result.totalPages,
        dateFrom: event.dateFrom,
        dateTo: event.dateTo,
        paymentType: event.paymentType,
        status: event.status,
        skippedRows: result.skippedRows,
        serverSummary: result.summary,
      ));
    } catch (e) {
      if (listNo != _listNo) return;
      emit(SalesHistoryError(mapErrorToAppMessage(e)));
    }
  }

  Future<void> _onLoadMore(
      SalesHistoryLoadMore event, Emitter<SalesHistoryState> emit) async {
    final asked = state;
    if (asked is! SalesHistoryLoaded || !asked.hasMore || asked.isLoadingMore) {
      return;
    }
    final listNo = _listNo;
    emit(asked.copyWith(isLoadingMore: true, loadMoreFailed: false));
    try {
      final nextPage = asked.currentPage + 1;
      final result = await _saleRepository.getSales(
        _storeId,
        page: nextPage,
        dateFrom: asked.dateFrom,
        dateTo: asked.dateTo,
        paymentType: asked.paymentType,
        status: asked.status,
      );
      // Not `asked`: a refund may have started or finished meanwhile.
      final now = state;
      if (listNo != _listNo || now is! SalesHistoryLoaded) return;
      // A sale made since the first page pushes the last rows onto this one.
      final shown = {for (final sale in now.sales) sale.id};
      emit(now.copyWith(
        sales: [
          ...now.sales,
          ...result.data.where((sale) => !shown.contains(sale.id)),
        ],
        total: result.total,
        totalPages: result.totalPages,
        currentPage: nextPage,
        isLoadingMore: false,
        skippedRows: now.skippedRows + result.skippedRows,
        serverSummary: result.summary,
      ));
    } catch (e) {
      final now = state;
      if (listNo != _listNo || now is! SalesHistoryLoaded) return;
      emit(now.copyWith(isLoadingMore: false, loadMoreFailed: true));
    }
  }

  Future<void> _onRefundSale(
      SalesHistoryRefundSale event, Emitter<SalesHistoryState> emit) async {
    // A sale can be opened from the dashboard, before the history was loaded.
    final loaded = state;
    final currentState = loaded is SalesHistoryLoaded
        ? loaded
        : const SalesHistoryLoaded(sales: [], total: 0, totalPages: 0);
    emit(currentState.copyWith(isRefunding: true, clearRefundError: true));
    try {
      final refundedSale = await _saleRepository.refundSale(
        event.storeId,
        event.saleId,
        event.refundData,
      );
      final now = _loadedOr(currentState);
      emit(now.copyWith(
        sales: [
          for (final sale in now.sales)
            sale.id == event.saleId ? refundedSale : sale,
        ],
        serverSummary: _summaryAfterRefund(now, refundedSale),
        isRefunding: false,
        clearRefundError: true,
      ));
    } catch (e) {
      emit(_loadedOr(currentState).copyWith(
        isRefunding: false,
        refundError: mapErrorToAppMessage(e),
      ));
    }
  }

  /// More rows may have loaded while the refund was on its way.
  SalesHistoryLoaded _loadedOr(SalesHistoryLoaded fallback) {
    final now = state;
    return now is SalesHistoryLoaded ? now : fallback;
  }

  /// The server counted before the refund, so take off what was handed back.
  SalesSummary? _summaryAfterRefund(SalesHistoryLoaded now, Sale refunded) {
    final summary = now.serverSummary;
    final before = now.sales.where((s) => s.id == refunded.id).firstOrNull;
    if (summary == null || before == null) return summary;
    return (
      count: summary.count - (!before.isUndone && refunded.isUndone ? 1 : 0),
      netRevenue: roundMoney(
          summary.netRevenue - before.keptAmount + refunded.keptAmount),
    );
  }
}
