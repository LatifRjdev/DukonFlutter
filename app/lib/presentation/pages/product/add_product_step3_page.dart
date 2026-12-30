import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/utils/quantity.dart';
import '../../../core/utils/quantity_l10n.dart';
import '../../blocs/product/product_form_bloc.dart';
import '../../blocs/product/product_form_event.dart';
import '../../blocs/product/product_form_state.dart';
import '../../blocs/product/product_list_bloc.dart';
import '../../blocs/product/product_list_event.dart';
import '../../blocs/store/store_bloc.dart';
import '../../blocs/store/store_state.dart';
import '../../l10n/app_message_l10n.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_text_field.dart';
import '../../widgets/common/app_snackbar.dart';
import '../../widgets/product/product_photo_picker.dart';
import '../../widgets/supplier/supplier_dropdown.dart';
import 'package:dukonpro/l10n/app_localizations.dart';

class AddProductStep3Page extends StatefulWidget {
  const AddProductStep3Page({super.key});

  @override
  State<AddProductStep3Page> createState() => _AddProductStep3PageState();
}

class _AddProductStep3PageState extends State<AddProductStep3Page> {
  final _formKey = GlobalKey<FormState>();
  final _quantityController = TextEditingController();
  final _minQuantityController = TextEditingController();
  String? _selectedSupplierId;
  bool _isEditing = false;

  /// Chosen on the step before. It decides whether 1,5 makes sense.
  String _unit = 'PCS';

  @override
  void initState() {
    super.initState();
    final form = context.read<ProductFormBloc>().state;
    _isEditing = form.isEditing;
    _unit = form.productData['unit'] as String? ?? 'PCS';
    String shown(String key) {
      final value = form.productData[key] as num?;
      return value == null ? '' : formatQuantity(value);
    }

    _quantityController.text = shown('quantity');
    _minQuantityController.text = shown('minQuantity');
    _selectedSupplierId = form.productData['supplierId'] as String?;
  }

  String get _storeId {
    final state = context.read<StoreBloc>().state;
    return state is StoreLoaded ? state.selectedStore?.id ?? '' : '';
  }

  @override
  void dispose() {
    _quantityController.dispose();
    _minQuantityController.dispose();
    super.dispose();
  }

  void _save({double? otherwise}) {
    context.read<ProductFormBloc>().add(ProductFormSaveStep(
      step: 2,
      data: {
        'quantity':
            tryParseQuantity(_quantityController.text, _unit) ?? otherwise,
        'minQuantity':
            tryParseQuantity(_minQuantityController.text, _unit) ?? otherwise,
        'supplierId': _selectedSupplierId,
      },
    ));
  }

  void _submit() {
    if (_formKey.currentState?.validate() ?? false) {
      _save(otherwise: 0);

      context.read<ProductFormBloc>().add(ProductFormSubmit(storeId: _storeId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return PopScope(
      // Going back to fix the name must not cost the stock.
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _save();
      },
      child: Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? l10n.editProduct : l10n.newProductTitle),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: BlocListener<ProductFormBloc, ProductFormState>(
        listener: (context, state) {
          if (state.isSuccess) {
            if (state.isPhotoMissing) {
              AppSnackbar.info(context, l10n.addProductSavedWithoutPhotoMessage);
            } else {
              AppSnackbar.success(
                context,
                state.isPending
                    ? l10n.addProductSavedSyncingMessage
                    : l10n.addProductSavedMessage,
              );
            }
            context.read<ProductFormBloc>().add(ProductFormReset());
            // Trigger an explicit reload of the product list so the new
            // item appears immediately instead of leaving the user staring
            // at a stale cache with "1 операция в очереди" (FD-P1-003).
            final storeState = context.read<StoreBloc>().state;
            if (storeState is StoreLoaded &&
                storeState.selectedStore != null) {
              context.read<ProductListBloc>().add(
                    ProductListLoadRequested(
                      storeId: storeState.selectedStore!.id,
                    ),
                  );
            }
            context.go('/home');
          }
          if (state.error != null) {
            AppSnackbar.error(
              context,
              state.error!.resolve(l10n),
            );
          }
        },
        child: SafeArea(
        child: Column(
          children: [
            // Step indicator
            Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppConstants.spacingLg, vertical: AppConstants.spacingMd),
              child: Row(
                children: [
                  _StepDot(
                      index: 1,
                      label: l10n.addProductStepBasic,
                      isCompleted: true),
                  const Expanded(child: Divider()),
                  _StepDot(
                      index: 2,
                      label: l10n.addProductStepPrices,
                      isCompleted: true),
                  const Expanded(child: Divider()),
                  _StepDot(
                      index: 3, label: l10n.addProductStepStock, isActive: true),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppConstants.spacingLg),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppTextField(
                        controller: _quantityController,
                        label: _isEditing
                            ? l10n.quantity
                            : l10n.addProductInitialQuantityLabel,
                        hint: '0',
                        prefixIcon: Icons.inventory_outlined,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        inputFormatters: [
                          quantityInputFormatter,
                        ],
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) {
                            return l10n.addProductQuantityRequiredError;
                          }
                          return quantityError(v, _unit, l10n);
                        },
                      ),
                      const SizedBox(height: 16),
                      AppTextField(
                        controller: _minQuantityController,
                        validator: (v) => v == null || v.trim().isEmpty
                            ? null
                            : quantityError(v, _unit, l10n),
                        label: l10n.addProductMinStockLabel,
                        hint: '0',
                        prefixIcon: Icons.warning_amber_outlined,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        inputFormatters: [
                          quantityInputFormatter,
                        ],
                      ),
                      const SizedBox(height: 16),
                      SupplierDropdown(
                        storeId: _storeId,
                        selectedId: _selectedSupplierId,
                        onChanged: (supplier) =>
                            setState(() => _selectedSupplierId = supplier?.id),
                      ),
                      const SizedBox(height: 24),
                      Text(l10n.addProductPhotoSectionLabel,
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 12),
                      ProductPhotoPicker(
                        height: 160,
                        color: context.bg,
                        placeholder: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.add_a_photo_outlined,
                                size: 40, color: AppColors.disabled),
                            const SizedBox(height: 8),
                            Text(l10n.addProductTapToUploadHint,
                                style: TextStyle(
                                    color: context.textSecondary)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppConstants.spacingLg),
              child: Row(
                children: [
                  Expanded(
                    child: AppButton(
                      text: l10n.back,
                      type: AppButtonType.outlined,
                      onPressed: () => context.pop(),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: BlocBuilder<ProductFormBloc, ProductFormState>(
                      builder: (context, state) {
                        return AppButton(
                          text: _isEditing ? l10n.save : l10n.addProduct,
                          icon: Icons.check,
                          onPressed: _submit,
                          isLoading: state.isSubmitting,
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
    ),
    );
  }
}

class _StepDot extends StatelessWidget {
  final int index;
  final String label;
  final bool isActive;
  final bool isCompleted;

  const _StepDot({
    required this.index,
    required this.label,
    this.isActive = false,
    this.isCompleted = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = isActive
        ? context.primary
        : isCompleted
            ? context.success
            : context.border;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: isCompleted
                ? Icon(Icons.check, size: 18, color: context.onSuccess)
                : Text(
                    '$index',
                    style: TextStyle(
                      color: isActive ? context.onPrimary : context.textSecondary,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: isActive ? context.primary : context.textSecondary,
            fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
      ],
    );
  }
}
