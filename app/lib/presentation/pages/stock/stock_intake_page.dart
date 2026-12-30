import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/whole_number.dart';
import '../../widgets/common/barcode_scanner_sheet.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/constants/enums.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/photo_url.dart';
import '../../../domain/entities/product.dart';
import '../../../domain/entities/supplier.dart';
import '../../blocs/product/product_list_bloc.dart';
import '../../blocs/product/product_list_event.dart';
import '../../blocs/product/product_list_state.dart';
import '../../blocs/stock/stock_intake_bloc.dart';
import '../../blocs/stock/stock_intake_event.dart';
import '../../blocs/stock/stock_intake_state.dart';
import '../../blocs/store/store_bloc.dart';
import '../../blocs/store/store_state.dart';
import '../../l10n/app_message_l10n.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_snackbar.dart';
import '../../widgets/common/app_search_bar.dart';
import '../../widgets/common/list_end.dart';
import '../../widgets/supplier/supplier_dropdown.dart';
import 'package:dukonpro/l10n/app_localizations.dart';

class StockIntakePage extends StatefulWidget {
  final Product? product;

  /// Who the goods come from, when the page is opened from their card.
  final Supplier? supplier;

  const StockIntakePage({super.key, this.product, this.supplier});

  @override
  State<StockIntakePage> createState() => _StockIntakePageState();
}

class _StockIntakePageState extends State<StockIntakePage> {
  final _searchController = TextEditingController();
  final _quantityController = TextEditingController();
  final _unitCostController = TextEditingController();
  bool _isSearching = false;
  bool _isQuantityFractional = false;

  @override
  void initState() {
    super.initState();
    // One that was left halfway would open instead of the search.
    final intake = context.read<StockIntakeBloc>()..add(StockIntakeReset());
    if (widget.supplier != null) {
      intake.add(StockIntakeSelectSupplier(widget.supplier));
    }

    final preselectedProduct = widget.product;
    if (preselectedProduct != null) {
      intake.add(StockIntakeSelectProduct(preselectedProduct));
      _unitCostController.text = preselectedProduct.costPrice?.toString() ?? '';
    } else {
      // To search in. Otherwise the catalogue behind keeps its own list.
      _loadProducts();
    }
  }

