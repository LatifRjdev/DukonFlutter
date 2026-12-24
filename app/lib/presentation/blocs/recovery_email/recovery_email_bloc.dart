import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/errors/app_message.dart';
import '../../../core/errors/error_messages.dart';
import '../../../core/errors/exceptions.dart';
import '../../../domain/repositories/auth_repository.dart';

sealed class RecoveryEmailEvent {
  const RecoveryEmailEvent();
}

class RecoveryEmailCodeRequested extends RecoveryEmailEvent {
  final String email;
  final String password;
  const RecoveryEmailCodeRequested(this.email, this.password);
}

class RecoveryEmailCodeSubmitted extends RecoveryEmailEvent {
  final String code;
  const RecoveryEmailCodeSubmitted(this.code);
}

/// Back to typing the address.
class RecoveryEmailAddressReopened extends RecoveryEmailEvent {
  const RecoveryEmailAddressReopened();
}

class RecoveryEmailState extends Equatable {
  /// Where the code went; null while the address is still being typed.
  final String? sentTo;
  final bool loading;
  final bool confirmed;
  final AppMessage? error;

  const RecoveryEmailState({
    this.sentTo,
    this.loading = false,
    this.confirmed = false,
    this.error,
  });

  @override
  List<Object?> get props => [sentTo, loading, confirmed, error];
}

class RecoveryEmailBloc extends Bloc<RecoveryEmailEvent, RecoveryEmailState> {
  final AuthRepository _authRepository;

  RecoveryEmailBloc({required AuthRepository authRepository})
      : _authRepository = authRepository,
        super(const RecoveryEmailState()) {
    on<RecoveryEmailCodeRequested>((event, emit) async {
      final sentTo = state.sentTo;
      emit(RecoveryEmailState(sentTo: sentTo, loading: true));
      try {
        await _authRepository.requestRecoveryEmail(event.email, event.password);
        emit(RecoveryEmailState(sentTo: event.email));
      } catch (e) {
        emit(RecoveryEmailState(
          sentTo: sentTo,
          error: _message(e, 403, AppMessage.wrongPassword),
        ));
      }
    });
    on<RecoveryEmailCodeSubmitted>((event, emit) async {
      final sentTo = state.sentTo;
      emit(RecoveryEmailState(sentTo: sentTo, loading: true));
      try {
        await _authRepository.confirmRecoveryEmail(event.code);
        emit(RecoveryEmailState(sentTo: sentTo, confirmed: true));
      } catch (e) {
        emit(RecoveryEmailState(
          sentTo: sentTo,
          error: _message(e, 400, AppMessage.wrongCode),
        ));
      }
    });
    on<RecoveryEmailAddressReopened>(
      (_, emit) => emit(const RecoveryEmailState()),
    );
  }

  AppMessage _message(Object error, int status, AppMessage message) =>
      error is ServerException && error.statusCode == status
          ? message
          : mapErrorToAppMessage(error);
}
