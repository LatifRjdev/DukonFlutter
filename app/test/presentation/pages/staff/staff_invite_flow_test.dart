// How a new staff member gets in: the owner adds them and passes on a code, the
// person signs in with it. Real blocs; only the server is replaced.
import 'dart:async';

import 'package:dukonpro/core/errors/exceptions.dart';
import 'package:dukonpro/core/router/route_names.dart';
import 'package:dukonpro/core/theme/app_theme.dart';
import 'package:dukonpro/domain/entities/shift.dart';
import 'package:dukonpro/domain/entities/staff_invite.dart';
import 'package:dukonpro/domain/entities/staff_member.dart';
import 'package:dukonpro/domain/entities/user.dart';
import 'package:dukonpro/domain/repositories/auth_repository.dart';
import 'package:dukonpro/domain/repositories/shift_repository.dart';
import 'package:dukonpro/domain/repositories/staff_repository.dart';
import 'package:dukonpro/l10n/app_localizations.dart';
import 'package:dukonpro/presentation/blocs/auth/auth_bloc.dart';
import 'package:dukonpro/presentation/blocs/shift/shift_bloc.dart';
import 'package:dukonpro/presentation/blocs/staff/staff_bloc.dart';
import 'package:dukonpro/presentation/blocs/staff_form/staff_form_bloc.dart';
import 'package:dukonpro/presentation/blocs/staff_invite/staff_invite_cubit.dart';
import 'package:dukonpro/presentation/pages/auth/accept_invite_page.dart';
import 'package:dukonpro/presentation/pages/auth/login_page.dart';
import 'package:dukonpro/presentation/pages/auth/register_page.dart';
import 'package:dukonpro/presentation/pages/staff/add_staff_page.dart';
import 'package:dukonpro/presentation/pages/staff/staff_detail_page.dart';
import 'package:dukonpro/presentation/widgets/common/app_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

final _invite = StaffInvite(code: '483920', expiresAt: DateTime(2027, 1, 5));

StaffMember _member({bool invitePending = true, StaffInvite? invite}) =>
    StaffMember(
      id: 'staff-1',
      storeId: 'store-1',
      name: 'Али',
      phone: '+992901234567',
      role: 'CASHIER',
      createdAt: DateTime(2026, 12, 29),
      invitePending: invitePending,
      invite: invite,
    );

class _FakeStaffRepository implements StaffRepository {
  StaffMember added = _member(invite: _invite);
  StaffMember stored = _member();
  Object? inviteError;
  final sent = <Map<String, dynamic>>[];

  @override
  Future<StaffMember> createStaff(String storeId, Map<String, dynamic> data) async {
    sent.add(data);
    return added;
  }

  @override
  Future<StaffMember> updateStaff(
      String storeId, String id, Map<String, dynamic> data) async {
    sent.add(data);
    return stored;
  }

  @override
  Future<StaffMember> getStaffMember(String storeId, String id) async => stored;

  @override
  Future<StaffInvite> createInvite(String storeId, String id) async {
    if (inviteError case final error?) throw error;
    return _invite;
  }

