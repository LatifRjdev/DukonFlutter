// The clock was white on a light page: app bars are transparent, which Flutter
// reads as black, and pages without an app bar kept the last page's choice.
import 'package:bloc_test/bloc_test.dart';
import 'package:dukonpro/core/theme/app_theme.dart';
import 'package:dukonpro/l10n/app_localizations.dart';
import 'package:dukonpro/presentation/blocs/auth/auth_bloc.dart';
import 'package:dukonpro/presentation/blocs/auth/auth_event.dart';
import 'package:dukonpro/presentation/blocs/auth/auth_state.dart';
import 'package:dukonpro/presentation/pages/auth/login_page.dart';
import 'package:dukonpro/presentation/pages/onboarding/splash_page.dart';
import 'package:dukonpro/presentation/widgets/common/gradient_header.dart';
import 'package:dukonpro/presentation/widgets/common/status_bar_style.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

void main() {
  Future<SystemUiOverlayStyle> styleOf(
    WidgetTester tester,
    Widget page, {
    ThemeData? theme,
  }) async {
    await tester.pumpWidget(MaterialApp(
      key: UniqueKey(),
      theme: theme ?? AppTheme.light,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('ru'),
      builder: (context, child) => StatusBarStyle(child: child!),
      home: page,
    ));
    // Not pumpAndSettle: the splash spinner never settles.
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    return SystemChrome.latestStyle!;
  }

  void expectIcons(SystemUiOverlayStyle style, Brightness icons) {
    // Android names the icons, iOS names what is behind them.
    expect(style.statusBarIconBrightness, icons);
    expect(style.statusBarBrightness,
        icons == Brightness.dark ? Brightness.light : Brightness.dark);
  }

  final withBar = Scaffold(appBar: AppBar(title: const Text('t')));
  const withoutBar = Scaffold();
  const purple = Scaffold(
    body: Column(children: [GradientHeader(greeting: 'g', userName: 'u')]),
  );

  // Each page follows one that wants the opposite.
  testWidgets('should be readable on every kind of page', (tester) async {
    expectIcons(await styleOf(tester, purple), Brightness.light);
    expectIcons(await styleOf(tester, withBar), Brightness.dark);
    expectIcons(await styleOf(tester, purple), Brightness.light);
    expectIcons(await styleOf(tester, withoutBar), Brightness.dark);
    expectIcons(await styleOf(tester, withBar, theme: AppTheme.dark),
        Brightness.light);
    expectIcons(await styleOf(tester, withoutBar), Brightness.dark);
    expectIcons(await styleOf(tester, withoutBar, theme: AppTheme.dark),
        Brightness.light);
  });

  testWidgets('should be white on the purple login and splash pages',
      (tester) async {
    final auth = MockAuthBloc();
    when(() => auth.state).thenReturn(AuthInitial());
    Widget signedOut(Widget page) =>
        BlocProvider<AuthBloc>.value(value: auth, child: page);

    for (final page in const [LoginPage(), SplashPage()]) {
      expectIcons(await styleOf(tester, withoutBar), Brightness.dark);
      expectIcons(await styleOf(tester, signedOut(page)), Brightness.light);
    }
  });
}
