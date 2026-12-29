import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/errors/app_message.dart';
import '../../../core/errors/error_messages.dart';
import '../../../core/errors/exceptions.dart';
import '../../../domain/repositories/auth_repository.dart';

class ChangePasswordState extends Equatable {
  final bool loading;
  final bool changed;
  final AppMessage? error;

  const ChangePasswordState({
    this.loading = false,
    this.changed = false,
    this.error,
  });

  @override
  List<Object?> get props => [loading, changed, error];
}

/// Apart from `SettingsBloc`: the pages underneath show that one's state, and
/// they lost their content whenever the password was changed or refused.
class ChangePasswordCubit extends Cubit<ChangePasswordState> {
  final AuthRepository _authRepository;

  ChangePasswordCubit({required AuthRepository authRepository})
      : _authRepository = authRepository,
        super(const ChangePasswordState());

  Future<void> change({
    required String currentPassword,
    required String newPassword,
  }) async {
    emit(const ChangePasswordState(loading: true));
    ChangePasswordState result;
    try {
      await _authRepository.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
      result = const ChangePasswordState(changed: true);
    } on ServerException catch (e) {
      // The form checks the new password, so a 400 is about the current one.
      result = ChangePasswordState(
        error: e.statusCode == 400
            ? AppMessage.wrongPassword
            : mapErrorToAppMessage(e),
      );
    } catch (e) {
      result = ChangePasswordState(error: mapErrorToAppMessage(e));
    }
    if (!isClosed) emit(result);
  }
}
