import 'package:equatable/equatable.dart';
import '../../../core/errors/app_message.dart';
import '../../../domain/entities/product.dart';
import '../../../domain/repositories/product_repository.dart';

abstract class ProductListState extends Equatable {
  const ProductListState();
  @override
  List<Object?> get props => [];
}

class ProductListInitial extends ProductListState {}
class ProductListLoading extends ProductListState {}

class ProductListLoaded extends ProductListState {
  final List<Product> products;
  final int total;
  final int totalPages;
  final int currentPage;
  final String? search;
  final String? categoryId;
  final String? stock;

  /// Null when the server did not count, as when there is no network.
  final StockSummary? summary;
  final bool isLoadingMore;

  /// The next page did not arrive. It is not asked for again by itself.
  final bool loadMoreFailed;

  const ProductListLoaded({
    required this.products,
    required this.total,
    required this.totalPages,
    this.currentPage = 1,
    this.search,
    this.categoryId,
    this.stock,
    this.summary,
    this.isLoadingMore = false,
    this.loadMoreFailed = false,
  });

  bool get hasMore => currentPage < totalPages;

  /// Nothing narrowed this list down. The till and the catalogue share it, and
  /// the till must not offer what the catalogue was searched for.
  bool get isWholeCatalogue =>
      (search ?? '').isEmpty && categoryId == null && stock == null;

  ProductListLoaded copyWith({
    List<Product>? products,
    int? total,
    int? totalPages,
    int? currentPage,
    bool? isLoadingMore,
    bool? loadMoreFailed,
  }) {
    return ProductListLoaded(
      products: products ?? this.products,
      total: total ?? this.total,
      totalPages: totalPages ?? this.totalPages,
      currentPage: currentPage ?? this.currentPage,
      search: search,
      categoryId: categoryId,
      stock: stock,
      summary: summary,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      loadMoreFailed: loadMoreFailed ?? this.loadMoreFailed,
    );
  }

  @override
  List<Object?> get props => [
        products,
        total,
        totalPages,
        currentPage,
        search,
        categoryId,
        stock,
        summary,
        isLoadingMore,
        loadMoreFailed,
      ];
}

class ProductListError extends ProductListState {
  final AppMessage message;
  const ProductListError(this.message);
  @override
  List<Object?> get props => [message];
}
