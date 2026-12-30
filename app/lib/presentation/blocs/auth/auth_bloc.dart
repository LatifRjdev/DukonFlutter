import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import '../../../core/errors/app_message.dart';
import '../../../core/errors/error_messages.dart';
import '../../../core/errors/exceptions.dart';
import '../../../domain/entities/user.dart';
import '../../../domain/repositories/auth_repository.dart';
import 'auth_event.dart';
import 'auth_state.dart';

/// Binds the current user to Sentry's scope so crash/error reports include
/// the user id. Pass `null` on logout to clear the scope.
///
/// Safe no-op when Sentry isn't initialized (dev builds without a DSN) —
/// `configureScope` short-circuits via the no-op hub.
Future<void> _bindSentryUser(User? user) async {
  await Sentry.configureScope((scope) {
    scope.setUser(user == null ? null : SentryUser(id: user.id));
  });
}

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthRepository _authRepository;

  AuthBloc({required AuthRepository authRepository})
      : _authRepository = authRepository,
        super(AuthInitial()) {
    on<AuthCheckRequested>(_onCheckRequested);
    on<AuthVerifyRequested>(_onVerifyRequested);
    on<AuthLoginRequested>(_onLoginRequested);
    on<AuthRegisterRequested>(_onRegisterRequested);
    on<AuthInviteAccepted>(_onInviteAccepted);
    on<AuthLogoutRequested>(_onLogoutRequested);
    on<AuthAccountDeletionRequested>(_onAccountDeletionRequested);
    on<AuthSendOtpRequested>(_onSendOtpRequested);
    on<AuthVerifyOtpRequested>(_onVerifyOtpRequested);
    on<AuthForgotPasswordRequested>(_onForgotPasswordRequested);
    on<AuthResetCodeCheckRequested>(_onResetCodeCheckRequested);
    on<AuthResetPasswordRequested>(_onResetPasswordRequested);
  }

  Future<void> _onCheckRequested(AuthCheckRequested event, Emitter<AuthState> emit) async {
    final isAuth = await _authRepository.isAuthenticated();
    if (isAuth) {
      final user = await _authRepository.getCurrentUser();
      if (user != null) {
        await _bindSentryUser(user);
        emit(AuthAuthenticated(user));
      } else {
        await _bindSentryUser(null);
        emit(AuthUnauthenticated());
      }
    } else {
      await _bindSentryUser(null);
      emit(AuthUnauthenticated());
    }
  }

  Future<void> _onVerifyRequested(
    AuthVerifyRequested event,
    Emitter<AuthState> emit,
  ) async {
    // Cheap guard — never round-trip if we don't believe we're logged in.
    // Stops a logged-out splash/login screen from pinging /users/me every
    // time the OS resumes the process.
    if (state is! AuthAuthenticated) return;

    try {
      final user = await _authRepository.verifyToken();
      // Re-emit Authenticated with the (possibly updated) user so any
      // listeners pick up a fresh profile. Equatable on AuthAuthenticated
      // means an unchanged user is a no-op for buildWhen consumers.
      await _bindSentryUser(user);
      emit(AuthAuthenticated(user));
    } on UnauthorizedException {
      // Server says the token is revoked — eject the user. The router's
      // redirect rule + the ApiInterceptor's onSessionExpired callback
      // will land us on /login.
      await _authRepository.logout();
      await _bindSentryUser(null);
      emit(AuthUnauthenticated());
    } catch (_) {
      // Network errors, server 5xx, etc. don't tell us anything about the
      // auth state — keep the user where they are. The next real API call
      // will surface a 401 if the token genuinely is dead.
    }
  }

  Future<void> _onLoginRequested(AuthLoginRequested event, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    try {
      final result = await _authRepository.login(phone: event.phone, password: event.password);
      await _bindSentryUser(result.user);
      emit(AuthAuthenticated(result.user));
    } on UnauthorizedException {
      emit(const AuthFailure(AppMessage.wrongCredentials));
    } on ServerException catch (e) {
      emit(AuthFailure(e.statusCode == 403
          ? AppMessage.accountBlocked
          : mapErrorToAppMessage(e)));
    } catch (e) {
      emit(AuthFailure(mapErrorToAppMessage(e)));
    }
  }

  Future<void> _onRegisterRequested(AuthRegisterRequested event, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    try {
      final result = await _authRepository.register(
        phone: event.phone,
        password: event.password,
        name: event.name,
        email: event.email,
      );
      await _bindSentryUser(result.user);
      emit(AuthAuthenticated(result.user));
    } on ServerException catch (e) {
      emit(AuthFailure(e.statusCode == 409
          ? AppMessage.phoneTaken
          : mapErrorToAppMessage(e)));
    } catch (e) {
      emit(AuthFailure(mapErrorToAppMessage(e)));
    }
  }

  Future<void> _onInviteAccepted(AuthInviteAccepted event, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    try {
      final result = await _authRepository.acceptInvite(
        phone: event.phone,
        code: event.code,
        password: event.password,
      );
      await _bindSentryUser(result.user);
      emit(AuthAuthenticated(result.user));
    } on ServerException catch (e) {
      emit(AuthFailure(e.statusCode == 400
          ? AppMessage.wrongInviteCode
          : mapErrorToAppMessage(e)));
    } catch (e) {
      emit(AuthFailure(mapErrorToAppMessage(e)));
    }
  }

  Future<void> _onLogoutRequested(AuthLogoutRequested event, Emitter<AuthState> emit) async {
    await _authRepository.logout();
    await _bindSentryUser(null);
    emit(AuthUnauthenticated());
  }

  Future<void> _onAccountDeletionRequested(
    AuthAccountDeletionRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    try {
      await _authRepository.deleteAccount(event.password);
      await _bindSentryUser(null);
      emit(AuthAccountDeleted());
      emit(AuthUnauthenticated());
    } catch (e) {
      emit(AuthFailure(_mapDeletionError(e)));
    }
  }

  /// The two refusals the user can do something about, told apart by status
  /// code. `mapErrorToAppMessage` would flatten them into "Некорректные данные"
  /// and "Недостаточно прав", neither of which says what went wrong — and the
  /// exception's own `message` is diagnostic-only and must not be shown.
  ///
  /// 403 rather than 401 for a wrong password is deliberate on the server side:
  /// the Dio interceptor treats any 401 as an expired token and would refresh
  /// and replay the DELETE. See UsersService.deleteAccount in the API.
  AppMessage _mapDeletionError(Object error) {
    if (error is ServerException) {
      if (error.statusCode == 403) {
        return AppMessage.wrongPassword;
      }
      if (error.statusCode == 400) {
        return AppMessage.accountDeletionStaffRemain;
      }
    }
    return mapErrorToAppMessage(error);
  }

  Future<void> _onSendOtpRequested(AuthSendOtpRequested event, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    try {
      await _authRepository.sendOtp(event.phone);
      emit(AuthOtpSent(phone: event.phone));
    } catch (e) {
      emit(AuthFailure(mapErrorToAppMessage(e)));
    }
  }

  Future<void> _onVerifyOtpRequested(AuthVerifyOtpRequested event, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    try {
      final result = await _authRepository.verifyOtp(event.phone, event.code);
      await _bindSentryUser(result.user);
      emit(AuthAuthenticated(result.user));
    } catch (e) {
      emit(AuthFailure(mapErrorToAppMessage(e)));
    }
  }

  Future<void> _onForgotPasswordRequested(AuthForgotPasswordRequested event, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    try {
      final emailedTo = await _authRepository.forgotPassword(event.phone);
      emit(AuthOtpSent(phone: event.phone, emailedTo: emailedTo));
    } on ServerException catch (e) {
      emit(AuthFailure(e.statusCode == 422
          ? AppMessage.noRecoveryEmail
          : mapErrorToAppMessage(e)));
    } catch (e) {
      emit(AuthFailure(mapErrorToAppMessage(e)));
    }
  }

  Future<void> _onResetCodeCheckRequested(AuthResetCodeCheckRequested event, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    try {
      await _authRepository.verifyResetCode(event.phone, event.code);
      emit(AuthResetCodeAccepted());
    } catch (e) {
      emit(AuthFailure(_mapResetError(e)));
    }
  }

  AppMessage _mapResetError(Object error) =>
      error is ServerException && error.statusCode == 400
          ? AppMessage.wrongCode
          : mapErrorToAppMessage(error);

  Future<void> _onResetPasswordRequested(AuthResetPasswordRequested event, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    try {
      await _authRepository.resetPassword(event.phone, event.code, event.newPassword);
      emit(AuthPasswordResetSuccess());
    } catch (e) {
      emit(AuthFailure(_mapResetError(e)));
    }
  }
}
