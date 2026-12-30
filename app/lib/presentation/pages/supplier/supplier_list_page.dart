import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../core/utils/money.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/constants/app_constants.dart';
import '../../widgets/common/add_contact_dialog.dart';
import '../../widgets/common/app_empty_state.dart';
import '../../widgets/common/app_error_widget.dart';
import '../../../domain/repositories/supplier_repository.dart';
import '../../../injection.dart';
import '../../blocs/supplier/supplier_list_bloc.dart';
import '../../blocs/supplier/supplier_list_event.dart';
import '../../blocs/supplier/supplier_list_state.dart';
import '../../blocs/store/store_bloc.dart';
import '../../blocs/store/store_state.dart';
import '../../l10n/app_message_l10n.dart';
import '../../widgets/common/list_end.dart';
import 'package:dukonpro/l10n/app_localizations.dart';

class SupplierListPage extends StatefulWidget {
  const SupplierListPage({super.key});

  @override
  State<SupplierListPage> createState() => _SupplierListPageState();
}

class _SupplierListPageState extends State<SupplierListPage> {
  final _searchController = TextEditingController();

  String _formatPrice(double value) {
    return '${formatMoney(value)} TJS';
  }

  String _getStoreId() {
    final storeState = context.read<StoreBloc>().state;
    return storeState is StoreLoaded ? storeState.selectedStore?.id ?? '' : '';
  }

  @override
  void initState() {
    super.initState();
    _loadSuppliers();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _loadSuppliers() {
    context.read<SupplierListBloc>().add(SupplierListLoadRequested(
      storeId: _getStoreId(),
      search: _searchController.text.trim().isEmpty ? null : _searchController.text.trim(),
    ));
  }

  // SupplierListBloc is a single app-wide instance shared with the supplier
  // edit form (pushed from SupplierDetailPage below this page in the stack).
  // context.push keeps this page mounted underneath rather than disposing
  // it, so the bloc's state after a form edit is
  // SupplierFormLoading/Success/Error — states this page's builder doesn't
  // recognize, leaving it on the SizedBox.shrink() fallback. Reload
  // explicitly once the pushed route returns.
  Future<void> _openSupplierDetail(String supplierId) async {
    await context.push('/suppliers/$supplierId', extra: _getStoreId());
    if (mounted) _loadSuppliers();
  }

  void _showAddSupplierDialog() {
    final l10n = AppLocalizations.of(context)!;
    showDialog<void>(
      context: context,
      builder: (_) => AddContactDialog(
        title: l10n.newSupplier,
        nameLabel: l10n.itemName,
        nameHint: l10n.supplierListNameHint,
        confirmLabel: l10n.supplierListAddConfirm,
        anyPhone: true,
        onSave: (data) async {
          await sl<SupplierRepository>().createSupplier(_getStoreId(), data);
          if (mounted) _loadSuppliers();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: context.bg,
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primary,
        onPressed: _showAddSupplierDialog,
        child: const Icon(Icons.add, color: AppColors.onPrimary),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
              child: Row(
                children: [
                  IconButton(tooltip: l10n.back, icon: const Icon(Icons.arrow_back), onPressed: () => context.pop()),
                  Text(l10n.suppliers,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                  const Spacer(),
                  IconButton(
                    tooltip: l10n.addSupplier,
                    icon: const Icon(Icons.add, color: AppColors.primary),
                    onPressed: _showAddSupplierDialog,
                  ),
                ],
              ),
            ),

            // Search
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Container(
                decoration: BoxDecoration(
                  color: context.surface,
                  borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                ),
                child: TextField(
                  controller: _searchController,
                  onChanged: (query) => context
                      .read<SupplierListBloc>()
                      .add(SupplierListSearchChanged(query)),
                  decoration: InputDecoration(
                    hintText: l10n.supplierListSearchHint,
                    hintStyle: TextStyle(color: context.textSecondary, fontSize: 14),
                    prefixIcon: Icon(Icons.search, color: context.textSecondary),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Supplier list
            Expanded(
              child: BlocBuilder<SupplierListBloc, SupplierListState>(
                builder: (context, state) {
                  if (state is SupplierListLoading) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (state is SupplierListError) {
                    return AppErrorWidget(
                      message: state.message.resolve(l10n),
                      onRetry: _loadSuppliers,
                    );
                  }
                  if (state is SupplierListLoaded) {
                    final suppliers = state.suppliers;
                    if (suppliers.isEmpty) {
                      return AppEmptyState(
                        icon: Icons.local_shipping_outlined,
                        title: l10n.supplierListEmptyTitle,
                        subtitle: l10n.supplierListEmptySubtitle,
                        buttonText: l10n.addSupplier,
                        onButtonPressed: _showAddSupplierDialog,
                      );
                    }

                    final totalDebt = state.totalDebt ??
                        suppliers.fold<double>(0, (sum, s) => sum + s.debt);

                    return RefreshIndicator(
                      onRefresh: () async => _loadSuppliers(),
                      child: ListView(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        children: [
                          // Total debt card (orange)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
                            decoration: BoxDecoration(
                              color: context.warningBg,
                              borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                            ),
                            child: Column(
                              children: [
                                Text(l10n.ourDebt,
                                  style: const TextStyle(fontSize: 13, color: AppColors.warning)),
                                const SizedBox(height: 4),
                                Text(_formatPrice(totalDebt),
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.warning,
                                  )),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          // Supplier cards
                          ...suppliers.map((supplier) => GestureDetector(
                            onTap: () => _openSupplierDetail(supplier.id),
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: context.surface,
                                borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: AppColors.primary.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                                    ),
                                    child: const Icon(Icons.factory_outlined, size: 20, color: AppColors.primary),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(supplier.name,
                                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis),
                                        if (supplier.phone != null && supplier.phone!.isNotEmpty) ...[
                                          const SizedBox(height: 2),
                                          Text(supplier.phone!,
                                            style: TextStyle(fontSize: 12, color: context.textSecondary),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis),
                                        ],
                                      ],
                                    ),
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        supplier.debt > 0 ? _formatPrice(supplier.debt) : '0 TJS',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: supplier.debt > 0 ? AppColors.warning : AppColors.success,
                                        ),
                                      ),
                                      if (supplier.debt <= 0)
                                        const Icon(Icons.check, size: 14, color: AppColors.success),
                                    ],
                                  ),
                                  const SizedBox(width: 4),
                                  Icon(Icons.chevron_right, color: context.textSecondary, size: 20),
                                ],
                              ),
                            ),
                          )),
                          ListEnd(
                            hasMore: state.hasMore,
                            loadMoreFailed: state.loadMoreFailed,
                            currentPage: state.currentPage,
                            onLoadMore: () =>
                                context.read<SupplierListBloc>().add(SupplierListLoadMore()),
                          ),
                        ],
                      ),
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
