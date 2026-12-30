import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:dukonpro/l10n/app_localizations.dart';
import '../../../core/utils/money.dart';
import '../../widgets/common/barcode_scanner_sheet.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/constants/enums.dart';
import '../../../core/router/route_names.dart';
import '../../../core/theme/app_shadows.dart';
import '../../../core/utils/photo_url.dart';
import '../../widgets/common/app_chip.dart';
import '../../widgets/common/app_empty_state.dart';
import '../../widgets/common/app_error_widget.dart';
import '../../widgets/common/list_end.dart';
import '../../widgets/common/reload_on_reconnect.dart';
import '../../../domain/entities/category.dart';
import '../../../domain/entities/product.dart';
import '../../blocs/category/category_bloc.dart';
import '../../blocs/category/category_event.dart';
import '../../blocs/category/category_state.dart';
import '../../blocs/product/product_list_bloc.dart';
import '../../blocs/product/product_list_event.dart';
import '../../blocs/product/product_list_state.dart';
import '../../blocs/store/store_bloc.dart';
import '../../blocs/store/store_permissions.dart';
import '../../blocs/store/store_state.dart';
import '../../l10n/app_message_l10n.dart';

// Spec 2026-05-11-finance-nav-fixes-design.md, BUG #26 (Q2=B): the new
// `attention` value is the union of `lowStock + outOfStock`. The
// "Остатки на складе" tile on the dashboard pre-selects this filter so
// the merchant lands on what needs to be replenished.
enum _StockFilter { all, inStock, lowStock, outOfStock, attention }

class ProductListPage extends StatefulWidget {
  // Spec 2026-05-11-finance-nav-fixes-design.md, BUG #26: the dashboard
  // tile "Остатки на складе" passes `initialFilter: 'attention'` so we
  // open with the new chip pre-selected. Direct navigation via the
  // bottom-nav passes nothing and we default to `all` (no behaviour
  // change for the existing flow).
  final String? initialFilter;

  /// Whether this tab is the one on screen.
  final bool isActive;
  const ProductListPage({super.key, this.initialFilter, this.isActive = true});

  @override
  State<ProductListPage> createState() => _ProductListPageState();
}

