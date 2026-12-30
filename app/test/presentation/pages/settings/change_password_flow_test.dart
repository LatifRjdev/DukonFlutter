// What is left on the screen after changing the password. The page used to
// share SettingsBloc with the pages underneath, so they closed or went blank.
import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dio/dio.dart';
import 'package:dukonpro/core/errors/exceptions.dart';
import 'package:dukonpro/core/network/dio_client.dart';
import 'package:dukonpro/core/theme/app_theme.dart';
import 'package:dukonpro/domain/repositories/auth_repository.dart';
import 'package:dukonpro/l10n/app_localizations.dart';
import 'package:dukonpro/presentation/blocs/change_password/change_password_cubit.dart';
import 'package:dukonpro/presentation/blocs/settings/settings_bloc.dart';
import 'package:dukonpro/presentation/blocs/settings/settings_state.dart';
import 'package:dukonpro/presentation/blocs/store/store_bloc.dart';
import 'package:dukonpro/presentation/blocs/store/store_event.dart';
import 'package:dukonpro/presentation/blocs/store/store_state.dart';
import 'package:dukonpro/presentation/pages/settings/change_password_page.dart';
import 'package:dukonpro/presentation/pages/settings/edit_profile_page.dart';
import 'package:dukonpro/presentation/widgets/common/app_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeDioClient extends Fake implements DioClient {
  @override
  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async =>
      Response(
        requestOptions: RequestOptions(path: path),
        data: {
          'id': 'u',
          'phone': '+992901234567',
          'name': 'Али Рахимов',
          'createdAt': '2026-12-29T00:00:00Z',
        } as T,
      );
}

class _FakeAuthRepository extends Fake implements AuthRepository {
  Object? error;
  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    if (error case final error?) throw error;
  }
}

class _MockStoreBloc extends MockBloc<StoreEvent, StoreState>
    implements StoreBloc {
  @override
  StoreState get state => StoreInitial();
}

void main() {
  late _FakeAuthRepository auth;
  late SettingsBloc settings;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    auth = _FakeAuthRepository();
  });

  Future<void> changePassword(WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: '/settings',
      routes: [
        GoRoute(
            path: '/settings',
            builder: (_, _) => const Scaffold(body: Text('settings'))),
        GoRoute(path: '/profile', builder: (_, _) => const EditProfilePage()),
        GoRoute(
          path: '/password',
          builder: (_, _) => BlocProvider(
            create: (_) => ChangePasswordCubit(authRepository: auth),
            child: const ChangePasswordPage(),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MultiBlocProvider(
      providers: [
        BlocProvider(
          lazy: false,
          create: (_) => settings = SettingsBloc(dioClient: _FakeDioClient()),
        ),
        BlocProvider<StoreBloc>(create: (_) => _MockStoreBloc()),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        theme: AppTheme.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('ru'),
      ),
    ));
    unawaited(router.push('/profile'));
    await tester.pumpAndSettle();
    unawaited(router.push('/password'));
    await tester.pumpAndSettle();
    for (final (label, text) in [
      ('Текущий пароль', 'old-password'),
      ('Новый пароль', 'moy-magazin'),
      ('Подтвердите пароль', 'moy-magazin'),
    ]) {
      await tester.enterText(find.widgetWithText(TextFormField, label), text);
    }
    await tester.tap(find.byType(AppButton));
    await tester.pumpAndSettle();
  }

  testWidgets('should return to the profile when the password was changed',
      (tester) async {
    await changePassword(tester);

    expect(find.text('Пароль успешно изменён'), findsOneWidget);
    expect(find.byType(EditProfilePage), findsOneWidget);
    expect(find.text('Рахимов'), findsOneWidget);
    expect(settings.state, isA<SettingsLoaded>());
  });

  testWidgets('should keep the form and the settings when it was refused',
      (tester) async {
    auth.error = const ServerException('wrong', statusCode: 400);
    await changePassword(tester);

    expect(find.text('Неверный пароль'), findsOneWidget);
    expect(find.byType(ChangePasswordPage), findsOneWidget);
    expect(settings.state, isA<SettingsLoaded>());
  });
}
