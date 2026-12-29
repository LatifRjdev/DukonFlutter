import 'package:equatable/equatable.dart';

abstract class ProductListEvent extends Equatable {
  const ProductListEvent();
  @override
  List<Object?> get props => [];
}

class ProductListLoadRequested extends ProductListEvent {
  final String storeId;
  final String? search;
  final String? categoryId;
  final String? stock;
  final int page;
  const ProductListLoadRequested({
    required this.storeId,
    this.search,
    this.categoryId,
    this.stock,
    this.page = 1,
  });
  @override
  List<Object?> get props => [storeId, search, categoryId, stock, page];
}

/// Asks for the page after the last one shown.
class ProductListLoadMore extends ProductListEvent {}

class ProductListSearchChanged extends ProductListEvent {
  final String query;

  /// Skips the pause that waits for typing to end. For a scanned barcode,
  /// which arrives whole.
  final bool immediate;
  final String? stock;
  const ProductListSearchChanged(this.query, {this.immediate = false, this.stock});
  @override
  List<Object?> get props => [query, immediate, stock];
}

class ProductListCategoryFilterChanged extends ProductListEvent {
  final String? categoryId;
  const ProductListCategoryFilterChanged(this.categoryId);
  @override
  List<Object?> get props => [categoryId];
}

class ProductDeleteRequested extends ProductListEvent {
  final String storeId;
  final String productId;
  const ProductDeleteRequested({required this.storeId, required this.productId});
  @override
  List<Object?> get props => [storeId, productId];
}
