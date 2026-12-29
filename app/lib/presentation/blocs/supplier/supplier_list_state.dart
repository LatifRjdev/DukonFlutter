import 'package:equatable/equatable.dart';
import '../../../core/errors/app_message.dart';
import '../../../domain/entities/supplier.dart';

abstract class SupplierListState extends Equatable {
  const SupplierListState();
  @override
  List<Object?> get props => [];
}

class SupplierListInitial extends SupplierListState {}

class SupplierListLoading extends SupplierListState {}

class SupplierListLoaded extends SupplierListState {
  final List<Supplier> suppliers;
  final int total;
  final int totalPages;
  final int currentPage;
  final String? search;

  /// What everyone in the list owes, or is owed, counted by the server.
  final double? totalDebt;
  final bool isLoadingMore;

  /// The next page did not arrive. It is not asked for again by itself.
  final bool loadMoreFailed;

  const SupplierListLoaded({
    required this.suppliers,
    required this.total,
    required this.totalPages,
    this.currentPage = 1,
    this.search,
    this.totalDebt,
    this.isLoadingMore = false,
    this.loadMoreFailed = false,
  });

  bool get hasMore => currentPage < totalPages;

  SupplierListLoaded copyWith({
    List<Supplier>? suppliers,
    int? total,
    int? totalPages,
    int? currentPage,
    bool? isLoadingMore,
    bool? loadMoreFailed,
  }) {
    return SupplierListLoaded(
      suppliers: suppliers ?? this.suppliers,
      total: total ?? this.total,
      totalPages: totalPages ?? this.totalPages,
      currentPage: currentPage ?? this.currentPage,
      search: search,
      totalDebt: totalDebt,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      loadMoreFailed: loadMoreFailed ?? this.loadMoreFailed,
    );
  }

  @override
  List<Object?> get props => [
        suppliers,
        total,
        totalPages,
        currentPage,
        search,
        totalDebt,
        isLoadingMore,
        loadMoreFailed,
      ];
}

class SupplierListError extends SupplierListState {
  final AppMessage message;
  const SupplierListError(this.message);
  @override
  List<Object?> get props => [message];
}

class SupplierFormLoading extends SupplierListState {}

class SupplierFormSuccess extends SupplierListState {
  final Supplier supplier;
  final bool isEditing;
  const SupplierFormSuccess({required this.supplier, required this.isEditing});
  @override
  List<Object?> get props => [supplier, isEditing];
}

class SupplierFormError extends SupplierListState {
  final AppMessage message;
  const SupplierFormError(this.message);
  @override
  List<Object?> get props => [message];
}
