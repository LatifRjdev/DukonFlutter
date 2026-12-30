// The shifts screen and the Z-report share one bloc, so what the report loads
// is also what the shifts screen has to show once the report is closed.
import 'package:dukonpro/domain/entities/shift.dart';
import 'package:dukonpro/domain/entities/z_report.dart';
import 'package:dukonpro/domain/repositories/shift_repository.dart';
import 'package:dukonpro/l10n/app_localizations.dart';
import 'package:dukonpro/presentation/blocs/shift/shift_bloc.dart';
import 'package:dukonpro/presentation/pages/shifts/shifts_page.dart';
import 'package:dukonpro/presentation/pages/shifts/z_report_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _Shifts extends Fake implements ShiftRepository {
  bool closed = false;
  Map<String, dynamic>? closedWith;

  ShiftModel get shift => ShiftModel(
        id: 'shift-1',
        storeId: 'store-1',
        staffId: 'staff-1',
        staffName: 'Зарина',
        openedAt: DateTime(2026, 12, 29, 9),
        closedAt: closed ? DateTime(2026, 12, 29, 18) : null,
        openingCash: 100,
        salesTotal: 74.5,
        salesCount: 3,
        status: closed ? 'CLOSED' : 'OPEN',
      );

  @override
  Future<ShiftModel?> getCurrentShift(String storeId) async =>
      closed ? null : shift;

  @override
  Future<({List<ShiftModel> data, int total, int totalPages})> getShifts(
    String storeId, {
    int page = 1,
    String? staffId,
    String? dateFrom,
    String? dateTo,
  }) async =>
      (data: closed ? [shift] : <ShiftModel>[], total: 1, totalPages: 1);

  @override
  Future<ShiftModel> closeShift(
      String storeId, String shiftId, Map<String, dynamic> data) async {
    closed = true;
    closedWith = data;
    return shift;
  }

  @override
  Future<ZReport> getZReport(String storeId, String shiftId) async => ZReport(
        staffName: 'Зарина',
        openedAt: DateTime(2026, 12, 29, 9),
        closedAt: DateTime(2026, 12, 29, 18),
        durationHours: 9,
        durationMinutes: 0,
        debtCollected: 7.5,
      );
}

void main() {
  late _Shifts shifts;

  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    shifts = _Shifts();
    final router = GoRouter(
      initialLocation: '/shifts',
      routes: [
        GoRoute(
          path: '/shifts',
          builder: (_, _) => const ShiftsPage(storeId: 'store-1'),
        ),
        GoRoute(
          path: '/shifts/:id/z-report',
          builder: (_, state) => ZReportPage(
            storeId: 'store-1',
            shiftId: state.pathParameters['id']!,
          ),
        ),
      ],
    );
    await tester.pumpWidget(
      BlocProvider(
        create: (_) => ShiftBloc(shiftRepository: shifts),
        child: MaterialApp.router(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('ru'),
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> close(WidgetTester tester, {String? withdrawn}) async {
    await tester.tap(find.text('Закрыть смену'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '125');
    if (withdrawn != null) {
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Изъято из кассы'),
        withdrawn,
      );
    }
    await tester.tap(find.text('Закрыть').last);
    await tester.pumpAndSettle();
  }

  testWidgets('should show the history when the Z-report is closed',
      (tester) async {
    await open(tester);
    await close(tester);
    expect(find.byType(ZReportPage), findsOneWidget);
    expect(find.text('Зарина'), findsOneWidget);

    await tester.tap(find.text('Готово'));
    await tester.pumpAndSettle();

    expect(find.byType(ZReportPage), findsNothing);
    expect(find.text('История смен'), findsOneWidget);
    expect(find.text('Зарина'), findsOneWidget);
    expect(find.text('Открыть смену'), findsOneWidget);
  });

  testWidgets('should show the history after an older report is closed',
      (tester) async {
    await open(tester);
    await close(tester);
    await tester.tap(find.text('Готово'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Зарина'));
    await tester.pumpAndSettle();
    expect(find.byType(ZReportPage), findsOneWidget);
    await tester.tap(find.text('Готово'));
    await tester.pumpAndSettle();

    expect(find.text('История смен'), findsOneWidget);
  });

  testWidgets('should send the cash taken out during the shift',
      (tester) async {
    await open(tester);
    await close(tester, withdrawn: '30,50');

    expect(shifts.closedWith, {'closingCash': 125.0, 'cashWithdrawals': 30.5});
  });

  testWidgets('should send no withdrawal when nothing was taken out',
      (tester) async {
    await open(tester);
    await close(tester);

    expect(shifts.closedWith, {'closingCash': 125.0});
  });

  testWidgets('should name the debts paid in cash in the report',
      (tester) async {
    await open(tester);
    await close(tester);

    expect(find.text('Погашение долгов (нал.)'), findsOneWidget);
    expect(find.text('+7.50 TJS'), findsOneWidget);
  });
}
