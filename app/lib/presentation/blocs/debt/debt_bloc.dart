import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/errors/app_message.dart';
import '../../../core/errors/error_messages.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/network/network_info.dart';
import '../../../domain/repositories/debt_repository.dart';
import 'debt_event.dart';
import 'debt_state.dart';

class DebtBloc extends Bloc<DebtEvent, DebtState> {
  final DioClient _dioClient;
  final DebtRepository _debtRepository;
  final NetworkInfo _networkInfo;

  DebtBloc({
    required DioClient dioClient,
    required DebtRepository debtRepository,
    required NetworkInfo networkInfo,
  })  : _dioClient = dioClient,
        _debtRepository = debtRepository,
        _networkInfo = networkInfo,
        super(DebtInitial()) {
    on<CustomerDebtsRequested>(_onCustomerDebts);
    on<SupplierDebtsRequested>(_onSupplierDebts);
    on<DebtPaymentSubmitted>(_onDebtPayment);
    on<SupplierPaymentSubmitted>(_onSupplierPayment);
    on<DebtsOverviewRequested>(_onOverviewRequested);
  }

  Future<void> _onCustomerDebts(CustomerDebtsRequested event, Emitter<DebtState> emit) async {
    emit(DebtLoading());
    try {
      final response = await _dioClient.get(ApiEndpoints.customerDebts(event.storeId, event.customerId));
      final data = response.data as Map<String, dynamic>;
      final sales = (data['sales'] as List).map((s) => s as Map<String, dynamic>).toList();
      final totalDebt = (data['totalDebt'] as num).toDouble();
      emit(CustomerDebtsLoaded(sales: sales, totalDebt: totalDebt));
    } catch (e) {
      emit(DebtError(mapErrorToAppMessage(e)));
    }
  }

  Future<void> _onSupplierDebts(SupplierDebtsRequested event, Emitter<DebtState> emit) async {
    emit(DebtLoading());
    try {
      final response = await _dioClient.get(ApiEndpoints.supplierDebts(event.storeId, event.supplierId));
      final data = response.data as Map<String, dynamic>;
      final debt = (data['debt'] as num).toDouble();
      emit(SupplierDebtsLoaded(
          debt: debt, payments: _maps(data['recentPayments'])));
    } catch (e) {
      emit(DebtError(mapErrorToAppMessage(e)));
    }
  }

  Future<void> _onDebtPayment(DebtPaymentSubmitted event, Emitter<DebtState> emit) async {
    emit(DebtLoading());
    try {
      final wasOnline = await _networkInfo.isConnected;
      await _debtRepository.addCustomerPayment(
        event.storeId,
        event.customerId,
        {
          'saleId': event.saleId,
          'amount': event.amount,
          'method': event.method,
          if (event.notes != null) 'notes': event.notes,
        },
      );
      if (!wasOnline) {
        emit(const DebtPaymentQueued());
      } else {
        emit(const DebtPaymentSuccess(AppMessage.paymentAccepted));
        add(CustomerDebtsRequested(storeId: event.storeId, customerId: event.customerId));
      }
    } catch (e) {
      emit(DebtError(mapErrorToAppMessage(e)));
    }
  }

  static List<Map<String, dynamic>> _maps(dynamic list) =>
      (list as List? ?? const []).cast<Map<String, dynamic>>();

  Future<void> _onOverviewRequested(DebtsOverviewRequested event, Emitter<DebtState> emit) async {
    emit(DebtLoading());
    try {
      // The lists of customers and suppliers come a page at a time; this has
      // everyone who owes or is owed, and the totals.
      final response = await _dioClient
          .get('/stores/${event.storeId}/finances/credits-summary');
      final summary = response.data as Map<String, dynamic>;
      final receivables = summary['receivables'] as Map<String, dynamic>? ?? {};
      final payables = summary['payables'] as Map<String, dynamic>? ?? {};

      emit(DebtsOverviewLoaded(
        customers: _maps(receivables['customers']),
        suppliers: _maps(payables['suppliers']),
        totalCustomerDebt: (receivables['totalAmount'] as num? ?? 0).toDouble(),
        totalSupplierDebt: (payables['totalAmount'] as num? ?? 0).toDouble(),
      ));
    } catch (e) {
      emit(DebtError(mapErrorToAppMessage(e)));
    }
  }

  Future<void> _onSupplierPayment(SupplierPaymentSubmitted event, Emitter<DebtState> emit) async {
    emit(DebtLoading());
    try {
      final wasOnline = await _networkInfo.isConnected;
      await _debtRepository.addSupplierPayment(
        event.storeId,
        event.supplierId,
        {
          'amount': event.amount,
          'method': event.method,
          if (event.notes != null) 'notes': event.notes,
        },
      );
      if (!wasOnline) {
        emit(const DebtPaymentQueued());
      } else {
        emit(const DebtPaymentSuccess(AppMessage.paymentRecorded));
        add(SupplierDebtsRequested(storeId: event.storeId, supplierId: event.supplierId));
      }
    } catch (e) {
      emit(DebtError(mapErrorToAppMessage(e)));
    }
  }
}
