import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_shadows.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/quantity.dart';
import '../../../core/utils/quantity_l10n.dart';
import '../../../domain/entities/sale.dart';
import '../../../domain/entities/sale_item.dart';
import '../../blocs/product/product_list_bloc.dart';
import '../../blocs/product/product_list_event.dart';
import '../../blocs/sales/sales_history_bloc.dart';
import '../../blocs/sales/sales_history_event.dart';
import '../../blocs/sales/sales_history_state.dart';
import '../../blocs/store/store_bloc.dart';
import '../../blocs/store/store_state.dart';
import '../../l10n/app_message_l10n.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/app_snackbar.dart';
import '../../widgets/common/quantity_dialog.dart';
import 'package:dukonpro/l10n/app_localizations.dart';
import '../../widgets/common/app_text_field.dart';

class RefundPage extends StatefulWidget {
  final Sale sale;

  const RefundPage({super.key, required this.sale});

  @override
  State<RefundPage> createState() => _RefundPageState();
}

class _RefundPageState extends State<RefundPage> {
  final _reasonController = TextEditingController();

  /// How much to return, by sale item id. Absent means not selected.
  final Map<String, double> _quantities = {};

  List<SaleItem> get _refundable => widget.sale.items
      .where((item) => item.refundableQuantity > 0)
      .toList();

  bool get _allSelected => _quantities.length == _refundable.length;

  double get _refundTotal => widget.sale.refundAmountFor(_quantities);

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  void _toggleItem(SaleItem item) {
    setState(() {
      if (_quantities.remove(item.id) == null) {
        _quantities[item.id] = item.refundableQuantity;
      }
    });
  }

  String get _storeId {
    final storeState = context.read<StoreBloc>().state;
    return storeState is StoreLoaded
        ? (storeState.selectedStore?.id ?? '')
        : '';
  }

  /// A step down from less than two leaves the smaller part, not nothing:
  /// the checkbox is there for that.
  void _step(SaleItem item, double by) => setState(() {
        _quantities[item.id] = min(roundQuantity(_quantities[item.id]! + by),
            item.refundableQuantity);
      });

  Future<void> _type(SaleItem item) async {
    final quantity = await askQuantity(
      context,
      product: item.productName,
      unit: item.unit,
      quantity: _quantities[item.id]!,
      max: item.refundableQuantity,
    );
    if (quantity != null && mounted) {
      setState(() => _quantities[item.id] = quantity);
    }
  }

  /// Pieces go without saying: `3`, but `1,5 кг`.
  String _shown(double quantity, SaleItem item, AppLocalizations l10n) =>
      item.unit == 'PCS'
          ? formatQuantity(quantity)
          : quantityWithUnit(quantity, item.unit, l10n);

  void _selectAll() {
    setState(() {
      if (_allSelected) {
        _quantities.clear();
      } else {
        for (final item in _refundable) {
          _quantities[item.id] = item.refundableQuantity;
        }
      }
    });
  }