  void _loadProducts() {
    final storeState = context.read<StoreBloc>().state;
    if (storeState is StoreLoaded && storeState.selectedStore != null) {
      final storeId = storeState.selectedStore!.id;
      context.read<ProductListBloc>().add(ProductListLoadRequested(storeId: storeId));
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _quantityController.dispose();
    _unitCostController.dispose();
    super.dispose();
  }

  String? _getStoreId() {
    final storeState = context.read<StoreBloc>().state;
    if (storeState is StoreLoaded && storeState.selectedStore != null) {
      return storeState.selectedStore!.id;
    }
    return null;
  }

  Currency _getCurrency() {
    final storeState = context.read<StoreBloc>().state;
    if (storeState is StoreLoaded && storeState.selectedStore != null) {
      return Currency.values.firstWhere(
        (c) => c.name == storeState.selectedStore!.currency,
        orElse: () => Currency.tjs,
      );
    }
    return Currency.tjs;
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<StockIntakeBloc, StockIntakeState>(
      listener: (context, state) {
        if (state.isSuccess) {
          AppSnackbar.success(context, AppLocalizations.of(context)!.snackIntakeSuccess);
          final received = state.selectedProduct;
          if (received != null) {
            context.read<ProductListBloc>().add(ProductListItemChanged(received));
          }
          context.read<StockIntakeBloc>().add(StockIntakeReset());
          Navigator.of(context).pop(received);
        }

        if (state.error != null) {
          AppSnackbar.error(
              context, state.error!.resolve(AppLocalizations.of(context)!));
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(AppLocalizations.of(context)!.stockIntake),
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(AppConstants.spacingMd),
              child: AppSearchBar(
                controller: _searchController,
                hint: AppLocalizations.of(context)!.stockIntakeSearchHint,
                onChanged: (query) {
                  setState(() => _isSearching = query.isNotEmpty);
                  context.read<ProductListBloc>().add(ProductListSearchChanged(query));
                },
                onScanTap: () {
                  BarcodeScannerSheet.show(
                    context,
                    onScanned: (barcode) {
                      context.read<ProductListBloc>().add(ProductListSearchChanged(barcode, immediate: true));
                    },
                  );
                },
              ),
            ),
            Expanded(
              child: BlocBuilder<StockIntakeBloc, StockIntakeState>(
                builder: (context, state) {
                  if (state.selectedProduct != null) {
                    return _buildIntakeForm(state);
                  }

                  if (_isSearching) {
                    return _buildProductSearchResults();
                  }

                  return _buildEmptyState();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.inventory, size: 64, color: AppColors.disabled),
          const SizedBox(height: 16),
          Text(
            AppLocalizations.of(context)!.stockIntakeEmptyState,
            style: TextStyle(color: context.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildProductSearchResults() {
    return BlocBuilder<ProductListBloc, ProductListState>(
      builder: (context, state) {
        if (state is ProductListLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        if (state is ProductListError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, size: 64, color: AppColors.error),
                const SizedBox(height: 16),
                Text(
                  state.message.resolve(AppLocalizations.of(context)!),
                  style: TextStyle(color: context.textSecondary),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          );
        }

        if (state is ProductListLoaded) {
          if (state.products.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.search_off, size: 64, color: AppColors.disabled),
                  const SizedBox(height: 16),
                  Text(
                    AppLocalizations.of(context)!.noProductsFound,
                    style: TextStyle(color: context.textSecondary),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: AppConstants.spacingMd),
            itemCount: state.products.length + 1,
            itemBuilder: (context, index) {
              if (index == state.products.length) {
                return ListEnd(
                  hasMore: state.hasMore,
                  loadMoreFailed: state.loadMoreFailed,
                  currentPage: state.currentPage,
                  onLoadMore: () =>
                      context.read<ProductListBloc>().add(ProductListLoadMore()),
                );
              }
              final product = state.products[index];
              return _buildProductItem(product);
            },
          );
        }

        return const SizedBox.shrink();
      },
    );
  }

  Widget _buildProductItem(Product product) {
    final currency = _getCurrency();

    return Card(
      margin: const EdgeInsets.only(bottom: AppConstants.spacingMd),
      child: ListTile(
        leading: product.imageUrl != null
            ? ClipRRect(
                borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                child: Image.network(
                  photoUrl(product.imageUrl!),
                  width: 48,
                  height: 48,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      width: 48,
                      height: 48,
                      color: context.bg,
                      child: const Icon(Icons.inventory_2, color: AppColors.disabled),
                    );
                  },
                ),
              )
            : Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: context.bg,
                  borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                ),
                child: const Icon(Icons.inventory_2, color: AppColors.disabled),
              ),
        title: Text(
          product.name,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(Formatters.price(product.sellPrice, currency: currency)),
            Text(
              AppLocalizations.of(context)!.stockIntakeRemainingLine(
                product.quantity.toString(),
                _getUnitDisplayName(product.unit),
              ),
              style: TextStyle(
                fontSize: 12,
                color: product.isLowStock ? AppColors.warning : context.textSecondary,
              ),
            ),
          ],
        ),
        onTap: () {
          setState(() {
            _isSearching = false;
            _isQuantityFractional = false;
            _searchController.clear();
          });
          context.read<StockIntakeBloc>().add(StockIntakeSelectProduct(product));
          _quantityController.clear();
          _unitCostController.text = product.costPrice?.toString() ?? '';
        },
      ),
    );
  }

  Widget _buildIntakeForm(StockIntakeState state) {
    final product = state.selectedProduct!;
    final currency = _getCurrency();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppConstants.spacingMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppConstants.spacingMd),
              child: Row(
                children: [
                  if (product.imageUrl != null)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                      child: Image.network(
                        photoUrl(product.imageUrl!),
                        width: 64,
                        height: 64,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            width: 64,
                            height: 64,
                            color: context.bg,
                            child: const Icon(Icons.inventory_2, size: 32, color: AppColors.disabled),
                          );
                        },
                      ),
                    )
                  else
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: context.bg,
                        borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                      ),
                      child: const Icon(Icons.inventory_2, size: 32, color: AppColors.disabled),
                    ),
                  const SizedBox(width: AppConstants.spacingMd),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          product.name,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          AppLocalizations.of(context)!.stockIntakePriceLine(
                            Formatters.price(product.sellPrice, currency: currency),
                          ),
                          style: TextStyle(color: context.textSecondary),
                        ),
                        Text(
                          AppLocalizations.of(context)!.stockIntakeRemainingLine(
                            product.quantity.toString(),
                            _getUnitDisplayName(product.unit),
                          ),
                          style: TextStyle(color: context.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    tooltip: AppLocalizations.of(context)!.close,
                    onPressed: () {
                      // The search needs the list that was not loaded above.
                      _loadProducts();
                      context.read<StockIntakeBloc>().add(StockIntakeReset());
                      _quantityController.clear();
                      _unitCostController.clear();
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppConstants.spacingLg),
          Text(
            AppLocalizations.of(context)!.quantity,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppConstants.spacingSm),
          TextField(
            controller: _quantityController,
            keyboardType: TextInputType.number,
            inputFormatters: [quantityInputFormatter],
            decoration: InputDecoration(
              errorText: _isQuantityFractional
                  ? AppLocalizations.of(context)!.wholeNumberOnlyError
                  : null,
              hintText: AppLocalizations.of(context)!.enterQuantityHint,
              suffixText: _getUnitDisplayName(product.unit),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppConstants.radiusMd),
              ),
              filled: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
            ),
            onChanged: (value) {
              final quantity = tryParseWholeNumber(value) ?? 0;
              setState(() => _isQuantityFractional = value.trim().isNotEmpty &&
                  tryParseWholeNumber(value) == null);
              context.read<StockIntakeBloc>().add(StockIntakeSetQuantity(quantity));
            },
          ),
          const SizedBox(height: AppConstants.spacingMd),
          Text(
            AppLocalizations.of(context)!.stockIntakeCostPerUnitLabel,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppConstants.spacingSm),
          TextField(
            controller: _unitCostController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d+[.,]?\d{0,2}')),
            ],
            decoration: InputDecoration(
              hintText: AppLocalizations.of(context)!.enterCostPriceHint,
              suffixText: currency.symbol,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppConstants.radiusMd),
              ),
              filled: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
            ),
            onChanged: (value) {
              final unitCost = tryParseAmount(value) ?? 0.0;
              context.read<StockIntakeBloc>().add(StockIntakeSetUnitCost(unitCost));
            },
          ),
          const SizedBox(height: AppConstants.spacingMd),
          SupplierDropdown(
            storeId: _getStoreId() ?? '',
            selectedId: state.supplier?.id,
            selected: state.supplier,
            onChanged: (supplier) => context
                .read<StockIntakeBloc>()
                .add(StockIntakeSelectSupplier(supplier)),
          ),
          const SizedBox(height: AppConstants.spacingLg),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppConstants.spacingMd),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppConstants.radiusMd),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppLocalizations.of(context)!.stockIntakeTotalCostLabel,
                  style: TextStyle(
                    fontSize: 14,
                    color: context.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  Formatters.price(state.totalCost, currency: currency),
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppConstants.spacingXl),
          AppButton(
            text: AppLocalizations.of(context)!.save,
            onPressed: state.canSubmit && !state.isSubmitting
                ? () {
                    final storeId = _getStoreId();
                    if (storeId != null) {
                      context.read<StockIntakeBloc>().add(StockIntakeSubmit(storeId: storeId));
                    }
                  }
                : null,
            isLoading: state.isSubmitting,
          ),
        ],
      ),
    );
  }

  String _getUnitDisplayName(String unit) {
    try {
      final productUnit = ProductUnit.values.firstWhere(
        (u) => u.name.toUpperCase() == unit.toUpperCase(),
        orElse: () => ProductUnit.pcs,
      );
      return productUnit.displayName(AppLocalizations.of(context)!);
    } catch (e) {
      return unit;
    }
  }
}
