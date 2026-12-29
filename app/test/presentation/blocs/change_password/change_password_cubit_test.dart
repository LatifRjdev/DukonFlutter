import 'package:bloc_test/bloc_test.dart';
import 'package:dukonpro/core/errors/app_message.dart';
import 'package:dukonpro/core/errors/exceptions.dart';
import 'package:dukonpro/domain/repositories/auth_repository.dart';
import 'package:dukonpro/presentation/blocs/change_password/change_password_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAuthRepository extends Fake implements AuthRepository {
  _FakeAuthRepository(this.error);
  final Object? error;
  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    if (error case final error?) throw error;
  }
}

void main() {
  for (final (what, error, result) in [
    ('succeed', null, const ChangePasswordState(changed: true)),
    (
      'blame the current password',
      const ServerException('no', statusCode: 400),
      const ChangePasswordState(error: AppMessage.wrongPassword),
    ),
    (
      'ask to wait',
      const ServerException('no', statusCode: 429),
      const ChangePasswordState(error: AppMessage.tooManyRequests),
    ),
    (
      'say there is no connection',
      const NetworkException(),
      const ChangePasswordState(error: AppMessage.offline),
    ),
  ]) {
    blocTest<ChangePasswordCubit, ChangePasswordState>(
      'should $what when the answer is ${error?.runtimeType ?? 'yes'} (${error is ServerException ? error.statusCode : '-'})',
      build: () =>
          ChangePasswordCubit(authRepository: _FakeAuthRepository(error)),
      act: (cubit) =>
          cubit.change(currentPassword: 'old', newPassword: 'moy-magazin'),
      expect: () => [const ChangePasswordState(loading: true), result],
    );
  }
}
