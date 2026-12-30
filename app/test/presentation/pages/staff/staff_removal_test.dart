import 'package:bloc_test/bloc_test.dart';
import 'package:dukonpro/core/errors/exceptions.dart';
import 'package:dukonpro/domain/entities/staff_member.dart';
import 'package:dukonpro/domain/repositories/staff_repository.dart';
import 'package:dukonpro/l10n/app_localizations.dart';
import 'package:dukonpro/presentation/blocs/shift/shift_bloc.dart';
import 'package:dukonpro/presentation/blocs/shift/shift_event.dart';
import 'package:dukonpro/presentation/blocs/shift/shift_state.dart';
import 'package:dukonpro/presentation/blocs/staff/staff_bloc.dart';
import 'package:dukonpro/presentation/pages/staff/staff_detail_page.dart';
import 'package:dukonpro/presentation/pages/staff/staff_list_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

class _Shifts extends MockBloc<ShiftEvent, ShiftState> implements ShiftBloc {}

class _Staff extends Mock implements StaffRepository {}

StaffMember _member(String id, String name, String role) => StaffMember(
      id: id,
      storeId: 'store-1',
      name: name,
      role: role,
      createdAt: DateTime(2026),
    );

// The app stores require a way to delete the account, and an account whose
// store still has staff cannot be deleted. Nothing in the app removed them.
void main() {
  late _Staff repository;
  late List<StaffMember> staff;

  setUp(() {
    staff = [
      _member('owner', 'Хозяин', 'OWNER'),
      _member('cashier', 'Зарина', 'CASHIER'),
    ];
    repository = _Staff();
    when(() => repository.getStaff(any(),
            page: any(named: 'page'),
            search: any(named: 'search'),
            role: any(named: 'role')))
        .thenAnswer((_) async =>
            (data: [...staff], total: staff.length, totalPages: 1));
    when(() => repository.getStaffMember(any(), any())).thenAnswer((call) async =>
        staff.firstWhere((s) => s.id == call.positionalArguments[1]));
  });

  Future<void> open(WidgetTester tester, String name) async {
    final shifts = _Shifts();
    when(() => shifts.state).thenReturn(ShiftInitial());
    final bloc = StaffBloc(staffRepository: repository);
    addTearDown(bloc.close);
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MultiBlocProvider(
      providers: [
        BlocProvider<StaffBloc>.value(value: bloc),
        BlocProvider<ShiftBloc>.value(value: shifts),
      ],
      child: MaterialApp.router(
        locale: const Locale('ru'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => const StaffListPage(storeId: 'store-1'),
            ),
            GoRoute(
              path: '/staff/:id',
              builder: (_, state) => StaffDetailPage(
                storeId: 'store-1',
                staffId: state.pathParameters['id']!,
              ),
            ),
          ],
        ),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text(name));
    await tester.pumpAndSettle();
    expect(find.byType(StaffDetailPage), findsOneWidget);
  }

  testWidgets('should remove an employee after a yes and go back to the list',
      (tester) async {
    when(() => repository.deleteStaff(any(), any())).thenAnswer((_) async {
      staff.removeWhere((s) => s.id == 'cashier');
    });
    await open(tester, 'Зарина');

    await tester.tap(find.byTooltip('Удалить сотрудника'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Отмена'));
    await tester.pumpAndSettle();
    verifyNever(() => repository.deleteStaff(any(), any()));

    await tester.tap(find.byTooltip('Удалить сотрудника'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Удалить'));
    await tester.pumpAndSettle();

    verify(() => repository.deleteStaff('store-1', 'cashier')).called(1);
    expect(find.byType(StaffDetailPage), findsNothing);
    expect(find.text('Хозяин'), findsOneWidget);
    expect(find.text('Зарина'), findsNothing);
  });

  testWidgets('should say why and stay on the employee when it is refused',
      (tester) async {
    when(() => repository.deleteStaff(any(), any())).thenThrow(
        const ServerException('forbidden', statusCode: 403));
    await open(tester, 'Зарина');

    await tester.tap(find.byTooltip('Удалить сотрудника'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Удалить'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Недостаточно прав'), findsOneWidget);
    expect(find.byType(StaffDetailPage), findsOneWidget);
    expect(find.text('Зарина'), findsWidgets);
  });

  testWidgets('should not offer to remove the owner', (tester) async {
    await open(tester, 'Хозяин');

    expect(find.byIcon(Icons.edit), findsOneWidget);
    expect(find.byTooltip('Удалить сотрудника'), findsNothing);
  });
}
