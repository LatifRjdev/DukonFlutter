import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/errors/app_message.dart';
import '../../../core/errors/error_messages.dart';
import '../../../domain/repositories/investment_repository.dart';
import 'investment_event.dart';
import 'investment_state.dart';

class InvestmentBloc extends Bloc<InvestmentEvent, InvestmentState> {
  final InvestmentRepository _investmentRepository;

  InvestmentBloc({required InvestmentRepository investmentRepository})
      : _investmentRepository = investmentRepository,
        super(InvestmentInitial()) {
    on<InvestmentListRequested>(_onListRequested);
    on<InvestmentLoadMore>(_onLoadMore);
    on<InvestmentSummaryRequested>(_onSummaryRequested);
    on<InvestmentCreateRequested>(_onCreateRequested);
    on<InvestmentUpdateRequested>(_onUpdateRequested);
    on<InvestmentDeleteRequested>(_onDeleteRequested);
  }

  /// Counts the lists asked for. An answer to an earlier one is dropped, or a
  /// slow reply would replace or extend the list that was asked for last.
  int _listNo = 0;
  String _storeId = '';

  Future<void> _onListRequested(InvestmentListRequested event, Emitter<InvestmentState> emit) async {
    _storeId = event.storeId;
    final listNo = ++_listNo;
    // Spec E D.1: avoid Loading flicker on filter switch by reusing
    // the previous Loaded state with isRefreshing=true.
    final prevState = state;
    if (prevState is InvestmentLoaded) {
      emit(prevState.copyWith(isRefreshing: true));
    } else {
      emit(InvestmentLoading());
    }
    try {
      final result = await _investmentRepository.getInvestments(
        event.storeId,
        page: event.page,
        status: event.status,
      );
      if (listNo != _listNo) return;
      emit(InvestmentLoaded(
        investments: result.data,
        total: result.total,
        totalPages: result.totalPages,
        currentPage: event.page,
        selectedStatus: event.status,
        isRefreshing: false,
      ));
    } catch (e) {
      if (listNo != _listNo) return;
      emit(InvestmentError(mapErrorToAppMessage(e)));
    }
  }

  Future<void> _onLoadMore(InvestmentLoadMore event, Emitter<InvestmentState> emit) async {
    final asked = state;
    if (asked is! InvestmentLoaded || !asked.hasMore || asked.isLoadingMore) return;
    final listNo = _listNo;
    emit(asked.copyWith(isLoadingMore: true, loadMoreFailed: false));
    try {
      final nextPage = asked.currentPage + 1;
      final result = await _investmentRepository.getInvestments(
        _storeId,
        page: nextPage,
        status: asked.selectedStatus,
      );
      final now = state;
      if (listNo != _listNo || now is! InvestmentLoaded) return;
      // A row added since the first page pushes the last ones onto this one.
      final shown = {for (final item in now.investments) item.id};
      emit(now.copyWith(
        investments: [
          ...now.investments,
          ...result.data.where((item) => !shown.contains(item.id)),
        ],
        total: result.total,
        totalPages: result.totalPages,
        currentPage: nextPage,
        isLoadingMore: false,
      ));
    } catch (e) {
      final now = state;
      if (listNo != _listNo || now is! InvestmentLoaded) return;
      emit(now.copyWith(isLoadingMore: false, loadMoreFailed: true));
    }
  }

  Future<void> _onSummaryRequested(InvestmentSummaryRequested event, Emitter<InvestmentState> emit) async {
    emit(InvestmentLoading());
    try {
      final summary = await _investmentRepository.getSummary(event.storeId);
      emit(InvestmentSummaryLoaded(summary));
    } catch (e) {
      emit(InvestmentError(mapErrorToAppMessage(e)));
    }
  }

  Future<void> _onCreateRequested(InvestmentCreateRequested event, Emitter<InvestmentState> emit) async {
    emit(InvestmentLoading());
    try {
      await _investmentRepository.createInvestment(event.storeId, event.data);
      emit(const InvestmentActionSuccess(AppMessage.investmentCreated));
      // Spec E D.2: yield to event loop so BlocBuilder consumers see
      // the success state before it's overwritten by the chained reload.
      await Future<void>.delayed(Duration.zero);
      add(InvestmentListRequested(storeId: event.storeId));
    } catch (e) {
      emit(InvestmentError(mapErrorToAppMessage(e)));
    }
  }

  Future<void> _onUpdateRequested(InvestmentUpdateRequested event, Emitter<InvestmentState> emit) async {
    emit(InvestmentLoading());
    try {
      await _investmentRepository.updateInvestment(event.storeId, event.id, event.data);
      emit(const InvestmentActionSuccess(AppMessage.investmentUpdated));
      // Spec E D.2: yield to event loop so BlocBuilder consumers see
      // the success state before it's overwritten by the chained reload.
      await Future<void>.delayed(Duration.zero);
      add(InvestmentListRequested(storeId: event.storeId));
    } catch (e) {
      emit(InvestmentError(mapErrorToAppMessage(e)));
    }
  }

  Future<void> _onDeleteRequested(InvestmentDeleteRequested event, Emitter<InvestmentState> emit) async {
    emit(InvestmentLoading());
    try {
      await _investmentRepository.deleteInvestment(event.storeId, event.id);
      emit(const InvestmentActionSuccess(AppMessage.investmentDeleted));
      // Spec E D.2: yield to event loop so BlocBuilder consumers see
      // the success state before it's overwritten by the chained reload.
      await Future<void>.delayed(Duration.zero);
      add(InvestmentListRequested(storeId: event.storeId));
    } catch (e) {
      emit(InvestmentError(mapErrorToAppMessage(e)));
    }
  }
}