  void _confirmRefund() {
    if (_quantities.isEmpty) return;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(AppLocalizations.of(ctx)!.refundConfirmTitle),
        content: Text(
          AppLocalizations.of(ctx)!.refundConfirmBody(
            Formatters.price(_refundTotal),
            _quantities.length.toString(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(AppLocalizations.of(ctx)!.cancel),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _processRefund();
            },
            child: Text(AppLocalizations.of(ctx)!.confirm,
                style: const TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
  }

  void _processRefund() {
    final refundData = <String, dynamic>{
      'items': [
        for (final MapEntry(:key, :value) in _quantities.entries)
          {'saleItemId': key, 'quantity': value},
      ],
      'reason': _reasonController.text.trim(),
    };

    context.read<SalesHistoryBloc>().add(
          SalesHistoryRefundSale(
            storeId: _storeId,
            saleId: widget.sale.id,
            refundData: refundData,
          ),
        );
  }

  Widget _stepper(SaleItem item, double selected, AppLocalizations l10n) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(Icons.remove),
            tooltip: l10n.a11yDecreaseQuantity,
            onPressed: selected > 1 ? () => _step(item, -1) : null,
          ),
          Semantics(
            button: true,
            hint: l10n.enterQuantityHint,
            child: InkWell(
              onTap: () => _type(item),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 24, minHeight: 48),
                child: Center(
                  widthFactor: 1,
                  child: Text(_shown(selected, item, l10n),
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                ),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: l10n.a11yIncreaseQuantity,
            onPressed: selected < item.refundableQuantity
                ? () => _step(item, 1)
                : null,
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return BlocListener<SalesHistoryBloc, SalesHistoryState>(
      // Not a status comparison: a second partial return leaves the status at
      // PARTIALLY_RETURNED, and the page would sit there as if nothing happened.
      listenWhen: (previous, current) =>
          previous is SalesHistoryLoaded && previous.isRefunding,
      listener: (context, state) {
        if (state is SalesHistoryLoaded && !state.isRefunding) {
          if (state.refundError != null) {
            AppSnackbar.error(context, state.refundError!.resolve(l10n));
            return;
          }
          AppSnackbar.success(context, l10n.snackRefundSuccess);
          // The goods are back in stock; the list behind does not know it.
          context
              .read<ProductListBloc>()
              .add(ProductListLoadRequested(storeId: _storeId));
          context.pop(true);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.refund),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => context.pop(),
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppConstants.spacingMd),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Instructions
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color:
                              AppColors.warning.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(
                              AppConstants.radiusMd),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.info_outline,
                                color: AppColors.warning, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                l10n.refundInstructionBanner,
                                style: TextStyle(
                                    color: context.textPrimary,
                                    fontSize: 14),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Receipt info
                      Text(
                        l10n.transactionDetailReceiptTitle(
                            widget.sale.receiptNo),
                        style: TextStyle(
                          fontSize: 14,
                          color: context.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Select all
                      Row(
                        mainAxisAlignment:
                            MainAxisAlignment.spaceBetween,
                        children: [
                          Text(l10n.products,
                              style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600)),
                          TextButton(
                            onPressed: _selectAll,
                            child: Text(
                              _allSelected
                                  ? l10n.refundDeselectAll
                                  : l10n.refundSelectAll,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      // Items list
                      ..._refundable.map((item) {
                        final selected = _quantities[item.id];
                        final isSelected = selected != null;
                        final isWeighed = allowsFraction(item.unit);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: AppCard(
                            onTap: () => _toggleItem(item),
                            color: isSelected
                                ? AppColors.error
                                    .withValues(alpha: 0.04)
                                : null,
                            child: Row(
                              children: [
                                Checkbox(
                                  value: isSelected,
                                  onChanged: (_) =>
                                      _toggleItem(item),
                                  activeColor: AppColors.error,
                                ),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(item.productName,
                                          style: const TextStyle(
                                              fontWeight:
                                                  FontWeight.w600)),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${_shown(item.refundableQuantity, item, l10n)} x ${Formatters.price(item.unitPrice)}',
                                        style: TextStyle(
                                            fontSize: 13,
                                            color: context.textSecondary),
                                      ),
                                      // A weight is wide: beside the name it
                                      // left no room for it.
                                      if (isSelected && isWeighed)
                                        _stepper(item, selected, l10n),
                                    ],
                                  ),
                                ),
                                if (isSelected &&
                                    !isWeighed &&
                                    item.refundableQuantity > 1)
                                  _stepper(item, selected, l10n),
                              ],
                            ),
                          ),
                        );
                      }),
                      const SizedBox(height: 16),

                      // Reason
                      Text(l10n.refundReasonLabel,
                          style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      AppTextField(
                        controller: _reasonController,
                        hint: l10n.refundReasonHint,
                        maxLines: 3,
                      ),
                    ],
                  ),
                ),
              ),

              // Bottom bar with total and confirm
              Container(
                padding: const EdgeInsets.all(AppConstants.spacingMd),
                decoration: BoxDecoration(
                  color: context.surface,
                  boxShadow: AppShadows.sm,
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                      children: [
                        Text(l10n.refundTotalLabel,
                            style: TextStyle(
                                fontSize: 16,
                                color: context.textSecondary)),
                        Text(
                          Formatters.price(_refundTotal),
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: AppColors.error,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    BlocBuilder<SalesHistoryBloc,
                        SalesHistoryState>(
                      builder: (context, state) {
                        final isRefunding = state
                                is SalesHistoryLoaded &&
                            state.isRefunding;
                        return AppButton(
                          text: l10n.refundSubmitButton,
                          type: AppButtonType.danger,
                          icon: Icons.undo,
                          onPressed: _quantities.isNotEmpty
                              ? _confirmRefund
                              : null,
                          isLoading: isRefunding,
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
