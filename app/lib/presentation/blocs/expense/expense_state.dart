import 'package:equatable/equatable.dart';
import '../../../core/errors/app_message.dart';
import '../../../domain/entities/expense.dart';

abstract class ExpenseState extends Equatable {
  const ExpenseState();
  @override
  List<Object?> get props => [];
}

class ExpenseInitial extends ExpenseState {}
class ExpenseLoading extends ExpenseState {}

class ExpenseLoaded extends ExpenseState {
  final List<Expense> expenses;
  final int total;
  final int totalPages;
  final int currentPage;
  final String? selectedCategory;

  /// Counted over the whole list, not just the rows loaded so far.
  final double? totalAmount;
  final double? todayAmount;
  final bool isLoadingMore;

  /// The next page did not arrive. It is not asked for again by itself.
  final bool loadMoreFailed;

  const ExpenseLoaded({
    required this.expenses,
    required this.total,
    required this.totalPages,
    this.currentPage = 1,
    this.selectedCategory,
    this.totalAmount,
    this.todayAmount,
    this.isLoadingMore = false,
    this.loadMoreFailed = false,
  });

  bool get hasMore => currentPage < totalPages;

  ExpenseLoaded copyWith({
    List<Expense>? expenses,
    int? total,
    int? totalPages,
    int? currentPage,
    bool? isLoadingMore,
    bool? loadMoreFailed,
  }) {
    return ExpenseLoaded(
      expenses: expenses ?? this.expenses,
      total: total ?? this.total,
      totalPages: totalPages ?? this.totalPages,
      currentPage: currentPage ?? this.currentPage,
      selectedCategory: selectedCategory,
      totalAmount: totalAmount,
      todayAmount: todayAmount,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      loadMoreFailed: loadMoreFailed ?? this.loadMoreFailed,
    );
  }

  @override
  List<Object?> get props => [
        expenses,
        total,
        totalPages,
        currentPage,
        selectedCategory,
        totalAmount,
        todayAmount,
        isLoadingMore,
        loadMoreFailed,
      ];
}

class ExpenseActionSuccess extends ExpenseState {
  final AppMessage message;
  const ExpenseActionSuccess(this.message);
  @override
  List<Object?> get props => [message];
}

class ExpenseError extends ExpenseState {
  final AppMessage message;
  const ExpenseError(this.message);
  @override
  List<Object?> get props => [message];
}

/// Emitted when [ExpenseDeleteRequested] fails.
///
/// Deliberately a distinct type from [ExpenseError]: the list page treats
/// this as a listener-only event (show a snackbar) and skips rebuilding the
/// list around it, so the still-valid [ExpenseLoaded] list — and the
/// expense that failed to delete — are never wiped off the screen while the
/// error is surfaced (SPEC.md #32).
class ExpenseDeleteFailure extends ExpenseState {
  final AppMessage message;
  const ExpenseDeleteFailure(this.message);
  @override
  List<Object?> get props => [message];
}
