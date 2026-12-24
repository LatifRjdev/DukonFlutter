import 'package:equatable/equatable.dart';

abstract class SalesHistoryEvent extends Equatable {
  const SalesHistoryEvent();
  @override
  List<Object?> get props => [];
}

/// Loads the first page. The filters are the whole set, not a change to the
/// previous one: the page shows them, so the page says what they are.
class SalesHistoryLoadRequested extends SalesHistoryEvent {
  final String storeId;
  final DateTime? dateFrom;
  final DateTime? dateTo;
  final String? paymentType;
  final String? status;
  const SalesHistoryLoadRequested({
    required this.storeId,
    this.dateFrom,
    this.dateTo,
    this.paymentType,
    this.status,
  });
  @override
  List<Object?> get props => [storeId, dateFrom, dateTo, paymentType, status];
}

class SalesHistoryLoadMore extends SalesHistoryEvent {}

class SalesHistoryRefundSale extends SalesHistoryEvent {
  final String storeId;
  final String saleId;
  final Map<String, dynamic> refundData;
  const SalesHistoryRefundSale({
    required this.storeId,
    required this.saleId,
    required this.refundData,
  });
  @override
  List<Object?> get props => [storeId, saleId, refundData];
}
