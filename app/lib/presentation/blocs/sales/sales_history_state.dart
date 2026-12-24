import 'package:equatable/equatable.dart';
import '../../../core/errors/app_message.dart';
import '../../../core/utils/money.dart';
import '../../../domain/entities/sale.dart';
import '../../../domain/repositories/sale_repository.dart';

abstract class SalesHistoryState extends Equatable {
  const SalesHistoryState();
  @override
  List<Object?> get props => [];
}

class SalesHistoryInitial extends SalesHistoryState {}

class SalesHistoryLoading extends SalesHistoryState {}

class SalesHistoryLoaded extends SalesHistoryState {
  final List<Sale> sales;
  final int total;
  final int totalPages;
  final int currentPage;
  final DateTime? dateFrom;
  final DateTime? dateTo;
  final String? paymentType;
  final String? status;
  final bool isLoadingMore;

  /// The next page did not arrive. It is not asked for again by itself.
  final bool loadMoreFailed;
  final bool isRefunding;
  final AppMessage? refundError;
  final int skippedRows;

  /// Null when the server did not count, see [SalesPage].
  final SalesSummary? serverSummary;

  const SalesHistoryLoaded({
    required this.sales,
    required this.total,
    required this.totalPages,
    this.currentPage = 1,
    this.dateFrom,
    this.dateTo,
    this.paymentType,
    this.status,
    this.isLoadingMore = false,
    this.loadMoreFailed = false,
    this.isRefunding = false,
    this.refundError,
    this.skippedRows = 0,
    this.serverSummary,
  });

  bool get hasMore => currentPage < totalPages;

  /// The whole filtered period, or the loaded rows when that is all we know.
  SalesSummary get summary =>
      serverSummary ??
      (
        count: sales.where((s) => !s.isUndone).length,
        netRevenue:
            roundMoney(sales.fold<double>(0, (sum, s) => sum + s.keptAmount)),
      );

  SalesHistoryLoaded copyWith({
    List<Sale>? sales,
    int? total,
    int? totalPages,
    int? currentPage,
    bool? isLoadingMore,
    bool? loadMoreFailed,
    bool? isRefunding,
    AppMessage? refundError,
    int? skippedRows,
    SalesSummary? serverSummary,
    bool clearRefundError = false,
  }) {
    return SalesHistoryLoaded(
      sales: sales ?? this.sales,
      total: total ?? this.total,
      totalPages: totalPages ?? this.totalPages,
      currentPage: currentPage ?? this.currentPage,
      dateFrom: dateFrom,
      dateTo: dateTo,
      paymentType: paymentType,
      status: status,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      loadMoreFailed: loadMoreFailed ?? this.loadMoreFailed,
      isRefunding: isRefunding ?? this.isRefunding,
      refundError: clearRefundError ? null : (refundError ?? this.refundError),
      skippedRows: skippedRows ?? this.skippedRows,
      serverSummary: serverSummary ?? this.serverSummary,
    );
  }

  @override
  List<Object?> get props => [
        sales,
        total,
        totalPages,
        currentPage,
        dateFrom,
        dateTo,
        paymentType,
        status,
        isLoadingMore,
        loadMoreFailed,
        isRefunding,
        refundError,
        skippedRows,
        serverSummary,
      ];
}

class SalesHistoryError extends SalesHistoryState {
  final AppMessage message;
  const SalesHistoryError(this.message);
  @override
  List<Object?> get props => [message];
}
