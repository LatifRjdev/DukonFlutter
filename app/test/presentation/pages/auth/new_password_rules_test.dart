// The two screens where the server holds a new password to its strict rules:
// each refusal has to be explained before the request is sent.
import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dukonpro/core/theme/app_theme.dart';
import 'package:dukonpro/domain/repositories/auth_repository.dart';
import 'package:dukonpro/l10n/app_localizations.dart';
import 'package:dukonpro/presentation/blocs/auth/auth_bloc.dart';
import 'package:dukonpro/presentation/blocs/auth/auth_event.dart';
import 'package:dukonpro/presentation/blocs/auth/auth_state.dart';
import 'package:dukonpro/presentation/blocs/change_password/change_password_cubit.dart';
import 'package:dukonpro/presentation/pages/auth/register_page.dart';
import 'package:dukonpro/presentation/pages/settings/change_password_page.dart';
import 'package:dukonpro/presentation/widgets/common/app_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

/// Keeps what the page sent; answers nothing.
class _RecordingAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {
  final sent = <AuthEvent>[];
  @override
  AuthState get state => AuthInitial();
  @override
  void add(AuthEvent event) => sent.add(event);
}

class _RecordingAuthRepository extends Fake implements AuthRepository {
  final sent = <String>[];
  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) {
    sent.add(newPassword);
    return Completer<void>().future;
  }
}

void main() {
  Future<void> pump(WidgetTester tester, Widget page) async {
    tester.view.physicalSize = const Size(412, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('ru'),
      home: page,
    ));
    await tester.pumpAndSettle();
  }

  Future<void> submit(WidgetTester tester, Map<String, String> fields) async {
    for (final MapEntry(key: label, value: text) in fields.entries) {
      await tester.enterText(find.widgetWithText(TextFormField, label), text);
    }
    await tester.tap(find.byType(AppButton));
    await tester.pump();
  }

  const sameAsContact = 'Пароль не должен совпадать с телефоном или почтой';
  const tooCommon = 'Этот пароль слишком известный. Придумайте другой';

  group('registration', () {
    late _RecordingAuthBloc bloc;
    setUp(() => bloc = _RecordingAuthBloc());

    Future<void> register(WidgetTester tester, String password) async {
      await pump(
        tester,
        BlocProvider<AuthBloc>.value(value: bloc, child: const RegisterPage()),
      );
      await submit(tester, {
        'Имя': 'Али',
        'Номер телефона': '901234567',
        'Электронная почта (необязательно)': 'Ali@Example.com',
        'Пароль': password,
        'Подтвердите пароль': password,
      });
    }

    for (final (password, error) in [
      ('seven77', 'Минимум 8 символов'),
      ('Qwerty123', tooCommon),
      ('+992901234567', sameAsContact),
      ('ali@example.com', sameAsContact),
    ]) {
      testWidgets('should say "$error" when the password is $password',
          (tester) async {
        await register(tester, password);
        expect(find.text(error), findsOneWidget);
        expect(bloc.sent, isEmpty);
      });
    }

    testWidgets('should send a password the server takes', (tester) async {
      await register(tester, 'moy-magazin');
      expect(bloc.sent.whereType<AuthRegisterRequested>(), hasLength(1));
    });
  });

  group('password change', () {
    late _RecordingAuthRepository repository;
    setUp(() => repository = _RecordingAuthRepository());

    Future<void> change(WidgetTester tester, String password) async {
      await pump(
        tester,
        BlocProvider(
          create: (_) => ChangePasswordCubit(authRepository: repository),
          child: const ChangePasswordPage(),
        ),
      );
      await submit(tester, {
        // Six characters were enough once, so the old password may be short.
        'Текущий пароль': password == 'old-password' ? password : 'old123',
        'Новый пароль': password,
        'Подтвердите пароль': password,
      });
    }

    for (final (password, error) in [
      ('seven77', 'Минимум 8 символов'),
      ('12345678', tooCommon),
      ('old-password', 'Новый пароль совпадает с текущим'),
    ]) {
      testWidgets('should say "$error" when the new password is $password',
          (tester) async {
        await change(tester, password);
        expect(find.text(error), findsOneWidget);
        expect(repository.sent, isEmpty);
      });
    }

    testWidgets('should send a password the server takes', (tester) async {
      await change(tester, 'moy-magazin');
      expect(repository.sent, ['moy-magazin']);
    });
  });
}
