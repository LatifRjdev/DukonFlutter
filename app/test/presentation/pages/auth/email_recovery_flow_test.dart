// The screens around password recovery by email, wired to the real blocs and
// routes shaped like the ones in app_router.dart. Only the server is replaced.
import 'dart:async';

import 'package:dukonpro/core/errors/exceptions.dart';
import 'package:dukonpro/core/theme/app_theme.dart';
import 'package:dukonpro/domain/entities/user.dart';
import 'package:dukonpro/domain/repositories/auth_repository.dart';
import 'package:dukonpro/l10n/app_localizations.dart';
import 'package:dukonpro/presentation/blocs/auth/auth_bloc.dart';
import 'package:dukonpro/presentation/blocs/recovery_email/recovery_email_bloc.dart';
import 'package:dukonpro/presentation/pages/auth/create_password_page.dart';
import 'package:dukonpro/presentation/pages/auth/forgot_password_page.dart';
import 'package:dukonpro/presentation/pages/auth/otp_page.dart';
import 'package:dukonpro/presentation/pages/auth/register_page.dart';
import 'package:dukonpro/presentation/pages/settings/recovery_email_page.dart';
import 'package:dukonpro/presentation/widgets/common/app_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _FakeAuthRepository implements AuthRepository {
  final calls = <String>[];
  String? emailedTo = 'a***@example.com';
  Object? error;

  Future<T> _answer<T>(String call, T value) async {
    calls.add(call);
    if (error case final error?) throw error;
    return value;
  }

  @override
  Future<String?> forgotPassword(String phone) =>
      _answer('forgot $phone', emailedTo);
  @override
  Future<void> sendOtp(String phone) => _answer('sendOtp $phone', null);
  @override
  Future<void> verifyResetCode(String phone, String code) =>
      _answer('check $phone $code', null);
  @override
  Future<void> resetPassword(String phone, String code, String newPassword) =>
      _answer('reset $phone $code $newPassword', null);
  @override
  Future<void> requestRecoveryEmail(String email, String password) =>
      _answer('request $email $password', null);
  @override
  Future<void> confirmRecoveryEmail(String code) =>
      _answer('confirm $code', null);
  @override
  Future<({User user, String accessToken, String refreshToken})> register({
    required String phone,
    required String password,
    required String name,
    String? email,
  }) =>
      _answer('register $phone $email', (
        user: User(id: 'u', phone: phone, name: name, createdAt: DateTime(2026)),
        accessToken: 'a',
        refreshToken: 'r',
      ));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _FakeAuthRepository repository;

  setUp(() => repository = _FakeAuthRepository());

  Future<GoRouter> pump(WidgetTester tester, String location) async {
    tester.view.physicalSize = const Size(412, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: location,
      routes: [
        GoRoute(path: '/forgot', builder: (_, _) => const ForgotPasswordPage()),
        GoRoute(path: '/register', builder: (_, _) => const RegisterPage()),
        GoRoute(
          path: '/otp',
          builder: (_, state) {
            final extra = state.extra! as Map<String, String>;
            return OtpPage(
              phone: extra['phone']!,
              purpose: extra['purpose']!,
              emailedTo: extra['emailedTo'],
            );
          },
        ),
        GoRoute(
          path: '/create-password',
          builder: (_, state) {
            final extra = state.extra! as Map<String, String>;
            return CreatePasswordPage(
              phone: extra['phone']!,
              otp: extra['otp']!,
            );
          },
        ),
        GoRoute(
          path: '/settings/recovery-email',
          builder: (_, state) {
            final extra = state.extra as Map<String, String>?;
            return BlocProvider(
              create: (_) => RecoveryEmailBloc(authRepository: repository),
              child: RecoveryEmailPage(
                registeredEmail: extra?['email'],
                registeredPassword: extra?['password'],
              ),
            );
          },
        ),
        for (final path in ['/login', '/create-store', '/profile'])
          GoRoute(path: path, builder: (_, _) => Scaffold(body: Text(path))),
      ],
    );
    addTearDown(router.dispose);
    final authBloc = AuthBloc(authRepository: repository);
    addTearDown(authBloc.close);
    await tester.pumpWidget(BlocProvider.value(
      value: authBloc,
      child: MaterialApp.router(
        routerConfig: router,
        theme: AppTheme.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('ru'),
      ),
    ));
    await tester.pumpAndSettle();
    return router;
  }

  Finder field(int index) => find.byType(TextFormField).at(index);

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  Future<void> askForCode(WidgetTester tester) async {
    await pump(tester, '/forgot');
    await tester.enterText(find.byType(EditableText), '901234567');
    await tapText(tester, 'Отправить код');
  }

  Future<void> enterOtp(WidgetTester tester, String code) async {
    await tester.enterText(field(0), code);
    await tester.pumpAndSettle();
  }

  group('forgotten password', () {
    testWidgets('should name the mailbox and reset with the code', (tester) async {
      await askForCode(tester);
      expect(find.textContaining('a***@example.com'), findsOneWidget);

      // Pasted from the letter, with a stray space and line break.
      await enterOtp(tester, ' 123456\n');
      await tester.enterText(field(0), 'new-password-1');
      await tester.enterText(field(1), 'new-password-1');
      await tapText(tester, 'Сохранить пароль');

      expect(repository.calls.last, 'reset +992901234567 123456 new-password-1');
      expect(find.text('/login'), findsOneWidget);
    });

    testWidgets('should name the phone when the code went by SMS', (tester) async {
      repository.emailedTo = null;
      await askForCode(tester);
      expect(find.textContaining('+992901234567'), findsOneWidget);
    });

    testWidgets('should resend a reset code and stay on the same screen',
        (tester) async {
      await askForCode(tester);
      for (var i = 0; i < 62; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      await tapText(tester, 'Отправить код повторно');

      expect(repository.calls,
          ['forgot +992901234567', 'forgot +992901234567']);
      expect(find.byType(OtpPage, skipOffstage: false), findsOneWidget);
    });

    testWidgets('should say so when no address is attached', (tester) async {
      repository.error = const ServerException('no sms', statusCode: 422);
      await askForCode(tester);
      expect(find.textContaining('не привязана почта'), findsOneWidget);
      expect(find.byType(OtpPage), findsNothing);
    });

    testWidgets('should not ask for a password when the code is wrong',
        (tester) async {
      await askForCode(tester);
      repository.error = const ServerException('bad', statusCode: 400);
      await enterOtp(tester, '000000');

      expect(repository.calls.last, 'check +992901234567 000000');
      expect(find.textContaining('Неверный код'), findsOneWidget);
      expect(find.byType(CreatePasswordPage), findsNothing);
      expect(find.byType(OtpPage), findsOneWidget);
    });

    testWidgets('should say that the code is no longer valid', (tester) async {
      await askForCode(tester);
      await enterOtp(tester, '123456');
      repository.error = const ServerException('bad', statusCode: 400);
      await tester.enterText(field(0), 'new-password-1');
      await tester.enterText(field(1), 'new-password-1');
      await tapText(tester, 'Сохранить пароль');
      expect(find.textContaining('Неверный код'), findsOneWidget);
    });
  });

  group('registration', () {
    Future<void> register(WidgetTester tester, String email) async {
      await pump(tester, '/register');
      final values = ['Али', '901234567', email, 'password-1', 'password-1'];
      for (final (i, value) in values.indexed) {
        await tester.enterText(field(i), value);
      }
      await tester.tap(find.byType(AppButton));
      await tester.pumpAndSettle();
    }

    testWidgets('should go straight to the store without an email', (tester) async {
      await register(tester, '');
      expect(repository.calls, ['register +992901234567 null']);
      expect(find.text('/create-store'), findsOneWidget);
    });

    testWidgets('should confirm the email, then go to the store', (tester) async {
      await register(tester, ' ali@example.com ');
      expect(repository.calls, [
        'register +992901234567 ali@example.com',
        'request ali@example.com password-1',
      ]);
      await tester.enterText(field(0), '123456');
      await tester.pump();
      await tapText(tester, 'Подтвердить');
      expect(repository.calls.last, 'confirm 123456');
      expect(find.text('/create-store'), findsOneWidget);
    });

    testWidgets('should let the person skip the code', (tester) async {
      await register(tester, 'ali@example.com');
      await tapText(tester, 'Пропустить');
      expect(find.text('/create-store'), findsOneWidget);
    });

    testWidgets('should not register with a malformed email', (tester) async {
      await register(tester, 'ali@example');
      expect(repository.calls, isEmpty);
      expect(find.text('Проверьте адрес почты'), findsOneWidget);
    });
  });

  group('from the profile', () {
    Future<void> open(WidgetTester tester) async {
      final router = await pump(tester, '/profile');
      unawaited(router.push<bool>('/settings/recovery-email'));
      await tester.pumpAndSettle();
    }

    Future<void> submit(WidgetTester tester) async {
      await tester.enterText(field(0), 'ali@example.com');
      await tester.enterText(field(1), 'password-1');
      await tapText(tester, 'Отправить код');
    }

    testWidgets('should attach the address and report it back', (tester) async {
      final router = await pump(tester, '/profile');
      final result = router.push<bool>('/settings/recovery-email');
      await tester.pumpAndSettle();
      expect(find.text('Пропустить'), findsNothing);
      await submit(tester);
      await tester.enterText(field(0), '123456');
      await tester.pump();
      await tapText(tester, 'Подтвердить');

      expect(repository.calls,
          ['request ali@example.com password-1', 'confirm 123456']);
      expect(await result, isTrue);
      expect(find.text('/profile'), findsOneWidget);
    });

    testWidgets('should stay on the address when the password is wrong',
        (tester) async {
      repository.error = const ServerException('no', statusCode: 403);
      await open(tester);
      await submit(tester);
      expect(find.text('Неверный пароль'), findsOneWidget);
      expect(find.text('ali@example.com'), findsOneWidget);
      expect(find.text('Введите код подтверждения'), findsNothing);
    });

    testWidgets('should keep asking for the code when it is wrong',
        (tester) async {
      await open(tester);
      await submit(tester);
      repository.error = const ServerException('bad', statusCode: 400);
      await tester.enterText(field(0), '000000');
      await tester.pump();
      await tapText(tester, 'Подтвердить');
      expect(find.textContaining('Неверный код'), findsOneWidget);
      expect(find.text('Введите код подтверждения'), findsOneWidget);
    });

    testWidgets('should allow correcting the address', (tester) async {
      await open(tester);
      await submit(tester);
      await tapText(tester, 'Указать другой адрес');
      expect(find.text('ali@example.com'), findsOneWidget);
    });
  });
}