class _ProductListPageState extends State<ProductListPage>
    with ReloadOnReconnect {
  final _searchController = TextEditingController();
  late _StockFilter _stockFilter;
  Category? _category;

  @override
  void initState() {
    super.initState();
    _stockFilter = widget.initialFilter == 'attention'
        ? _StockFilter.attention
        : _StockFilter.all;
    _loadData();
  }

  @override
  void onReconnected() => _loadData();

  @override
  void didUpdateWidget(covariant ProductListPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    // BUG #26 follow-up (final click test): when this page lives
    // inside an IndexedStack (HomePage's pages list), initState only
    // fires once for the whole session. Tapping the dashboard
    // "Остатки на складе" tile changes widget.initialFilter to
    // 'attention' on a subsequent build — but without this
    // didUpdateWidget hook, the existing _stockFilter value sticks
    // and the user never sees the preset chip applied.
    if (widget.initialFilter != oldWidget.initialFilter &&
        widget.initialFilter == 'attention') {
      _selectStock(_StockFilter.attention);
    } else if (widget.isActive &&
        !oldWidget.isActive &&
        !_isOwnList(context.read<ProductListBloc>().state)) {
      _loadProducts();
    }
  }

  String? get _stock => switch (_stockFilter) {
        _StockFilter.all => null,
        _StockFilter.inStock => 'in',
        _StockFilter.lowStock => 'low',
        _StockFilter.outOfStock => 'out',
        // Union of lowStock + outOfStock — anything that needs replenishment.
        _StockFilter.attention => 'attention',
      };

  void _loadData() {
    final storeState = context.read<StoreBloc>().state;
    if (storeState is StoreLoaded && storeState.selectedStore != null) {
      final storeId = storeState.selectedStore!.id;
      context.read<CategoryBloc>().add(CategoryLoadRequested(storeId));
      _loadProducts();
    }
  }

  void _loadProducts() {
    final storeState = context.read<StoreBloc>().state;
    if (storeState is StoreLoaded && storeState.selectedStore != null) {
      final search = _searchController.text.trim();
      context.read<ProductListBloc>().add(ProductListLoadRequested(
            storeId: storeState.selectedStore!.id,
            search: search.isEmpty ? null : search,
            categoryId: _category?.id,
            stock: _stock,
          ));
    }
  }

  void _selectCategory(Category? category) {
    setState(() => _category = category);
    _loadProducts();
  }

  Future<void> _showFilters() async {
    final l10n = AppLocalizations.of(context)!;
    final categoryBloc = context.read<CategoryBloc>();
    final chosen = await showModalBottomSheet<({Category? category})>(
      context: context,
      isScrollControlled: true,
      builder: (sheet) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(sheet).size.height * 0.7,
          ),
          child: BlocBuilder<CategoryBloc, CategoryState>(
            bloc: categoryBloc,
            builder: (_, state) => ListView(
              shrinkWrap: true,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Text(
                    l10n.category,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w600),
                  ),
                ),
                for (final category in <Category?>[
                  null,
                  if (state is CategoryLoaded) ...state.categories,
                ])
                  ListTile(
                    title: Text(category?.name ?? l10n.all),
                    selected: category?.id == _category?.id,
                    trailing: category?.id == _category?.id
                        ? const Icon(Icons.check)
                        : null,
                    onTap: () =>
                        Navigator.pop(sheet, (category: category)),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    if (chosen != null && mounted) _selectCategory(chosen.category);
  }

  Future<void> _import() async {
    final storeState = context.read<StoreBloc>().state;
    await context.push(
      '/products/import',
      extra: storeState is StoreLoaded ? storeState.selectedStore?.id ?? '' : '',
    );
    // It adds categories as well as products.
    if (mounted) _loadData();
  }

  void _selectStock(_StockFilter filter) {
    setState(() => _stockFilter = filter);
    _loadProducts();
  }

  /// The till and stock intake search through the same bloc, so what it holds
  /// may be their results.
  bool _isOwnList(ProductListState state) =>
      state is! ProductListLoaded ||
      (state.stock == _stock &&
          state.categoryId == _category?.id &&
          (state.search ?? '').trim() == _searchController.text.trim());

  String _formatPrice(double value) {
    return '${formatMoney(value)} TJS';
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    // HomePage holds the five bottom-nav tabs in an IndexedStack, so this
    // page is built once and kept alive for the whole session — `initState`
    // never runs again. After a store switch (the switcher lives in the
    // dashboard header) nothing would dispatch a load, and the list would
    // sit on the freshly recreated, therefore empty, bloc's initial state.
    // This listener re-runs the normal load path instead. It also covers the
    // cold-start case where StoreBloc only resolves a selected store after
    // `initState` has already run.
    //
    // `listenWhen` is load-bearing: StoreBloc also emits when the store
    // *list* reloads with the selection unchanged, and without the guard
    // every such emission would trigger a redundant refetch.
    return BlocListener<StoreBloc, StoreState>(
      listenWhen: (prev, curr) =>
          (prev is StoreLoaded ? prev.selectedStore?.id : null) !=
          (curr is StoreLoaded ? curr.selectedStore?.id : null),
      listener: (context, state) {
        // A category belongs to one shop.
        setState(() => _category = null);
        if (state is StoreLoaded && state.selectedStore != null) {
          // Deferred to the end of the frame on purpose. The store-scoped
          // BlocProviders in app.dart are keyed by store id, so ProductList/
          // CategoryBloc are only replaced during the frame this very
          // emission schedules. Dispatching synchronously here would reach
          // the *outgoing* blocs and the response would land in instances
          // about to be discarded — the list would then sit on the new
          // bloc's empty initial state, even though the request succeeded.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _loadData();
          });
        }
      },
      child: Scaffold(
        backgroundColor: context.bg,
        body: SafeArea(
          child: Column(
            children: [
              // Header: "Товары" + "..." + "+"
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 4, 0),
              child: Row(
                children: [
                  Text(l10n.products,
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                  const Spacer(),
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert),
                    onSelected: (value) {
                      if (value == 'categories') {
                        context.push('/categories');
                      } else if (value == 'import') {
                        _import();
                      }
                    },
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        value: 'categories',
                        child: Text(l10n.categories),
                      ),
                      PopupMenuItem(
                        value: 'import',
                        child: Text(l10n.importFromExcel),
                      ),
                    ],
                  ),
                  IconButton(
                    tooltip: l10n.addProduct,
                    icon: const Icon(Icons.add, color: AppColors.primary),
                    onPressed: () => context.push('/products/add'),
                  ),
                ],
              ),
            ),

            // Search bar
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Container(
                decoration: BoxDecoration(
                  color: context.surface,
                  borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                  boxShadow: context.elevationSm,
                ),
                child: TextField(
                  controller: _searchController,
                  onChanged: (query) {
                    context.read<ProductListBloc>().add(ProductListSearchChanged(query, stock: _stock, categoryId: _category?.id));
                  },
                  decoration: InputDecoration(
                    hintText: l10n.productSearchHint,
                    hintStyle: TextStyle(color: context.textSecondary, fontSize: 14),
                    prefixIcon: Icon(Icons.search, color: context.textSecondary),
                    suffixIcon: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: l10n.scanBarcode,
                          icon: Icon(Icons.qr_code_scanner, color: context.textSecondary),
                          onPressed: () {
                            BarcodeScannerSheet.show(
                              context,
                              onScanned: (barcode) {
                                _searchController.text = barcode;
                                context.read<ProductListBloc>().add(ProductListSearchChanged(barcode, immediate: true, stock: _stock, categoryId: _category?.id));
                              },
                            );
                          },
                        ),
                        IconButton(
                          tooltip: l10n.a11yFilters,
                          icon: Icon(Icons.tune, color: _category != null ? context.primary : context.textSecondary),
                          onPressed: _showFilters,
                        ),
                      ],
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  ),
                ),
              ),
            ),

            // Stock filter chips
            Padding(
              padding: const EdgeInsets.fromLTRB(0, 12, 0, 8),
              child: SizedBox(
                height: 36,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    if (_category case final category?) ...[
                      InputChip(
                        label: Text(category.name),
                        onPressed: () => _selectCategory(null),
                        onDeleted: () => _selectCategory(null),
                      ),
                      const SizedBox(width: 8),
                    ],
                    AppChip(
                      label: l10n.all,
                      isSelected: _stockFilter == _StockFilter.all,
                      onTap: () => _selectStock(_StockFilter.all),
                    ),
                    const SizedBox(width: 8),
                    AppChip(
                      label: l10n.inStock,
                      isSelected: _stockFilter == _StockFilter.inStock,
                      onTap: () => _selectStock(_StockFilter.inStock),
                    ),
                    const SizedBox(width: 8),
                    AppChip(
                      label: l10n.productFilterLowStock,
                      isSelected: _stockFilter == _StockFilter.lowStock,
                      onTap: () => _selectStock(_StockFilter.lowStock),
                    ),
                    const SizedBox(width: 8),
                    AppChip(
                      label: l10n.outOfStock,
                      isSelected: _stockFilter == _StockFilter.outOfStock,
                      onTap: () => _selectStock(_StockFilter.outOfStock),
                    ),
                    const SizedBox(width: 8),
                    AppChip(
                      label: l10n.productFilterAttention,
                      isSelected: _stockFilter == _StockFilter.attention,
                      onTap: () => _selectStock(_StockFilter.attention),
                    ),
                  ],
                ),
              ),
            ),

            // Product list
            Expanded(
              child: BlocBuilder<ProductListBloc, ProductListState>(
                builder: (context, state) {
                  if (state is ProductListLoading) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (state is ProductListError) {
                    return AppErrorWidget(
                      message: state.message.resolve(l10n),
                      onRetry: _loadData,
                    );
                  }
                  if (state is ProductListLoaded) {
                    final products = state.products;
                    if (products.isEmpty) {
                      final isEmptyOverall = state.isWholeCatalogue;
                      return RefreshIndicator(
                        onRefresh: () async => _loadData(),
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: [
                            SizedBox(
                              height: MediaQuery.of(context).size.height * 0.6,
                              child: AppEmptyState(
                                icon: Icons.inventory_2_outlined,
                                title: isEmptyOverall ? l10n.noProducts : l10n.productsEmptyFilteredTitle,
                                subtitle: isEmptyOverall
                                    ? l10n.productsEmptyAddSubtitle
                                    : l10n.productsEmptyFilteredSubtitle,
                                buttonText: isEmptyOverall ? l10n.addProduct : null,
                                onButtonPressed: isEmptyOverall
                                    ? () => context.push(RouteNames.addProduct)
                                    : null,
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    // The server counts everything; without a network, the
                    // rows are all there is.
                    final totalValue = state.summary?.value ??
                        products.fold<double>(
                            0, (sum, p) => sum + p.sellPrice * p.quantity);
                    final totalCost = state.summary?.cost ??
                        products.fold<double>(0,
                            (sum, p) => sum + (p.costPrice ?? 0) * p.quantity);

                    return Column(
                      children: [
                        Expanded(
                          child: RefreshIndicator(
                            onRefresh: () async => _loadData(),
                            child: ListView.separated(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              itemCount: products.length + 1,
                              separatorBuilder: (_, _) => const SizedBox(height: 8),
                              itemBuilder: (context, index) => index < products.length
                                  ? _ProductCard(product: products[index], formatPrice: _formatPrice)
                                  : ListEnd(
                                      hasMore: state.hasMore,
                                      loadMoreFailed: state.loadMoreFailed,
                                      currentPage: state.currentPage,
                                      onLoadMore: () =>
                                          context.read<ProductListBloc>().add(ProductListLoadMore()),
                                    ),
                            ),
                          ),
                        ),
                        // Sticky footer
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          decoration: BoxDecoration(
                            color: context.surface,
                            boxShadow: context.elevationMd,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(l10n.totalAmount,
                                      style: TextStyle(fontSize: 12, color: context.textSecondary)),
                                    Text(_formatPrice(totalValue),
                                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                                  ],
                                ),
                              ),
                              if (context.canSeeCost) ...[
                              Container(width: 1, height: 32, color: context.border),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(l10n.costOfGoods,
                                      style: TextStyle(fontSize: 12, color: context.textSecondary)),
                                    Text(_formatPrice(totalCost),
                                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                                  ],
                                ),
                              ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }

}

class _ProductCard extends StatelessWidget {
  final Product product;
  final String Function(double) formatPrice;

  const _ProductCard({required this.product, required this.formatPrice});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    String unitName;
    try {
      final productUnit = ProductUnit.values.firstWhere(
        (u) => u.name.toUpperCase() == product.unit.toUpperCase(),
        orElse: () => ProductUnit.pcs,
      );
      unitName = productUnit.displayName(l10n);
    } catch (e) {
      unitName = product.unit;
    }

    Color stockColor;
    if (product.isOutOfStock) {
      stockColor = AppColors.error;
    } else if (product.isLowStock) {
      stockColor = AppColors.warning;
    } else {
      stockColor = AppColors.success;
    }

    return Semantics(
      label: l10n.a11yOpenProduct(product.name),
      button: true,
      child: GestureDetector(
      onTap: () => context.push('/products/${product.id}', extra: product),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: context.surface,
          borderRadius: BorderRadius.circular(AppConstants.radiusLg),
          boxShadow: Theme.of(context).brightness == Brightness.light ? AppShadows.sm : null,
        ),
        child: Row(
          children: [
            // Product photo 64x64
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: context.bg,
                borderRadius: BorderRadius.circular(AppConstants.radiusMd),
              ),
              clipBehavior: Clip.antiAlias,
              child: product.imageUrl != null
                  ? Image.network(
                      photoUrl(product.imageUrl!),
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) =>
                          const Center(child: Icon(Icons.image_outlined, size: 28, color: AppColors.disabled)),
                    )
                  : const Center(child: Icon(Icons.inventory_2_outlined, size: 28, color: AppColors.disabled)),
            ),
            const SizedBox(width: 12),
            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(product.name,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                  if (product.sku != null && product.sku!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(l10n.productSkuLine(product.sku!),
                      style: TextStyle(fontSize: 12, color: context.textSecondary)),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    l10n.productStockQuantityLine('${product.quantity} $unitName'),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: stockColor,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            // Prices right
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(formatPrice(product.sellPrice),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: context.textPrimary,
                  )),
                if (product.costPrice != null) ...[
                  const SizedBox(height: 2),
                  Text(formatPrice(product.costPrice!),
                    style: TextStyle(fontSize: 12, color: context.textSecondary)),
                ],
              ],
            ),
          ],
        ),
      ),
    ),
    );
  }
}
