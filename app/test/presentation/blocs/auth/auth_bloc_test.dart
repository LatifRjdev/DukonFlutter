import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:dukonpro/core/errors/app_message.dart';
import 'package:dukonpro/core/errors/exceptions.dart';
import 'package:dukonpro/domain/entities/user.dart';
import 'package:dukonpro/domain/repositories/auth_repository.dart';
import 'package:dukonpro/presentation/blocs/auth/auth_bloc.dart';
import 'package:dukonpro/presentation/blocs/auth/auth_event.dart';
import 'package:dukonpro/presentation/blocs/auth/auth_state.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  late MockAuthRepository repository;

  final testUser = User(
    id: 'u1',
    phone: '+992900000000',
    name: 'Test',
    createdAt: DateTime.utc(2026, 1, 1),
  );

  final loginResult = (
    user: testUser,
    accessToken: 'access-tok',
    refreshToken: 'refresh-tok',
  );

  setUp(() {
    repository = MockAuthRepository();
  });

  group('AuthBloc', () {
    test('initial state is AuthInitial', () {
      expect(
        AuthBloc(authRepository: repository).state,
        isA<AuthInitial>(),
      );
    });

    group('AuthCheckRequested', () {
      blocTest<AuthBloc, AuthState>(
        'emits AuthAuthenticated when repository says authenticated + user loaded',
        setUp: () {
          when(() => repository.isAuthenticated()).thenAnswer((_) async => true);
          when(() => repository.getCurrentUser()).thenAnswer((_) async => testUser);
        },
        build: () => AuthBloc(authRepository: repository),
        act: (bloc) => bloc.add(AuthCheckRequested()),
        expect: () => [AuthAuthenticated(testUser)],
      );

      blocTest<AuthBloc, AuthState>(
        'emits AuthUnauthenticated when isAuthenticated = false',
        setUp: () {
          when(() => repository.isAuthenticated()).thenAnswer((_) async => false);
        },
        build: () => AuthBloc(authRepository: repository),
        act: (bloc) => bloc.add(AuthCheckRequested()),
        expect: () => [isA<AuthUnauthenticated>()],
      );

      blocTest<AuthBloc, AuthState>(
        'emits AuthUnauthenticated when isAuthenticated=true but getCurrentUser=null',
        setUp: () {
          when(() => repository.isAuthenticated()).thenAnswer((_) async => true);
          when(() => repository.getCurrentUser()).thenAnswer((_) async => null);
        },
        build: () => AuthBloc(authRepository: repository),
        act: (bloc) => bloc.add(AuthCheckRequested()),
        expect: () => [isA<AuthUnauthenticated>()],
      );
    });

    group('AuthLoginRequested', () {
      blocTest<AuthBloc, AuthState>(
        'emits [AuthLoading, AuthAuthenticated] on success',
        setUp: () {
          when(() => repository.login(
                phone: '+992900000000',
                password: 'StrongPass99',
              )).thenAnswer((_) async => loginResult);
        },
        build: () => AuthBloc(authRepository: repository),
        act: (bloc) => bloc.add(const AuthLoginRequested(
          phone: '+992900000000',
          password: 'StrongPass99',
        )),
        expect: () => [AuthLoading(), AuthAuthenticated(testUser)],
      );

      blocTest<AuthBloc, AuthState>(
        'should say the phone or password is wrong when login answers 401',
        setUp: () {
          when(() => repository.login(
                phone: any(named: 'phone'),
                password: any(named: 'password'),
              )).thenThrow(const UnauthorizedException());
        },
        build: () => AuthBloc(authRepository: repository),
        act: (bloc) => bloc.add(const AuthLoginRequested(
          phone: '+992900000000',
          password: 'wrong',
        )),
        expect: () => [
          AuthLoading(),
          const AuthFailure(AppMessage.wrongCredentials),
        ],
      );

      blocTest<AuthBloc, AuthState>(
        'should say the account is blocked when login answers 403',
        setUp: () {
          when(() => repository.login(
                phone: any(named: 'phone'),
                password: any(named: 'password'),
              )).thenThrow(const ServerException('blocked', statusCode: 403));
        },
        build: () => AuthBloc(authRepository: repository),
        act: (bloc) => bloc.add(const AuthLoginRequested(
          phone: '+992900000000',
          password: 'StrongPass99',
        )),
        expect: () => [
          AuthLoading(),
          const AuthFailure(AppMessage.accountBlocked),
        ],
      );

      blocTest<AuthBloc, AuthState>(
        'emits AuthFailure with offline message on NetworkException',
        setUp: () {
          when(() => repository.login(
                phone: any(named: 'phone'),
                password: any(named: 'password'),
              )).thenThrow(const NetworkException());
        },
        build: () => AuthBloc(authRepository: repository),
        act: (bloc) => bloc.add(const AuthLoginRequested(
          phone: '+992900000000',
          password: 'StrongPass99',
        )),
        expect: () => [
          AuthLoading(),
          const AuthFailure(AppMessage.offline),
        ],
      );

      blocTest<AuthBloc, AuthState>(
        'never leaks raw exception text (FE-P1-002 regression)',
        setUp: () {
          when(() => repository.login(
                phone: any(named: 'phone'),
                password: any(named: 'password'),
              )).thenThrow(Exception('http://10.0.2.2:4455/internal-host'));
        },
        build: () => AuthBloc(authRepository: repository),
        act: (bloc) => bloc.add(const AuthLoginRequested(
          phone: '+992900000000',
          password: 'StrongPass99',
        )),
        expect: () => [
          AuthLoading(),
          // AuthFailure.message is an AppMessage, so it cannot carry the
          // internal host at all — the leak property this used to probe at
          // runtime is now enforced by the type. What is still worth
          // asserting is which message an unrecognised exception maps to.
          predicate<AuthState>(
              (s) => s is AuthFailure && s.message == AppMessage.unknownError,
              'AuthFailure(unknownError)'),
        ],
      );
    });

    group('AuthRegisterRequested', () {
      blocTest<AuthBloc, AuthState>(
        'emits [AuthLoading, AuthAuthenticated] on success',
        setUp: () {
          when(() => repository.register(
                phone: any(named: 'phone'),
                password: any(named: 'password'),
                name: any(named: 'name'),
                email: any(named: 'email'),
              )).thenAnswer((_) async => loginResult);
        },
        build: () => AuthBloc(authRepository: repository),
        act: (bloc) => bloc.add(const AuthRegisterRequested(
          phone: '+992900000000',
          password: 'StrongPass99',
          name: 'Test',
        )),
        expect: () => [AuthLoading(), AuthAuthenticated(testUser)],
      );
    });

    group('AuthLogoutRequested', () {
      blocTest<AuthBloc, AuthState>(
        'calls repository.logout and emits AuthUnauthenticated',
        setUp: () {
          when(() => repository.logout()).thenAnswer((_) async {});
        },
        build: () => AuthBloc(authRepository: repository),
        act: (bloc) => bloc.add(AuthLogoutRequested()),
        expect: () => [isA<AuthUnauthenticated>()],
        verify: (_) {
          verify(() => repository.logout()).called(1);
        },
      );
    });

    group('AuthVerifyRequested (lifecycle resume)', () {
      blocTest<AuthBloc, AuthState>(
        'is a no-op when not currently authenticated',
        build: () => AuthBloc(authRepository: repository),
        act: (bloc) => bloc.add(AuthVerifyRequested()),
        expect: () => const <AuthState>[],
        verify: (_) {
          verifyNever(() => repository.verifyToken());
        },
      );

      blocTest<AuthBloc, AuthState>(
        'keeps Authenticated state on 200 (no redundant emit for same user)',
        setUp: () {
          when(() => repository.verifyToken()).thenAnswer((_) async => testUser);
        },
        build: () => AuthBloc(authRepository: repository),
        seed: () => AuthAuthenticated(testUser),
        act: (bloc) => bloc.add(AuthVerifyRequested()),
        // Bloc dedupes consecutive equal states via Equatable — verifying
        // the same user produces no observable state change, which is
        // exactly the behaviour we want (no UI churn on every resume).
        expect: () => const <AuthState>[],
        verify: (_) {
          verify(() => repository.verifyToken()).called(1);
        },
      );

      blocTest<AuthBloc, AuthState>(
        'emits AuthAuthenticated with refreshed user when profile changed',
        setUp: () {
          final refreshedUser = User(
            id: testUser.id,
            phone: testUser.phone,
            name: 'Renamed',
            createdAt: testUser.createdAt,
          );
          when(() => repository.verifyToken())
              .thenAnswer((_) async => refreshedUser);
        },
        build: () => AuthBloc(authRepository: repository),
        seed: () => AuthAuthenticated(testUser),
        act: (bloc) => bloc.add(AuthVerifyRequested()),
        expect: () => [isA<AuthAuthenticated>()],
      );

      blocTest<AuthBloc, AuthState>(
        'logs out and emits AuthUnauthenticated on UnauthorizedException',
        setUp: () {
          when(() => repository.verifyToken())
              .thenThrow(const UnauthorizedException('token revoked'));
          when(() => repository.logout()).thenAnswer((_) async {});
        },
        build: () => AuthBloc(authRepository: repository),
        seed: () => AuthAuthenticated(testUser),
        act: (bloc) => bloc.add(AuthVerifyRequested()),
        expect: () => [isA<AuthUnauthenticated>()],
        verify: (_) {
          verify(() => repository.logout()).called(1);
        },
      );

      blocTest<AuthBloc, AuthState>(
        'keeps user authenticated on transient network/server errors',
        setUp: () {
          when(() => repository.verifyToken())
              .thenThrow(const NetworkException());
        },
        build: () => AuthBloc(authRepository: repository),
        seed: () => AuthAuthenticated(testUser),
        act: (bloc) => bloc.add(AuthVerifyRequested()),
        expect: () => const <AuthState>[],
        verify: (_) {
          verifyNever(() => repository.logout());
        },
      );
    });
  });
}
