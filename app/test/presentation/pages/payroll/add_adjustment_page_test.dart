import 'package:dukonpro/domain/entities/payroll_entry.dart';
import 'package:dukonpro/domain/entities/payroll_period.dart';
import 'package:dukonpro/domain/repositories/payroll_repository.dart';
import 'package:dukonpro/l10n/app_localizations.dart';
import 'package:dukonpro/presentation/blocs/payroll/payroll_bloc.dart';
import 'package:dukonpro/presentation/blocs/payroll/payroll_event.dart';
import 'package:dukonpro/presentation/pages/payroll/add_adjustment_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

class _Payroll extends Mock implements PayrollRepository {}

// It asked for the employee's internal code, and leaving that empty quietly
// gave the bonus to everyone.
void main() {
  late _Payroll payroll;

  setUp(() {
    payroll = _Payroll();
    when(() => payroll.getPayrollPeriod(any(), any()))
        .thenAnswer((_) async => const PayrollPeriod(
              id: 'p1',
              month: 12,
              year: 2026,
              status: 'CALCULATED',
              payrolls: [
                PayrollEntry(id: 'e1', staffId: 's1', staffName: 'Зарина'),
                PayrollEntry(
                    id: 'e2', staffId: 's2', staffName: 'Фаррух', isPaid: true),
              ],
            ));
    when(() => payroll.addAdjustment(any(), any(), any()))
        .thenAnswer((_) async {});
  });

  Future<void> open(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 1100));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final bloc = PayrollBloc(payrollRepository: payroll);
    addTearDown(bloc.close);
    await tester.pumpWidget(BlocProvider<PayrollBloc>.value(
      value: bloc,
      child: MaterialApp.router(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('ru'),
        routerConfig: GoRouter(
          initialLocation: '/',
          routes: [
            GoRoute(
              path: '/',
              builder: (context, _) => TextButton(
                onPressed: () => context.push('/payroll'),
                child: const Text('Ещё'),
              ),
            ),
            GoRoute(
              path: '/payroll',
              // The real one also reads the period anew once this returns.
              builder: (context, _) => TextButton(
                onPressed: () async {
                  await context.push('/adjustment');
                  bloc.add(const LoadPayrollPeriod(
                      storeId: 'store-1', periodId: 'p1'));
                },
                child: const Text('Открыть'),
              ),
            ),
            GoRoute(
              path: '/adjustment',
              builder: (_, _) =>
                  const AddAdjustmentPage(storeId: 'store-1', periodId: 'p1'),
            ),
          ],
        ),
      ),
    ));
    await tester.tap(find.text('Ещё'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Открыть'));
    await tester.pumpAndSettle();
  }

  Future<void> fill(WidgetTester tester) async {
    await tester.enterText(find.byType(TextFormField).at(0), '100');
    await tester.enterText(find.byType(TextFormField).at(1), 'К празднику');
  }

  Future<void> choose(WidgetTester tester, String who) async {
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text(who).last);
    await tester.pumpAndSettle();
  }

  Future<void> submit(WidgetTester tester) async {
    await tester.tap(find.text('Добавить'));
    await tester.pumpAndSettle();
  }

  testWidgets('should not guess whom it is for', (tester) async {
    await open(tester);
    await fill(tester);

    await submit(tester);

    verifyNever(() => payroll.addAdjustment(any(), any(), any()));
    expect(find.text('Выберите сотрудника'), findsWidgets);
  });

  testWidgets('should go to the employee picked by name', (tester) async {
    await open(tester);
    await fill(tester);
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    // Already paid for this month; the server takes no changes.
    expect(find.text('Фаррух'), findsNothing);
    await tester.tap(find.text('Зарина').last);
    await tester.pumpAndSettle();

    await submit(tester);

    final sent = verify(
            () => payroll.addAdjustment('store-1', 'p1', captureAny()))
        .captured
        .single as Map<String, dynamic>;
    expect(sent['staffId'], 's1');
    expect(sent['amount'], 100);
    expect(find.byType(AddAdjustmentPage), findsNothing);
    // One step back, not two.
    expect(find.text('Открыть'), findsOneWidget);
  });

  testWidgets('should go to everyone only when asked to', (tester) async {
    await open(tester);
    await fill(tester);
    await choose(tester, 'Всем сотрудникам');

    await submit(tester);

    final sent = verify(
            () => payroll.addAdjustment('store-1', 'p1', captureAny()))
        .captured
        .single as Map<String, dynamic>;
    expect(sent, isNot(contains('staffId')));
  });
}
