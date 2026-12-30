import 'package:equatable/equatable.dart';
import '../../../core/errors/app_message.dart';
import '../../../domain/entities/customer.dart';

abstract class CustomerListState extends Equatable {
  const CustomerListState();
  @override
  List<Object?> get props => [];
}

class CustomerListInitial extends CustomerListState {}

class CustomerListLoading extends CustomerListState {}

class CustomerListLoaded extends CustomerListState {
  final List<Customer> customers;
  final int total;
  final int totalPages;
  final int currentPage;
  final String? search;
  final String? filter;

  /// What everyone in the list owes, or is owed, counted by the server.
  final double? totalDebt;
  final bool isLoadingMore;

  /// The next page did not arrive. It is not asked for again by itself.
  final bool loadMoreFailed;

  const CustomerListLoaded({
    required this.customers,
    required this.total,
    required this.totalPages,
    this.currentPage = 1,
    this.search,
    this.filter,
    this.totalDebt,
    this.isLoadingMore = false,
    this.loadMoreFailed = false,
  });

  bool get hasMore => currentPage < totalPages;

  CustomerListLoaded copyWith({
    List<Customer>? customers,
    int? total,
    int? totalPages,
    int? currentPage,
    bool? isLoadingMore,
    bool? loadMoreFailed,
  }) {
    return CustomerListLoaded(
      customers: customers ?? this.customers,
      total: total ?? this.total,
      totalPages: totalPages ?? this.totalPages,
      currentPage: currentPage ?? this.currentPage,
      search: search,
      filter: filter,
      totalDebt: totalDebt,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      loadMoreFailed: loadMoreFailed ?? this.loadMoreFailed,
    );
  }

  @override
  List<Object?> get props => [
        customers,
        total,
        totalPages,
        currentPage,
        search,
        filter,
        totalDebt,
        isLoadingMore,
        loadMoreFailed,
      ];
}

class CustomerListError extends CustomerListState {
  final AppMessage message;
  const CustomerListError(this.message);
  @override
  List<Object?> get props => [message];
}

class CustomerFormLoading extends CustomerListState {}

class CustomerFormSuccess extends CustomerListState {
  final Customer customer;
  final bool isEditing;
  const CustomerFormSuccess({required this.customer, required this.isEditing});
  @override
  List<Object?> get props => [customer, isEditing];
}

class CustomerFormError extends CustomerListState {
  final AppMessage message;
  const CustomerFormError(this.message);
  @override
  List<Object?> get props => [message];
}
