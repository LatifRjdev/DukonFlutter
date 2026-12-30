import 'package:bloc_test/bloc_test.dart';
import 'package:dukonpro/domain/entities/investment.dart';
import 'package:dukonpro/injection.dart';
import 'package:dukonpro/l10n/app_localizations.dart';
import 'package:dukonpro/presentation/blocs/investment/investment_bloc.dart';
import 'package:dukonpro/presentation/blocs/investment/investment_event.dart';
import 'package:dukonpro/presentation/blocs/investment/investment_state.dart';
import 'package:dukonpro/presentation/pages/finance/investment_list_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

class _MockInvestmentBloc extends MockBloc<InvestmentEvent, InvestmentState>
    implements InvestmentBloc {}

void main() {
  tearDown(() => sl.unregister<InvestmentBloc>());

  testWidgets('should open an investment and reload the list after a change',
      (tester) async {
    final investment = Investment(
      id: 'inv-1',
      storeId: 'store-1',
      name: 'Холодильник',
      amount: 5000,
      investorName: 'Фаррух',
      status: 'ACTIVE',
      startDate: DateTime(2024, 3, 1),
      createdAt: DateTime(2024, 3, 1),
    );
    final bloc = _MockInvestmentBloc();
    when(() => bloc.state).thenReturn(
      InvestmentLoaded(investments: [investment], total: 1, totalPages: 1),
    );
    sl.registerFactory<InvestmentBloc>(() => bloc);
    Object? opened;
    final router = GoRouter(routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const InvestmentListPage(storeId: 'store-1'),
      ),
      GoRoute(
        path: '/investments/add',
        builder: (context, state) {
          opened = state.extra;
          return TextButton(
            onPressed: () => context.pop(true),
            child: const Text('saved'),
          );
        },
      ),
    ]);
    await tester.pumpWidget(MaterialApp.router(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('ru'),
      routerConfig: router,
    ));
    await tester.pumpAndSettle();
    clearInteractions(bloc);

    await tester.tap(find.text('Холодильник'));
    await tester.pumpAndSettle();
    expect(opened, investment);

    await tester.tap(find.text('saved'));
    await tester.pumpAndSettle();
    verify(() => bloc.add(const InvestmentListRequested(storeId: 'store-1')))
        .called(1);
  });
}
