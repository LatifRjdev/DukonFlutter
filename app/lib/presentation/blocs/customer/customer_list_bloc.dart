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
    on<CustomerListLoadMore>(_onLoadMore);
    on<CustomerListSearchChanged>(_onSearchChanged);
    on<CustomerCreateRequested>(_onCreateRequested);
    on<CustomerUpdateRequested>(_onUpdateRequested);
  }

  /// How long typing has to pause before the search is sent.
  static const searchDelay = Duration(milliseconds: 300);

  String _storeId = '';

  /// Tells a waiting search that something newer has replaced it.
  int _searchNo = 0;

  /// Counts the lists asked for. An answer to an earlier one is dropped, or a
  /// slow reply for "A" would replace, or extend, the list for "Ali".
  int _listNo = 0;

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
    final listNo = ++_listNo;
    emit(CustomerListLoading());
    _storeId = event.storeId;
    try {
      final result = await _customerRepository.getCustomers(
        event.storeId,
        page: event.page,
        search: event.search,
        filter: event.filter,
      );
      if (listNo != _listNo) return;
      emit(CustomerListLoaded(
        customers: result.data,
        total: result.total,
        totalPages: result.totalPages,
        currentPage: event.page,
        search: event.search,
        filter: event.filter,
        totalDebt: result.totalDebt,
      ));
    } catch (e) {
      if (listNo != _listNo) return;
      emit(CustomerListError(mapErrorToAppMessage(e)));
    }
  }

  Future<void> _onLoadMore(CustomerListLoadMore event, Emitter<CustomerListState> emit) async {
    final asked = state;
    if (asked is! CustomerListLoaded || !asked.hasMore || asked.isLoadingMore) return;
    final listNo = _listNo;
    emit(asked.copyWith(isLoadingMore: true, loadMoreFailed: false));
    try {
      final nextPage = asked.currentPage + 1;
      final result = await _customerRepository.getCustomers(
        _storeId,
        page: nextPage,
        search: asked.search,
        filter: asked.filter,
      );
      final now = state;
      if (listNo != _listNo || now is! CustomerListLoaded) return;
      // A row added since the first page pushes the last ones onto this one.
      final shown = {for (final item in now.customers) item.id};
      emit(now.copyWith(
        customers: [
          ...now.customers,
          ...result.data.where((item) => !shown.contains(item.id)),
        ],
        total: result.total,
        totalPages: result.totalPages,
        currentPage: nextPage,
        isLoadingMore: false,
      ));
    } catch (e) {
      final now = state;
      if (listNo != _listNo || now is! CustomerListLoaded) return;
      emit(now.copyWith(isLoadingMore: false, loadMoreFailed: true));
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
        filter: event.filter,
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
