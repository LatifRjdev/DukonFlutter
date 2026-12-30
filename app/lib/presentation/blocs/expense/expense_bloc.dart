import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/errors/app_message.dart';
import '../../../core/errors/error_messages.dart';
import '../../../domain/entities/expense.dart';
import '../../../domain/repositories/expense_repository.dart';
import 'expense_event.dart';
import 'expense_state.dart';

class ExpenseBloc extends Bloc<ExpenseEvent, ExpenseState> {
  final ExpenseRepository _expenseRepository;

  ExpenseBloc({required ExpenseRepository expenseRepository})
      : _expenseRepository = expenseRepository,
        super(ExpenseInitial()) {
    on<ExpenseListRequested>(_onListRequested);
    on<ExpenseLoadMore>(_onLoadMore);
    on<ExpenseCreateRequested>(_onCreateRequested);
    on<ExpenseUpdateRequested>(_onUpdateRequested);
    on<ExpenseDeleteRequested>(_onDeleteRequested);
  }

  /// Counts the lists asked for. An answer to an earlier one is dropped, or a
  /// slow reply would replace or extend the list that was asked for last.
  int _listNo = 0;

  /// What the list on screen was asked with, for its next page.
  ExpenseListRequested? _asked;

  /// The list as it was last asked for, so a change does not drop its filter.
  ExpenseListRequested _sameList(String storeId) {
    final asked = _asked;
    return asked != null && asked.storeId == storeId
        ? asked
        : ExpenseListRequested(storeId: storeId);
  }

  Future<void> _onListRequested(ExpenseListRequested event, Emitter<ExpenseState> emit) async {
    final listNo = ++_listNo;
    _asked = event;
    emit(ExpenseLoading());
    try {
      final result = await _expenseRepository.getExpenses(
        event.storeId,
        page: event.page,
        category: event.category,
        startDate: event.startDate,
        endDate: event.endDate,
      );
      final todayAmount = await _todayAmount(event, result.data, result.total);
      if (listNo != _listNo) return;
      emit(ExpenseLoaded(
        expenses: result.data,
        total: result.total,
        totalPages: result.totalPages,
        currentPage: event.page,
        selectedCategory: event.category,
        totalAmount: result.totalAmount,
        todayAmount: todayAmount,
      ));
    } catch (e) {
      if (listNo != _listNo) return;
      emit(ExpenseError(mapErrorToAppMessage(e)));
    }
  }

  /// The newest come first, so today is all here unless it fills the page.
  Future<double?> _todayAmount(
    ExpenseListRequested event,
    List<Expense> newest,
    int total,
  ) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    if (newest.length >= total || newest.any((e) => e.date.isBefore(today))) {
      return null;
    }
    final result = await _expenseRepository.getExpenses(
      event.storeId,
      category: event.category,
      startDate: today,
      limit: 1,
    );
    return result.totalAmount;
  }

  Future<void> _onLoadMore(ExpenseLoadMore event, Emitter<ExpenseState> emit) async {
    final asked = state;
    final request = _asked;
    if (request == null || asked is! ExpenseLoaded || !asked.hasMore || asked.isLoadingMore) return;
    final listNo = _listNo;
    emit(asked.copyWith(isLoadingMore: true, loadMoreFailed: false));
    try {
      final nextPage = asked.currentPage + 1;
      final result = await _expenseRepository.getExpenses(
        request.storeId,
        page: nextPage,
        category: request.category,
        startDate: request.startDate,
        endDate: request.endDate,
      );
      final now = state;
      if (listNo != _listNo || now is! ExpenseLoaded) return;
      // A row added since the first page pushes the last ones onto this one.
      final shown = {for (final item in now.expenses) item.id};
      emit(now.copyWith(
        expenses: [
          ...now.expenses,
          ...result.data.where((item) => !shown.contains(item.id)),
        ],
        total: result.total,
        totalPages: result.totalPages,
        currentPage: nextPage,
        isLoadingMore: false,
      ));
    } catch (e) {
      final now = state;
      if (listNo != _listNo || now is! ExpenseLoaded) return;
      emit(now.copyWith(isLoadingMore: false, loadMoreFailed: true));
    }
  }

  Future<void> _onCreateRequested(ExpenseCreateRequested event, Emitter<ExpenseState> emit) async {
    final before = state;
    emit(ExpenseLoading());
    try {
      final created =
          await _expenseRepository.createExpense(event.storeId, event.data);
      final onPhoneOnly = created.id.startsWith('temp_');
      emit(ExpenseActionSuccess(onPhoneOnly
          ? AppMessage.expenseSavedOffline
          : AppMessage.expenseAdded));
      if (onPhoneOnly && before is ExpenseLoaded) {
        // The list cannot be asked for now: leave the one there was.
        emit(before);
      } else {
        add(_sameList(event.storeId));
      }
    } catch (e) {
      emit(ExpenseError(mapErrorToAppMessage(e)));
    }
  }

  Future<void> _onUpdateRequested(ExpenseUpdateRequested event, Emitter<ExpenseState> emit) async {
    emit(ExpenseLoading());
    try {
      await _expenseRepository.updateExpense(event.storeId, event.id, event.data);
      emit(const ExpenseActionSuccess(AppMessage.expenseUpdated));
      add(_sameList(event.storeId));
    } catch (e) {
      emit(ExpenseError(mapErrorToAppMessage(e)));
    }
  }

  Future<void> _onDeleteRequested(ExpenseDeleteRequested event, Emitter<ExpenseState> emit) async {
    // Deliberately no leading `emit(ExpenseLoading())` here (unlike the
    // other handlers above): emitting it would replace the currently
    // displayed ExpenseLoaded list with a spinner before the delete call
    // has even resolved, and if the call then fails there'd be nothing to
    // restore the list from. Skipping it keeps the list — and the item
    // being deleted — on screen until the outcome is known (SPEC.md #32).
    try {
      await _expenseRepository.deleteExpense(event.storeId, event.id);
      emit(const ExpenseActionSuccess(AppMessage.expenseDeleted));
      add(_sameList(event.storeId));
    } catch (e) {
      emit(ExpenseDeleteFailure(mapErrorToAppMessage(e)));
    }
  }
}
