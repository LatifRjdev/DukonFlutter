import 'package:dukonpro/domain/repositories/auth_repository.dart';
import 'package:dukonpro/presentation/blocs/change_password/change_password_cubit.dart';
import 'package:dukonpro/presentation/pages/settings/change_password_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_toolkit/golden_toolkit.dart';

import '../../../helpers/golden_pump_helper.dart';

class _FakeAuthRepository extends Fake implements AuthRepository {}

void main() {
  Widget page() => const ChangePasswordPage();

  Widget wrapWithBloc(Widget child) => BlocProvider(
        create: (_) =>
            ChangePasswordCubit(authRepository: _FakeAuthRepository()),
        child: child,
      );

  group('ChangePasswordPage goldens', () {
    testGoldens('light theme', (tester) async {
      await pumpPageWithTheme(
        tester,
        page(),
        brightness: Brightness.light,
        wrap: wrapWithBloc,
      );
      tester.takeException();
      await screenMatchesGolden(tester, 'change_password_light');
    });

    testGoldens('dark theme', (tester) async {
      await pumpPageWithTheme(
        tester,
        page(),
        brightness: Brightness.dark,
        wrap: wrapWithBloc,
      );
      tester.takeException();
      await screenMatchesGolden(tester, 'change_password_dark');
    });
  });
}
