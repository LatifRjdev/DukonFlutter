import 'package:dio/dio.dart' show RequestOptions, Response;
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:dukonpro/core/network/dio_client.dart';
import 'package:dukonpro/core/network/network_info.dart';
import 'package:dukonpro/domain/repositories/debt_repository.dart';
import 'package:dukonpro/presentation/blocs/debt/debt_bloc.dart';
import 'package:dukonpro/presentation/blocs/debt/debt_event.dart';
import 'package:dukonpro/presentation/blocs/debt/debt_state.dart';

class _MockDioClient extends Mock implements DioClient {}
class _MockDebtRepository extends Mock implements DebtRepository {}
class _MockNetworkInfo extends Mock implements NetworkInfo {}

void main() {
  late _MockDioClient dioClient;
  late _MockDebtRepository debtRepository;
  late _MockNetworkInfo networkInfo;

  setUp(() {
    dioClient = _MockDioClient();
    debtRepository = _MockDebtRepository();
    networkInfo = _MockNetworkInfo();
  });

  group('DebtBloc offline payment', () {
    // It read one page of customers and kept those who owe, so anyone further
    // down the list was missing, from the total too.
    blocTest<DebtBloc, DebtState>(
      'should list everyone who owes when the overview is requested',
      setUp: () {
        when(() => dioClient.get('/stores/store-1/finances/credits-summary'))
            .thenAnswer((_) async => Response(
                  requestOptions: RequestOptions(),
                  data: {
                    'receivables': {
                      'totalAmount': 80.5,
                      'customers': [
                        {'id': 'c1', 'name': 'Алишер', 'debt': 80.5},
                      ],
                    },
                    'payables': {
                      'totalAmount': 70,
                      'suppliers': [
                        {'id': 's1', 'name': 'Склад', 'debt': 70},
                      ],
                    },
                  },
                ));
      },
      build: () => DebtBloc(
        dioClient: dioClient,
        debtRepository: debtRepository,
        networkInfo: networkInfo,
      ),
      act: (bloc) =>
          bloc.add(const DebtsOverviewRequested(storeId: 'store-1')),
      expect: () => [
        isA<DebtLoading>(),
        isA<DebtsOverviewLoaded>()
            .having((s) => s.customers.single['name'], 'customer', 'Алишер')
            .having((s) => s.totalCustomerDebt, 'customers owe', 80.5)
            .having((s) => s.suppliers.single['name'], 'supplier', 'Склад')
            .having((s) => s.totalSupplierDebt, 'we owe', 70),
      ],
    );

    blocTest<DebtBloc, DebtState>(
      'should show what a supplier was already paid',
      setUp: () {
        when(() => dioClient.get('/stores/store-1/suppliers/s1/debts'))
            .thenAnswer((_) async => Response(
                  requestOptions: RequestOptions(),
                  data: {
                    'supplierId': 's1',
                    'debt': 70,
                    'recentPayments': [
                      {'id': 'p1', 'amount': 30, 'method': 'CASH'},
                    ],
                  },
                ));
      },
      build: () => DebtBloc(
        dioClient: dioClient,
        debtRepository: debtRepository,
        networkInfo: networkInfo,
      ),
      act: (bloc) => bloc.add(const SupplierDebtsRequested(
          storeId: 'store-1', supplierId: 's1')),
      expect: () => [
        isA<DebtLoading>(),
        isA<SupplierDebtsLoaded>()
            .having((s) => s.payments.single['amount'], 'paid', 30),
      ],
    );

    group('DebtPaymentSubmitted (customer payment)', () {
      blocTest<DebtBloc, DebtState>(
        'should emit DebtPaymentQueued when adding customer payment offline',
        setUp: () {
          when(() => networkInfo.isConnected).thenAnswer((_) async => false);
          when(() => debtRepository.addCustomerPayment(
                any(),
                any(),
                any(),
              )).thenAnswer((_) async {});
        },
        build: () => DebtBloc(
          dioClient: dioClient,
          debtRepository: debtRepository,
          networkInfo: networkInfo,
        ),
        act: (bloc) => bloc.add(
          const DebtPaymentSubmitted(
            storeId: 'store-1',
            customerId: 'customer-1',
            saleId: 'sale-1',
            amount: 100.0,
            method: 'CASH',
          ),
        ),
        expect: () => [
          isA<DebtLoading>(),
          isA<DebtPaymentQueued>(),
        ],
        verify: (_) {
          verify(() => debtRepository.addCustomerPayment(
            'store-1',
            'customer-1',
            {
              'saleId': 'sale-1',
              'amount': 100.0,
              'method': 'CASH',
            },
          )).called(1);
        },
      );

      blocTest<DebtBloc, DebtState>(
        'should emit DebtPaymentQueued with notes when offline customer payment includes notes',
        setUp: () {
          when(() => networkInfo.isConnected).thenAnswer((_) async => false);
          when(() => debtRepository.addCustomerPayment(
                any(),
                any(),
                any(),
              )).thenAnswer((_) async {});
        },
        build: () => DebtBloc(
          dioClient: dioClient,
          debtRepository: debtRepository,
          networkInfo: networkInfo,
        ),
        act: (bloc) => bloc.add(
          const DebtPaymentSubmitted(
            storeId: 'store-1',
            customerId: 'customer-1',
            saleId: 'sale-1',
            amount: 50.5,
            method: 'CARD',
            notes: 'Partial payment',
          ),
        ),
        expect: () => [
          isA<DebtLoading>(),
          isA<DebtPaymentQueued>(),
        ],
        verify: (_) {
          verify(() => debtRepository.addCustomerPayment(
            'store-1',
            'customer-1',
            {
              'saleId': 'sale-1',
              'amount': 50.5,
              'method': 'CARD',
              'notes': 'Partial payment',
            },
          )).called(1);
        },
      );
    });

    group('SupplierPaymentSubmitted (supplier payment)', () {
      blocTest<DebtBloc, DebtState>(
        'should emit DebtPaymentQueued when adding supplier payment offline',
        setUp: () {
          when(() => networkInfo.isConnected).thenAnswer((_) async => false);
          when(() => debtRepository.addSupplierPayment(
                any(),
                any(),
                any(),
              )).thenAnswer((_) async {});
        },
        build: () => DebtBloc(
          dioClient: dioClient,
          debtRepository: debtRepository,
          networkInfo: networkInfo,
        ),
        act: (bloc) => bloc.add(
          const SupplierPaymentSubmitted(
            storeId: 'store-1',
            supplierId: 'supplier-1',
            amount: 200.0,
            method: 'CASH',
          ),
        ),
        expect: () => [
          isA<DebtLoading>(),
          isA<DebtPaymentQueued>(),
        ],
        verify: (_) {
          verify(() => debtRepository.addSupplierPayment(
            'store-1',
            'supplier-1',
            {
              'amount': 200.0,
              'method': 'CASH',
            },
          )).called(1);
        },
      );

      blocTest<DebtBloc, DebtState>(
        'should emit DebtPaymentQueued with notes when offline supplier payment includes notes',
        setUp: () {
          when(() => networkInfo.isConnected).thenAnswer((_) async => false);
          when(() => debtRepository.addSupplierPayment(
                any(),
                any(),
                any(),
              )).thenAnswer((_) async {});
        },
        build: () => DebtBloc(
          dioClient: dioClient,
          debtRepository: debtRepository,
          networkInfo: networkInfo,
        ),
        act: (bloc) => bloc.add(
          const SupplierPaymentSubmitted(
            storeId: 'store-1',
            supplierId: 'supplier-1',
            amount: 150.75,
            method: 'TRANSFER',
            notes: 'Invoice #456',
          ),
        ),
        expect: () => [
          isA<DebtLoading>(),
          isA<DebtPaymentQueued>(),
        ],
        verify: (_) {
          verify(() => debtRepository.addSupplierPayment(
            'store-1',
            'supplier-1',
            {
              'amount': 150.75,
              'method': 'TRANSFER',
              'notes': 'Invoice #456',
            },
          )).called(1);
        },
      );
    });
  });
}
