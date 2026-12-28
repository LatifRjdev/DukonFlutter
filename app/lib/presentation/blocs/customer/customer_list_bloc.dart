import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/errors/error_messages.dart';
import '../../../domain/repositories/customer_repository.dart';
import 'customer_list_event.dart';
import 'customer_list_state.dart';

class CustomerListBloc extends Bloc<CustomerListEvent, CustomerListState> {
  final CustomerRepository _customerRepository;

  CustomerListBloc({required CustomerRepository customerRepository})
      : _customerRepository = customerRepository,
        super(CustomerListInitial()) {
    on<CustomerListLoadRequested>(_onLoadRequested);
    on<CustomerListSearchChanged>(_onSearchChanged);
    on<CustomerCreateRequested>(_onCreateRequested);
    on<CustomerUpdateRequested>(_onUpdateRequested);
  }

  /// How long typing has to pause before the search is sent.
  static const searchDelay = Duration(milliseconds: 300);

  String _storeId = '';

  /// Tells a waiting search that something newer has replaced it.
  int _searchNo = 0;

  /// The latest request. An answer to an older one is dropped, or a slow reply
  /// for "A" would replace the list for "Ali".
  CustomerListLoadRequested? _latest;

  Future<void> _onLoadRequested(
    CustomerListLoadRequested event,
    Emitter<CustomerListState> emit,
  ) {
    _searchNo++;
    return _load(event, emit);
  }

  Future<void> _load(
    CustomerListLoadRequested event,
    Emitter<CustomerListState> emit,
  ) async {
    _latest = event;
    emit(CustomerListLoading());
    _storeId = event.storeId;
    try {
      final result = await _customerRepository.getCustomers(
        event.storeId,
        page: event.page,
        search: event.search,
      );
      if (_latest != event) return;
      emit(CustomerListLoaded(
        customers: result.data,
        total: result.total,
        totalPages: result.totalPages,
        currentPage: event.page,
        search: event.search,
      ));
    } catch (e) {
      if (_latest != event) return;
      emit(CustomerListError(mapErrorToAppMessage(e)));
    }
  }

  Future<void> _onSearchChanged(
    CustomerListSearchChanged event,
    Emitter<CustomerListState> emit,
  ) async {
    final searchNo = ++_searchNo;
    await Future<void>.delayed(searchDelay);
    if (searchNo != _searchNo || emit.isDone) return;
    final query = event.query.trim();
    await _load(
      CustomerListLoadRequested(
        storeId: _storeId,
        search: query.isEmpty ? null : query,
      ),
      emit,
    );
  }

  Future<void> _onCreateRequested(
    CustomerCreateRequested event,
    Emitter<CustomerListState> emit,
  ) async {
    emit(CustomerFormLoading());
    try {
      final customer = await _customerRepository.createCustomer(event.storeId, event.data);
      emit(CustomerFormSuccess(customer: customer, isEditing: false));
    } catch (e) {
      emit(CustomerFormError(mapErrorToAppMessage(e)));
    }
  }

  Future<void> _onUpdateRequested(
    CustomerUpdateRequested event,
    Emitter<CustomerListState> emit,
  ) async {
    emit(CustomerFormLoading());
    try {
      final customer = await _customerRepository.updateCustomer(
        event.storeId,
        event.customerId,
        event.data,
      );
      emit(CustomerFormSuccess(customer: customer, isEditing: true));
    } catch (e) {
      emit(CustomerFormError(mapErrorToAppMessage(e)));
    }
  }
}
