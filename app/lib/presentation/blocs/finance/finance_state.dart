import 'package:equatable/equatable.dart';
import '../../../core/errors/app_message.dart';
import '../../../domain/entities/finance_summary.dart';

abstract class FinanceState extends Equatable {
  const FinanceState();
  @override
  List<Object?> get props => [];
}

class FinanceInitial extends FinanceState {}
class FinanceLoading extends FinanceState {}

class FinanceLoaded extends FinanceState {
  final FinanceSummary summary;
  final String period;

  /// Why these figures could not be brought up to date.
  final AppMessage? refreshError;
  const FinanceLoaded({
    required this.summary,
    this.period = 'month',
    this.refreshError,
  });
  @override
  List<Object?> get props => [summary, period, refreshError];
}

class FinanceError extends FinanceState {
  final AppMessage message;
  const FinanceError(this.message);
  @override
  List<Object?> get props => [message];
}
