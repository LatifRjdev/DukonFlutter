import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/errors/error_messages.dart';
import '../../../domain/repositories/finance_repository.dart';
import 'finance_event.dart';
import 'finance_state.dart';

class FinanceBloc extends Bloc<FinanceEvent, FinanceState> {
  final FinanceRepository _financeRepository;

  /// The request whose answer is on screen, or on its way there.
  FinanceEvent? _shown;

  FinanceBloc({required FinanceRepository financeRepository})
      : _financeRepository = financeRepository,
        super(FinanceInitial()) {
    on<FinanceDashboardRequested>(_load);
    on<FinancePeriodChanged>(_load);
    on<FinanceRefreshRequested>(_onRefreshRequested);
  }

  Future<FinanceLoaded> _fetch(FinanceEvent request) async => switch (request) {
        FinancePeriodChanged(:final storeId, :final period) => FinanceLoaded(
            summary: await _financeRepository.getSummary(storeId, period: period),
            period: period,
          ),
        FinanceDashboardRequested(:final storeId, :final startDate, :final endDate) =>
          FinanceLoaded(
            summary: await _financeRepository.getDashboard(
              storeId,
              startDate: startDate,
              endDate: endDate,
            ),
          ),
        _ => throw ArgumentError.value(request, 'request'),
      };

  Future<void> _load(FinanceEvent request, Emitter<FinanceState> emit) async {
    _shown = request;
    emit(FinanceLoading());
    try {
      final loaded = await _fetch(request);
      if (identical(_shown, request)) emit(loaded);
    } catch (e) {
      if (identical(_shown, request)) emit(FinanceError(mapErrorToAppMessage(e)));
    }
  }

  Future<void> _onRefreshRequested(FinanceRefreshRequested event, Emitter<FinanceState> emit) async {
    final request = _shown;
    if (request == null || state is FinanceLoading) return;
    if (state is! FinanceLoaded) return _load(request, emit);
    try {
      final loaded = await _fetch(request);
      if (identical(_shown, request)) emit(loaded);
    } catch (e) {
      final old = state;
      if (!identical(_shown, request) || old is! FinanceLoaded) return;
      emit(FinanceLoaded(
        summary: old.summary,
        period: old.period,
        refreshError: mapErrorToAppMessage(e),
      ));
    }
  }
}
