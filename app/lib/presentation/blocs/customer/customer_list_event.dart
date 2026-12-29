import 'package:equatable/equatable.dart';

abstract class CustomerListEvent extends Equatable {
  const CustomerListEvent();
  @override
  List<Object?> get props => [];
}

class CustomerListLoadRequested extends CustomerListEvent {
  final String storeId;
  final int page;
  final String? search;
  final String? filter;
  const CustomerListLoadRequested({
    required this.storeId,
    this.page = 1,
    this.search,
    this.filter,
  });
  @override
  List<Object?> get props => [storeId, page, search, filter];
}

/// Asks for the page after the last one shown.
class CustomerListLoadMore extends CustomerListEvent {}

class CustomerListSearchChanged extends CustomerListEvent {
  final String query;
  final String? filter;
  const CustomerListSearchChanged(this.query, {this.filter});
  @override
  List<Object?> get props => [query, filter];
}

class CustomerCreateRequested extends CustomerListEvent {
  final String storeId;
  final Map<String, dynamic> data;
  const CustomerCreateRequested({required this.storeId, required this.data});
  @override
  List<Object?> get props => [storeId, data];
}

class CustomerUpdateRequested extends CustomerListEvent {
  final String storeId;
  final String customerId;
  final Map<String, dynamic> data;
  const CustomerUpdateRequested({
    required this.storeId,
    required this.customerId,
    required this.data,
  });
  @override
  List<Object?> get props => [storeId, customerId, data];
}
