import 'package:bloc_test/bloc_test.dart';
import 'package:dukonpro/domain/entities/user.dart';
import 'package:dukonpro/l10n/app_localizations.dart';
import 'package:dukonpro/presentation/blocs/auth/auth_bloc.dart';
import 'package:dukonpro/presentation/blocs/auth/auth_event.dart';
import 'package:dukonpro/presentation/blocs/auth/auth_state.dart';
import 'package:dukonpro/presentation/pages/onboarding/onboarding_page.dart';
import 'package:dukonpro/presentation/pages/onboarding/splash_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> start(WidgetTester tester, AuthState answer) async {
    final authBloc = _MockAuthBloc();
    addTearDown(authBloc.close);
    whenListen<AuthState>(authBloc, Stream.value(answer),
        initialState: AuthInitial());
    final router = GoRouter(routes: [
      GoRoute(path: '/', builder: (_, _) => const SplashPage()),
      GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingPage()),
      for (final path in ['/login', '/home'])
        GoRoute(path: path, builder: (_, _) => Scaffold(body: Text(path))),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(BlocProvider<AuthBloc>.value(
      value: authBloc,
      child: MaterialApp.router(
        key: UniqueKey(),
        routerConfig: router,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('ru'),
      ),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('should be shown on the first start and not again',
      (tester) async {
    await start(tester, AuthUnauthenticated());
    expect(find.byType(OnboardingPage), findsOneWidget);
    await tester.tap(find.text('Пропустить'));
    await tester.pumpAndSettle();
    expect(find.text('/login'), findsOneWidget);

    await start(tester, AuthUnauthenticated());
    expect(find.text('/login'), findsOneWidget);
  });

  testWidgets('should not be shown to a person who was signed in',
      (tester) async {
    final user = User(
      id: 'u',
      phone: '+992900000000',
      name: 'Али',
      createdAt: DateTime(2026),
    );
    await start(tester, AuthAuthenticated(user));
    expect(find.text('/home'), findsOneWidget);

    await start(tester, AuthUnauthenticated());
    expect(find.text('/login'), findsOneWidget);
  });
}