  @override
  Future<({List<StaffMember> data, int total, int totalPages})> getStaff(
    String storeId, {
    int page = 1,
    String? search,
    String? role,
  }) async =>
      (data: [stored], total: 1, totalPages: 1);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAuthRepository implements AuthRepository {
  Object? error;
  final calls = <String>[];

  Future<({User user, String accessToken, String refreshToken})> _signIn(
    String call,
    String phone,
  ) async {
    calls.add(call);
    if (error case final error?) throw error;
    return (
      user: User(id: 'u', phone: phone, name: 'Али', createdAt: DateTime(2026)),
      accessToken: 'a',
      refreshToken: 'r',
    );
  }

  @override
  Future<({User user, String accessToken, String refreshToken})> acceptInvite({
    required String phone,
    required String code,
    required String password,
  }) =>
      _signIn('accept $phone $code $password', phone);

  @override
  Future<({User user, String accessToken, String refreshToken})> register({
    required String phone,
    required String password,
    required String name,
    String? email,
  }) =>
      _signIn('register $phone', phone);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeShiftRepository implements ShiftRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      Future<({List<ShiftModel> data, int total, int totalPages})>.value(
          (data: <ShiftModel>[], total: 0, totalPages: 1));
}

void main() {
  late _FakeStaffRepository staff;
  late _FakeAuthRepository auth;
  late List<String> shared;

  setUp(() {
    staff = _FakeStaffRepository();
    auth = _FakeAuthRepository();
    shared = [];
  });

  Future<GoRouter> pump(WidgetTester tester, String location) async {
    tester.view.physicalSize = const Size(412, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/share'),
      (call) async {
        shared.add((call.arguments as Map)['text'] as String);
        return 'ok';
      },
    );
    final router = GoRouter(
      initialLocation: location,
      routes: [
        GoRoute(path: RouteNames.login, builder: (_, _) => const LoginPage()),
        GoRoute(
            path: RouteNames.register, builder: (_, _) => const RegisterPage()),
        GoRoute(
            path: RouteNames.acceptInvite,
            builder: (_, _) => const AcceptInvitePage()),
        GoRoute(
          path: RouteNames.addStaff,
          builder: (_, state) => AddStaffPage(
            storeId: 'store-1',
            staffMember: state.extra as StaffMember?,
          ),
        ),
        GoRoute(
          path: '/staff/:id',
          builder: (_, state) => BlocProvider(
            create: (_) => StaffInviteCubit(staffRepository: staff),
            child: StaffDetailPage(
              storeId: 'store-1',
              staffId: state.pathParameters['id']!,
            ),
          ),
        ),
        for (final path in [RouteNames.home, RouteNames.staffList])
          GoRoute(path: path, builder: (_, _) => Scaffold(body: Text(path))),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => AuthBloc(authRepository: auth)),
        BlocProvider(create: (_) => StaffBloc(staffRepository: staff)),
        BlocProvider(create: (_) => StaffFormBloc(staffRepository: staff)),
        BlocProvider(
            create: (_) => ShiftBloc(shiftRepository: _FakeShiftRepository())),
      ],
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

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  group('adding staff', () {
    Future<void> add(WidgetTester tester) async {
      final router = await pump(tester, RouteNames.staffList);
      unawaited(router.push(RouteNames.addStaff));
      await tester.pumpAndSettle();
      await tester.enterText(field('Имя сотрудника'), 'Али');
      await tester.enterText(field('Номер телефона'), '901234567');
      await tapText(tester, 'Сохранить');
    }

    testWidgets('should show the code until the owner is done with it',
        (tester) async {
      await add(tester);

      // The very number the person will sign in with.
      expect(staff.sent.single['phone'], '+992901234567');
      expect(find.text('483920'), findsOneWidget);
      expect(find.text('Действует до 05.01.2027'), findsOneWidget);

      await tester.tapAt(const Offset(200, 20));
      await tester.pumpAndSettle();
      expect(find.text('483920'), findsOneWidget);

      await tapText(tester, 'Готово');
      expect(find.text(RouteNames.staffList), findsOneWidget);
      expect(find.text('Сотрудник добавлен'), findsOneWidget);
    });

    testWidgets('should send everything the person has to type', (tester) async {
      await add(tester);
      await tapText(tester, 'Поделиться');
      expect(shared.single, contains('+992901234567'));
      expect(shared.single, contains('483920'));
      expect(shared.single, contains('«Войти по коду приглашения»'));
      expect(shared.single, contains('05.01.2027'));
    });

    testWidgets('should say so when another shop has the code', (tester) async {
      staff.added = _member();
      await add(tester);
      expect(find.text(RouteNames.staffList), findsOneWidget);
      expect(find.textContaining('код ему дал другой магазин'), findsOneWidget);
    });

    testWidgets('should only add someone who has an account', (tester) async {
      staff.added = _member(invitePending: false);
      await add(tester);
      expect(find.text(RouteNames.staffList), findsOneWidget);
      expect(find.text('Сотрудник добавлен'), findsOneWidget);
    });
  });

  group('the profile', () {
    testWidgets('should give a new code to someone who never signed in',
        (tester) async {
      await pump(tester, '/staff/staff-1');
      expect(find.text('Сотрудник ещё не вошёл в приложение'), findsOneWidget);
      await tapText(tester, 'Новый код приглашения');
      expect(find.text('483920'), findsOneWidget);
      await tapText(tester, 'Готово');
      expect(find.text('Али'), findsOneWidget);
    });

    testWidgets('should explain when there is no code to give', (tester) async {
      staff.inviteError = const ServerException('no', statusCode: 409);
      await pump(tester, '/staff/staff-1');
      await tapText(tester, 'Новый код приглашения');
      expect(find.textContaining('Код не выдан'), findsOneWidget);
      expect(find.text('Али'), findsOneWidget);
    });

    testWidgets('should not offer a code once the person signed in',
        (tester) async {
      staff.stored = _member(invitePending: false);
      await pump(tester, '/staff/staff-1');
      expect(find.text('Али'), findsOneWidget);
      expect(find.text('Новый код приглашения'), findsNothing);
    });

    testWidgets('should not send the phone when editing', (tester) async {
      final router = await pump(tester, '/staff/staff-1');
      unawaited(router.push(RouteNames.addStaff, extra: _member()));
      await tester.pumpAndSettle();
      expect(find.text('+992901234567'), findsWidgets);
      await tapText(tester, 'Сохранить');
      expect(staff.sent.single, isNot(contains('phone')));
      expect(find.text('Сотрудник обновлён'), findsOneWidget);
    });
  });

  group('signing in with the code', () {
    Future<void> open(WidgetTester tester) async {
      await pump(tester, RouteNames.login);
      await tapText(tester, 'Войти по коду приглашения');
    }

    Future<void> submit(
      WidgetTester tester, {
      String code = '483920',
      String confirm = 'password-1',
    }) async {
      await tester.enterText(field('Номер телефона').last, '901234567');
      await tester.enterText(field('Код приглашения'), code);
      await tester.enterText(field('Новый пароль'), 'password-1');
      await tester.enterText(field('Подтвердите пароль'), confirm);
      await tester.tap(find.byType(AppButton));
      await tester.pumpAndSettle();
    }

    testWidgets('should open the shop with a password of their own',
        (tester) async {
      await open(tester);
      await submit(tester);
      expect(auth.calls, ['accept +992901234567 483920 password-1']);
      expect(find.text(RouteNames.home), findsOneWidget);
    });

    testWidgets('should send the person to the shop when the code is wrong',
        (tester) async {
      auth.error = const ServerException('bad', statusCode: 400);
      await open(tester);
      await submit(tester);
      expect(find.textContaining('Попросите в магазине новый'), findsOneWidget);
      expect(find.byType(AcceptInvitePage), findsOneWidget);
    });

    testWidgets('should not spend an attempt on an unfinished form',
        (tester) async {
      await open(tester);
      await submit(tester, code: '4839');
      await submit(tester, confirm: 'password-2');
      expect(auth.calls, isEmpty);
    });

    testWidgets('should point to the code when they try to register instead',
        (tester) async {
      auth.error = const ServerException('taken', statusCode: 409);
      await pump(tester, RouteNames.register);
      await tester.enterText(field('Имя'), 'Али');
      await tester.enterText(field('Номер телефона'), '901234567');
      await tester.enterText(field('Пароль'), 'password-1');
      await tester.enterText(field('Подтвердите пароль'), 'password-1');
      await tester.tap(find.byType(AppButton));
      await tester.pumpAndSettle();
      expect(find.textContaining('войдите по коду приглашения'), findsOneWidget);
    });
  });
}
