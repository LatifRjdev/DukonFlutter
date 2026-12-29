import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/errors/error_messages.dart';
import '../../../domain/repositories/supplier_repository.dart';
import 'supplier_list_event.dart';
import 'supplier_list_state.dart';

class SupplierListBloc extends Bloc<SupplierListEvent, SupplierListState> {
  final SupplierRepository _supplierRepository;

  SupplierListBloc({required SupplierRepository supplierRepository})
      : _supplierRepository = supplierRepository,
        super(SupplierListInitial()) {
    on<SupplierListLoadRequested>(_onLoadRequested);
    on<SupplierListLoadMore>(_onLoadMore);
    on<SupplierListSearchChanged>(_onSearchChanged);
    on<SupplierCreateRequested>(_onCreateRequested);
    on<SupplierUpdateRequested>(_onUpdateRequested);
  }

  /// How long typing has to pause before the search is sent.
  static const searchDelay = Duration(milliseconds: 300);

  String _storeId = '';

  /// Tells a waiting search that something newer has replaced it.
  int _searchNo = 0;

  /// Counts the lists asked for. An answer to an earlier one is dropped, or a
  /// slow reply would replace or extend the list that was asked for last.
  int _listNo = 0;

  Future<void> _onLoadRequested(
    SupplierListLoadRequested event,
    Emitter<SupplierListState> emit,
  ) {
    _searchNo++;
    return _load(event, emit);
  }

  Future<void> _load(
    SupplierListLoadRequested event,
    Emitter<SupplierListState> emit,
  ) async {
    final listNo = ++_listNo;
    emit(SupplierListLoading());
    _storeId = event.storeId;
    try {
      final result = await _supplierRepository.getSuppliers(
        event.storeId,
        page: event.page,
        search: event.search,
      );
      if (listNo != _listNo) return;
      emit(SupplierListLoaded(
        suppliers: result.data,
        total: result.total,
        totalPages: result.totalPages,
        currentPage: event.page,
        search: event.search,
        totalDebt: result.totalDebt,
      ));
    } catch (e) {
      if (listNo != _listNo) return;
      emit(SupplierListError(mapErrorToAppMessage(e)));
    }
  }

  Future<void> _onLoadMore(SupplierListLoadMore event, Emitter<SupplierListState> emit) async {
    final asked = state;
    if (asked is! SupplierListLoaded || !asked.hasMore || asked.isLoadingMore) return;
    final listNo = _listNo;
    emit(asked.copyWith(isLoadingMore: true, loadMoreFailed: false));
    try {
      final nextPage = asked.currentPage + 1;
      final result = await _supplierRepository.getSuppliers(
        _storeId,
        page: nextPage,
        search: asked.search,
      );
      final now = state;
      if (listNo != _listNo || now is! SupplierListLoaded) return;
      // A row added since the first page pushes the last ones onto this one.
      final shown = {for (final item in now.suppliers) item.id};
      emit(now.copyWith(
        suppliers: [
          ...now.suppliers,
          ...result.data.where((item) => !shown.contains(item.id)),
        ],
        total: result.total,
        totalPages: result.totalPages,
        currentPage: nextPage,
        isLoadingMore: false,
      ));
    } catch (e) {
      final now = state;
      if (listNo != _listNo || now is! SupplierListLoaded) return;
      emit(now.copyWith(isLoadingMore: false, loadMoreFailed: true));
    }
  }

  Future<void> _onSearchChanged(
    SupplierListSearchChanged event,
    Emitter<SupplierListState> emit,
  ) async {
    final searchNo = ++_searchNo;
    await Future<void>.delayed(searchDelay);
    if (searchNo != _searchNo || emit.isDone) return;
    final query = event.query.trim();
    await _load(
      SupplierListLoadRequested(
        storeId: _storeId,
        search: query.isEmpty ? null : query,
      ),
      emit,
    );
  }

  Future<void> _onCreateRequested(
    SupplierCreateRequested event,
    Emitter<SupplierListState> emit,
  ) async {
    emit(SupplierFormLoading());
    try {
      final supplier = await _supplierRepository.createSupplier(event.storeId, event.data);
      emit(SupplierFormSuccess(supplier: supplier, isEditing: false));
    } catch (e) {
      emit(SupplierFormError(mapErrorToAppMessage(e)));
    }
  }

  Future<void> _onUpdateRequested(
    SupplierUpdateRequested event,
    Emitter<SupplierListState> emit,
  ) async {
    emit(SupplierFormLoading());
    try {
      final supplier = await _supplierRepository.updateSupplier(
        event.storeId,
        event.supplierId,
        event.data,
      );
      emit(SupplierFormSuccess(supplier: supplier, isEditing: true));
    } catch (e) {
      emit(SupplierFormError(mapErrorToAppMessage(e)));
    }
  }
}
