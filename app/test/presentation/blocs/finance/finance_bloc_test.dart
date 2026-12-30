import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:dukonpro/core/errors/app_message.dart';
import 'package:dukonpro/core/errors/exceptions.dart';
import 'package:dukonpro/domain/entities/finance_summary.dart';
import 'package:dukonpro/domain/repositories/finance_repository.dart';
import 'package:dukonpro/presentation/blocs/finance/finance_bloc.dart';
import 'package:dukonpro/presentation/blocs/finance/finance_event.dart';
import 'package:dukonpro/presentation/blocs/finance/finance_state.dart';

class MockFinanceRepository extends Mock implements FinanceRepository {}

void main() {
  late MockFinanceRepository repository;

  const summary = FinanceSummary(
    totalIncome: 100,
    totalExpenses: 40,
    salesCount: 5,
    avgCheck: 20,
  );

  setUp(() {
    repository = MockFinanceRepository();
  });

  group('FinanceBloc', () {
    test('initial state is FinanceInitial', () {
      final bloc = FinanceBloc(financeRepository: repository);
      expect(bloc.state, isA<FinanceInitial>());
    });

    group('FinanceDashboardRequested', () {
      blocTest<FinanceBloc, FinanceState>(
        'emits [FinanceLoading, FinanceLoaded] on success',
        setUp: () {
          when(() => repository.getDashboard(
                any(),
                startDate: any(named: 'startDate'),
                endDate: any(named: 'endDate'),
              )).thenAnswer((_) async => summary);
        },
        build: () => FinanceBloc(financeRepository: repository),
        act: (bloc) =>
            bloc.add(const FinanceDashboardRequested(storeId: 'store-1')),
        expect: () => [
          isA<FinanceLoading>(),
          const FinanceLoaded(summary: summary),
        ],
        verify: (_) {
          verify(() => repository.getDashboard(
                'store-1',
                startDate: null,
                endDate: null,
              )).called(1);
        },
      );

      blocTest<FinanceBloc, FinanceState>(
        'forwards startDate/endDate from the event to the repository',
        setUp: () {
          when(() => repository.getDashboard(
                any(),
                startDate: any(named: 'startDate'),
                endDate: any(named: 'endDate'),
              )).thenAnswer((_) async => summary);
        },
        build: () => FinanceBloc(financeRepository: repository),
        act: (bloc) => bloc.add(FinanceDashboardRequested(
          storeId: 'store-1',
          startDate: DateTime.utc(2026, 1, 1),
          endDate: DateTime.utc(2026, 1, 31),
        )),
        expect: () => [
          isA<FinanceLoading>(),
          const FinanceLoaded(summary: summary),
        ],
        verify: (_) {
          verify(() => repository.getDashboard(
                'store-1',
                startDate: DateTime.utc(2026, 1, 1),
                endDate: DateTime.utc(2026, 1, 31),
              )).called(1);
        },
      );

      blocTest<FinanceBloc, FinanceState>(
        'emits [FinanceLoading, FinanceError] with offline message on '
        'NetworkException',
        setUp: () {
          when(() => repository.getDashboard(
                any(),
                startDate: any(named: 'startDate'),
                endDate: any(named: 'endDate'),
              )).thenThrow(const NetworkException());
        },
        build: () => FinanceBloc(financeRepository: repository),
        act: (bloc) =>
            bloc.add(const FinanceDashboardRequested(storeId: 'store-1')),
        expect: () => [
          isA<FinanceLoading>(),
          const FinanceError(AppMessage.offline),
        ],
      );

      blocTest<FinanceBloc, FinanceState>(
        'emits [FinanceLoading, FinanceError] and never leaks raw exception '
        'text on unknown errors',
        setUp: () {
          when(() => repository.getDashboard(
                any(),
                startDate: any(named: 'startDate'),
                endDate: any(named: 'endDate'),
              )).thenThrow(Exception('DioException [bad response]: boom'));
        },
        build: () => FinanceBloc(financeRepository: repository),
        act: (bloc) =>
            bloc.add(const FinanceDashboardRequested(storeId: 'store-1')),
        expect: () => [
          isA<FinanceLoading>(),
          // The no-leak property is now carried by the type: an AppMessage
          // cannot contain Dio text. Assert the member instead.
          predicate<FinanceState>(
              (s) => s is FinanceError && s.message == AppMessage.unknownError,
              'FinanceError(unknownError)'),
        ],
      );
    });

    group('FinanceRefreshRequested', () {
      const newer = FinanceSummary(
        totalIncome: 90,
        totalExpenses: 40,
        salesCount: 4,
        avgCheck: 22.5,
      );
      late List<Object> answers;

      setUp(() {
        answers = [summary, newer];
        Future<FinanceSummary> next() async {
          final answer = answers.removeAt(0);
          if (answer is FinanceSummary) return answer;
          throw answer;
        }

        when(() => repository.getDashboard(any(),
            startDate: any(named: 'startDate'),
            endDate: any(named: 'endDate'))).thenAnswer((_) => next());
        when(() => repository.getSummary(any(),
            period: any(named: 'period'),
            startDate: any(named: 'startDate'),
            endDate: any(named: 'endDate'))).thenAnswer((_) => next());
      });

      Future<List<FinanceState>> refresh(
          FinanceBloc bloc, FinanceEvent shown) async {
        bloc.add(shown);
        await pumpEventQueue();
        final states = <FinanceState>[];
        final listening = bloc.stream.listen(states.add);
        bloc.add(const FinanceRefreshRequested());
        await pumpEventQueue();
        await listening.cancel();
        await bloc.close();
        return states;
      }

      test('should replace the figures without a spinner', () async {
        final states = await refresh(FinanceBloc(financeRepository: repository),
            const FinanceDashboardRequested(storeId: 'store-1'));
        expect(states, [const FinanceLoaded(summary: newer)]);
      });

      test('should ask for the period on screen', () async {
        final states = await refresh(FinanceBloc(financeRepository: repository),
            const FinancePeriodChanged(storeId: 'store-1', period: 'day'));
        expect(states, [const FinanceLoaded(summary: newer, period: 'day')]);
        verify(() => repository.getSummary('store-1', period: 'day')).called(2);
      });

      test('should keep the figures when there is no answer', () async {
        answers = [summary, const NetworkException()];
        final states = await refresh(FinanceBloc(financeRepository: repository),
            const FinanceDashboardRequested(storeId: 'store-1'));
        expect(states, [
          const FinanceLoaded(
              summary: summary, refreshError: AppMessage.offline),
        ]);
      });

      test('should try again after an error', () async {
        answers = [const NetworkException(), newer];
        final states = await refresh(FinanceBloc(financeRepository: repository),
            const FinanceDashboardRequested(storeId: 'store-1'));
        expect(states.last, const FinanceLoaded(summary: newer));
      });

      test('should not put an earlier period over the one chosen since',
          () async {
        final slow = Completer<FinanceSummary>();
        final bloc = FinanceBloc(financeRepository: repository)
          ..add(const FinanceDashboardRequested(storeId: 'store-1'));
        await pumpEventQueue();
        when(() => repository.getDashboard(any(),
            startDate: any(named: 'startDate'),
            endDate: any(named: 'endDate'))).thenAnswer((_) => slow.future);
        bloc.add(const FinanceRefreshRequested());
        await pumpEventQueue();
        bloc.add(const FinancePeriodChanged(storeId: 'store-1', period: 'day'));
        await pumpEventQueue();
        slow.complete(summary);
        await pumpEventQueue();

        verify(() => repository.getDashboard('store-1')).called(2);
        expect(bloc.state, const FinanceLoaded(summary: newer, period: 'day'));
        await bloc.close();
      });
    });

    group('FinancePeriodChanged', () {
      blocTest<FinanceBloc, FinanceState>(
        'emits [FinanceLoading, FinanceLoaded] with the requested period '
        'on success',
        setUp: () {
          when(() => repository.getSummary(
                any(),
                period: any(named: 'period'),
              )).thenAnswer((_) async => summary);
        },
        build: () => FinanceBloc(financeRepository: repository),
        act: (bloc) => bloc.add(
          const FinancePeriodChanged(storeId: 'store-1', period: 'week'),
        ),
        expect: () => [
          isA<FinanceLoading>(),
          const FinanceLoaded(summary: summary, period: 'week'),
        ],
        verify: (_) {
          verify(() => repository.getSummary('store-1', period: 'week'))
              .called(1);
        },
      );

      blocTest<FinanceBloc, FinanceState>(
        'emits [FinanceLoading, FinanceError] with server message on '
        'ServerException',
        setUp: () {
          when(() => repository.getSummary(
                any(),
                period: any(named: 'period'),
              )).thenThrow(const ServerException('boom', statusCode: 500));
        },
        build: () => FinanceBloc(financeRepository: repository),
        act: (bloc) => bloc.add(
          const FinancePeriodChanged(storeId: 'store-1', period: 'month'),
        ),
        expect: () => [
          isA<FinanceLoading>(),
          const FinanceError(AppMessage.serverError),
        ],
      );

      blocTest<FinanceBloc, FinanceState>(
        'emits [FinanceLoading, FinanceError] with session-expired message '
        'on UnauthorizedException',
        setUp: () {
          when(() => repository.getSummary(
                any(),
                period: any(named: 'period'),
              )).thenThrow(const UnauthorizedException());
        },
        build: () => FinanceBloc(financeRepository: repository),
        act: (bloc) => bloc.add(
          const FinancePeriodChanged(storeId: 'store-1', period: 'month'),
        ),
        expect: () => [
          isA<FinanceLoading>(),
          const FinanceError(AppMessage.sessionExpired),
        ],
      );
    });
  });
}
