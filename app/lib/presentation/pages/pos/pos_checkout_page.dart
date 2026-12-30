import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/services/scanner_settings.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/quantity.dart';
import '../../../core/utils/quantity_l10n.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_gradients.dart';
import '../../../core/theme/app_shadows.dart';
import '../../widgets/common/glass_card.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_empty_state.dart';
import '../../../domain/entities/product.dart';
import '../../blocs/pos/cart_bloc.dart';
import '../../blocs/pos/cart_event.dart';
import '../../blocs/pos/cart_state.dart';
import '../../blocs/pos/checkout_bloc.dart';
import '../../blocs/pos/checkout_event.dart';
import '../../blocs/pos/checkout_state.dart';
import '../../blocs/product/product_list_bloc.dart';
import '../../blocs/product/product_list_event.dart';
import '../../blocs/product/product_list_state.dart';
import '../../blocs/customer/customer_list_bloc.dart';
import '../../blocs/customer/customer_list_event.dart';
import '../../blocs/customer/customer_list_state.dart';
import '../../blocs/store/store_bloc.dart';
import '../../blocs/store/store_state.dart';
import '../../l10n/app_message_l10n.dart';
import '../../../core/router/route_names.dart';
import '../../../core/utils/photo_url.dart';
import '../../../domain/entities/discount.dart';
import '../../../domain/repositories/discount_repository.dart';
import '../../../injection.dart';
import '../../l10n/plural_ru.dart';
import '../../widgets/common/barcode_scanner_sheet.dart';
import '../../widgets/common/app_snackbar.dart';
import '../../widgets/common/quantity_dialog.dart';
import '../../widgets/common/list_end.dart';
import 'package:dukonpro/l10n/app_localizations.dart';

class PosCheckoutPage extends StatefulWidget {
  const PosCheckoutPage({super.key});

  @override
  State<PosCheckoutPage> createState() => _PosCheckoutPageState();
}

class _PosCheckoutPageState extends State<PosCheckoutPage> {
  final TextEditingController _searchController = TextEditingController();
  List<Product> _searchResults = [];

  /// Scanned a moment ago, to go to the cart by itself.
  String? _barcodeToAdd;
  bool _showSearchResults = false;
  String? _storeId;
  String _selectedPaymentMethod = 'CASH';

  /// The catalogue as last listed whole. The Товары tab shares the bloc, and
  /// what was searched or filtered there must not become the quick tiles.
  List<Product>? _catalogue;

  List<Product>? _catalogueFrom(ProductListState state) {
    if (state is ProductListLoaded && state.isWholeCatalogue) {
      _catalogue = state.products;
    }
    return _catalogue;
  }

  String _formatPrice(double value) => '${formatMoney(value)} TJS';

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    _loadForSelectedStore();
  }

  /// Re-reads the selected store and refreshes the product list for it.
  ///
  /// Refresh the product list every time POS is mounted. ProductListBloc
  /// is app-scoped, so without this dispatch the chip strip shows the
  /// snapshot taken at app cold-start — newly created products and stock
  /// changes don't appear until the next full restart.
  ///
  /// This also re-reads [_storeId]. The till caches the store id rather than
  /// resolving it per tap, so after a store switch a stale cache would make
  /// POS sell against the *previous* store's id.
  void _loadForSelectedStore() {
    final storeState = context.read<StoreBloc>().state;
    if (storeState is StoreLoaded && storeState.selectedStore != null) {
      _storeId = storeState.selectedStore!.id;
    }
    if (_storeId != null) {
      context
          .read<ProductListBloc>()
          .add(ProductListLoadRequested(storeId: _storeId!));
    }
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final query = _searchController.text.trim();
    if (query.isNotEmpty && _storeId != null) {
      context.read<ProductListBloc>().add(ProductListSearchChanged(query));
    } else {
      setState(() {
        _searchResults = [];
        _showSearchResults = false;
      });
    }
  }

  Future<void> _onBarcodeScanned(String barcode) async {
    final autoAdd = (await ScannerSettings.load()).autoAdd;
    if (!mounted) return;
    _barcodeToAdd = autoAdd ? barcode : null;
    _searchController.text = barcode;
    if (_storeId == null) return;
    context.read<ProductListBloc>().add(
        ProductListSearchChanged(barcode, immediate: true));
  }

  /// The product that was scanned, once the search has found it. Only with the
  /// very code, and only one: anything else is for the cashier to choose.
  Product? _scannedProduct(List<Product> found) {
    final barcode = _barcodeToAdd;
    if (barcode == null || _searchController.text != barcode) return null;
    final matching = found.where((p) => p.barcode == barcode).toList();
    return matching.length == 1 ? matching.single : null;
  }

  void _addProductToCart(Product product) {
    _barcodeToAdd = null;
    context.read<CartBloc>().add(CartItemAdded(product: product));
    _searchController.clear();
    setState(() {
      _searchResults = [];
      _showSearchResults = false;
    });
  }

  Future<void> _checkout(CartState cart) async {
    // Paid for with points is not for free.
    if (cart.total == 0 && cart.redemptionPoints == 0 && !cart.isEmpty) {
      final l10n = AppLocalizations.of(context)!;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: Text(l10n.posCheckoutFreeSaleTitle),
          content: Text(l10n.posCheckoutFreeSaleBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: Text(l10n.cancel),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: Text(l10n.confirm),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }
    _initCheckoutAndProceed(cart);
  }

  void _initCheckoutAndProceed(CartState cart) {
    context.read<CheckoutBloc>().add(CheckoutInitiated(
      items: cart.items,
      subtotal: cart.subtotal,
      discount: cart.discountAmount,
      total: cart.total,
      customerId: cart.customerId,
      customerName: cart.customerName,
      redemptionPoints: cart.redemptionPoints,
      birthdayDiscount: cart.birthdayDiscountAmount > 0,
    ));
    context.read<CheckoutBloc>().add(CheckoutPaymentMethodSelected(_selectedPaymentMethod));

    switch (_selectedPaymentMethod) {
      case 'CASH':
        context.push('/pos/cash-payment');
        break;
      case 'CARD':
        _confirmCardPayment(cart);
        break;
      case 'DEBT':
      // Part now, the rest as a debt: the same screen, with an amount to enter.
      case 'MIXED':
        context.push('/pos/credit-sale');
        break;
    }
  }

  // Cash and debt payments both route through a dedicated confirmation
  // screen (CashPaymentPage / CreditSalePage) before the sale is actually
  // submitted. Card payment had no such step and processed instantly on
  // tapping the checkout CTA — this dialog gives it the same
  // review-before-submit chance to cancel (SPEC.md #8).
  void _confirmCardPayment(CartState cart) {
    final l10n = AppLocalizations.of(context)!;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.cardPaymentConfirmTitle),
        content: Text(l10n.cardPaymentConfirmMessage(_formatPrice(cart.total))),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              final storeId = _storeId ?? '';
              context.read<CheckoutBloc>()
                ..add(CheckoutPaidAmountChanged(cart.total))
                ..add(CheckoutProcessPayment(storeId: storeId));
            },
            child: Text(l10n.confirm),
          ),
        ],
      ),
    );
  }

  void _showCustomerSelection() {
    final l10n = AppLocalizations.of(context)!;
    final storeId = _storeId;
    if (storeId == null) return;

    context.read<CustomerListBloc>().add(CustomerListLoadRequested(storeId: storeId));

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (bottomSheetContext) {
        return DraggableScrollableSheet(
          initialChildSize: 0.6,
          minChildSize: 0.3,
          maxChildSize: 0.9,
          expand: false,
          builder: (context, scrollController) {
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(l10n.selectCustomer,
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                      TextButton(
                        onPressed: () {
                          this.context.read<CartBloc>().add(const CartCustomerSelected(customerId: null));
                          Navigator.pop(bottomSheetContext);
                        },
                        child: Text(l10n.noCustomer),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: BlocBuilder<CustomerListBloc, CustomerListState>(
                    builder: (context, state) {
                      if (state is CustomerListLoading) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (state is CustomerListLoaded) {
                        if (state.customers.isEmpty) {
                          return Center(
                            child: Text(l10n.noCustomers, style: TextStyle(color: context.textSecondary)),
                          );
                        }
                        return ListView.separated(
                          controller: scrollController,
                          itemCount: state.customers.length + 1,
                          separatorBuilder: (_, _) => const Divider(height: 1),
                          itemBuilder: (context, index) {
                            if (index == state.customers.length) {
                              return ListEnd(
                                hasMore: state.hasMore,
                                loadMoreFailed: state.loadMoreFailed,
                                currentPage: state.currentPage,
                                onLoadMore: () =>
                                    context.read<CustomerListBloc>().add(CustomerListLoadMore()),
                              );
                            }
                            final customer = state.customers[index];
                            return ListTile(
                              leading: CircleAvatar(
                                backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                                child: Text(
                                  customer.name.isNotEmpty ? customer.name[0].toUpperCase() : '?',
                                  style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600),
                                ),
                              ),
                              title: Text(customer.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                              subtitle: customer.phone != null ? Text(customer.phone!, maxLines: 1, overflow: TextOverflow.ellipsis) : null,
                              onTap: () {
                                this.context.read<CartBloc>().add(CartCustomerSelected(
                                  customerId: customer.id,
                                  customerName: customer.name,
                                  storeId: _storeId,
                                ));
                                Navigator.pop(bottomSheetContext);
                              },
                            );
                          },
                        );
                      }
                      return const SizedBox.shrink();
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final storeState = context.watch<StoreBloc>().state;
    final storeName = storeState is StoreLoaded && storeState.selectedStore != null
        ? storeState.selectedStore!.name
        : l10n.dashboardStoreFallback;

    if (storeState is StoreLoaded && storeState.selectedStore != null) {
      _storeId = storeState.selectedStore!.id;
    }

    // HomePage holds the five bottom-nav tabs in an IndexedStack, so this
    // page is built once and kept alive for the whole session — `initState`
    // never runs again. After a store switch (the switcher lives in the
    // dashboard header) nothing would dispatch a load: the quick-product
    // strip would sit on the freshly recreated, therefore empty,
    // ProductListBloc, and the cached `_storeId` would still point at the
    // previous store. `_loadForSelectedStore` fixes both. The cart itself
    // needs no handling — CartBloc is store-scoped and is recreated empty.
    //
    // `listenWhen` is load-bearing: StoreBloc also emits when the store
    // *list* reloads with the selection unchanged, and without the guard
    // every such emission would trigger a redundant refetch.
    return MultiBlocListener(
      listeners: [
        BlocListener<StoreBloc, StoreState>(
          listenWhen: (prev, curr) =>
              (prev is StoreLoaded ? prev.selectedStore?.id : null) !=
              (curr is StoreLoaded ? curr.selectedStore?.id : null),
          listener: (context, state) {
            if (state is StoreLoaded && state.selectedStore != null) {
              // Drop any in-flight search: those hits belong to the old
              // store and tapping one would add a foreign product to the
              // till.
              _searchController.clear();
              _catalogue = null;
              // Deferred to the end of the frame on purpose. The store-scoped
              // BlocProviders in app.dart are keyed by store id, so
              // ProductListBloc is only replaced during the frame this very
              // emission schedules. Dispatching synchronously here would
              // reach the *outgoing* bloc and the response would land in an
              // instance about to be discarded — the quick-product strip
              // would stay empty even though the request succeeded.
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) _loadForSelectedStore();
              });
            }
          },
        ),
        BlocListener<CheckoutBloc, CheckoutState>(
          listener: (context, state) {
            if (state.saleResult != null) {
              context.go('/pos/success', extra: {'sale': state.saleResult});
            }
            if (state.error != null) {
              AppSnackbar.error(context, state.error!.resolve(l10n));
            }
          },
        ),
      ],
      child: Scaffold(
        backgroundColor: context.bg,
        body: SafeArea(
          child: Column(
            children: [
              // Header: "Касса" + store name + person icon
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
                child: Row(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.pos,
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                        Text(storeName,
                          style: TextStyle(fontSize: 13, color: context.textSecondary)),
                      ],
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: BlocSelector<CartBloc, CartState, String?>(
                        selector: (cart) => cart.customerName,
                        builder: (context, name) => Text(name ?? '',
                          textAlign: TextAlign.end,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      ),
                    ),
                    IconButton(
                      tooltip: l10n.a11ySelectClient,
                      icon: const Icon(Icons.person_outline),
                      onPressed: _showCustomerSelection,
                    ),
                  ],
                ),
              ),

              // Search bar wrapped in GlassCard
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: GlassCard(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        radius: AppConstants.radiusLg,
                        child: TextField(
                          controller: _searchController,
                          decoration: InputDecoration(
                            hintText: l10n.posCheckoutSearchHint,
                            hintStyle: TextStyle(color: context.textSecondary, fontSize: 14),
                            prefixIcon: Icon(Icons.search, color: context.textSecondary),
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        gradient: AppGradients.primary,
                        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                        boxShadow: AppShadows.md,
                      ),
                      child: IconButton(
                        tooltip: l10n.scanBarcode,
                        icon: Icon(Icons.qr_code_scanner, color: context.onPrimary),
                        onPressed: () {
                          BarcodeScannerSheet.show(
                            context,
                            onScanned: _onBarcodeScanned,
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),

              // Search results overlay
              BlocListener<ProductListBloc, ProductListState>(
                listener: (context, state) {
                  _catalogueFrom(state);
                  if (state is ProductListLoaded && _searchController.text.trim().isNotEmpty) {
                    final scanned = _scannedProduct(state.products);
                    if (scanned != null) return _addProductToCart(scanned);
                    setState(() {
                      _searchResults = state.products;
                      _showSearchResults = state.products.isNotEmpty;
                    });
                  }
                },
                child: _showSearchResults ? _buildSearchResults(l10n) : const SizedBox.shrink(),
              ),

              // Quick products horizontal scroll. Height bumped from 72→84
              // because at the default text-scale + Material 1.5 line-height
              // a 2-line name + price + 2x8 padding overflows by 2px.
              Padding(
                padding: const EdgeInsets.fromLTRB(0, 12, 0, 4),
                child: SizedBox(
                  height: 84,
                  child: BlocBuilder<ProductListBloc, ProductListState>(
                    builder: (context, state) {
                      final quickProducts =
                          _catalogueFrom(state)?.take(8).toList() ?? const [];
                      if (quickProducts.isNotEmpty) {
                        return ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: quickProducts.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 8),
                          itemBuilder: (context, index) {
                            final p = quickProducts[index];
                            return Semantics(
                              label: l10n.addProduct,
                              button: true,
                              child: GestureDetector(
                                onTap: () => _addProductToCart(p),
                                child: Container(
                                  width: 80,
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: context.surface,
                                    borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                                    boxShadow: AppShadows.sm,
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(p.name,
                                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        textAlign: TextAlign.center),
                                      const SizedBox(height: 2),
                                      // Same formatter as everywhere else, so
                                      // this card does not show a bare "350"
                                      // next to the "350 TJS" the cart, the
                                      // product list and the CTA all show.
                                      // FittedBox because the card is a fixed
                                      // 80 wide: a five-figure price plus the
                                      // currency does not fit at 13, and
                                      // shrinking it is better than clipping
                                      // the digits off a price.
                                      FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(_formatPrice(p.sellPrice),
                                          maxLines: 1,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.primary,
                                          )),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        );
                      }
                      return const SizedBox.shrink();
                    },
                  ),
                ),
              ),

              // Cart content
              Expanded(
                child: BlocBuilder<CartBloc, CartState>(
                  builder: (context, cartState) {
                    if (cartState.isEmpty) {
                      // Which advice is true depends on whether the store has
                      // anything to sell. "Найдите товар через поиск или
                      // выберите из списка выше" points at a strip that is
                      // empty on a brand-new store, so the one screen a new
                      // merchant lands on told them to use something that is
                      // not there. Reuses the product-catalogue empty-state
                      // strings rather than minting till-specific ones.
                      final hasNoProducts = _catalogueFrom(
                              context.watch<ProductListBloc>().state)
                          ?.isEmpty ??
                          false;
                      if (hasNoProducts) {
                        return AppEmptyState(
                          icon: Icons.inventory_2_outlined,
                          title: l10n.emptyProductsTitle,
                          subtitle: l10n.productsEmptyAddSubtitle,
                          buttonText: l10n.addProduct,
                          onButtonPressed: () => context.push(RouteNames.addProduct),
                        );
                      }
                      return AppEmptyState(
                        icon: Icons.shopping_cart_outlined,
                        title: l10n.emptyCart,
                        subtitle: l10n.posCheckoutEmptyCartSubtitle,
                      );
                    }
                    return _buildCartContent(cartState, l10n);
                  },
                ),
              ),

              // Bottom: payment buttons + CTA
              BlocBuilder<CartBloc, CartState>(
                builder: (context, cartState) {
                  if (cartState.isEmpty) return const SizedBox.shrink();
                  return _buildBottomSection(cartState, l10n);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchResults(AppLocalizations l10n) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      constraints: const BoxConstraints(maxHeight: 200),
      decoration: BoxDecoration(
        color: context.surface,
        borderRadius: BorderRadius.circular(AppConstants.radiusMd),
        boxShadow: AppShadows.md,
      ),
      child: ListView.separated(
        shrinkWrap: true,
        itemCount: _searchResults.length > 5 ? 5 : _searchResults.length,
        separatorBuilder: (_, _) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final product = _searchResults[index];
          return ListTile(
            dense: true,
            onTap: () => _addProductToCart(product),
            leading: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: context.bg,
                borderRadius: BorderRadius.circular(AppConstants.radiusSm),
              ),
              child: product.imageUrl != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                      child: Image.network(photoUrl(product.imageUrl!), fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const Icon(Icons.inventory_2_outlined, size: 20, color: AppColors.disabled)),
                    )
                  : const Icon(Icons.inventory_2_outlined, size: 20, color: AppColors.disabled),
            ),
            title: Text(product.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14), maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text(quantityWithUnit(product.quantity, product.unit, l10n), style: TextStyle(fontSize: 12, color: context.textSecondary), maxLines: 1, overflow: TextOverflow.ellipsis),
            trailing: Text(_formatPrice(product.sellPrice),
              style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary, fontSize: 14)),
          );
        },
      ),
    );
  }

  Widget _buildCartContent(CartState cartState, AppLocalizations l10n) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Cart header
          Text(
            l10n.posCheckoutCartHeader(
              cartState.itemCount.toString(),
              pluralFormRu(
                cartState.itemCount,
                one: l10n.productCountOne,
                few: l10n.productCountFew,
                many: l10n.productCountMany,
              ),
            ),
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          // Cart items
          ...cartState.items.map((item) => _buildCartItem(item, l10n)),
          const SizedBox(height: 12),
          // Totals block wrapped in GlassCard
          GlassCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(l10n.subtotal, style: TextStyle(fontSize: 14, color: context.textSecondary)),
                    Text(_formatPrice(cartState.subtotal),
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Text(l10n.discount, style: TextStyle(fontSize: 14, color: context.textSecondary)),
                        const SizedBox(width: 8),
                        // Semantics, because a bare GestureDetector carries
                        // none: a dump of the running app showed this whole
                        // card collapsed into one node reading
                        // "Подытог 350 TJS Скидка % 0 TJS ИТОГО 350 TJS",
                        // with no way to tell that the "%" is a control at
                        // all, let alone reach it. The label reuses
                        // a11yEditDiscount rather than minting a key —
                        // tapping this opens the discount dialog, which is
                        // exactly what that string already describes.
                        Semantics(
                          button: true,
                          label: l10n.a11yEditDiscount,
                          child: GestureDetector(
                            onTap: () => _showDiscountDialog(),
                            child: Container(
                              constraints: const BoxConstraints(minWidth: _kTapTarget, minHeight: _kTapTarget),
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                border: Border.all(color: context.border),
                                borderRadius: BorderRadius.circular(AppConstants.radiusSm / 2),
                              ),
                              child: Text('%', style: TextStyle(fontSize: 12, color: context.textSecondary)),
                            ),
                          ),
                        ),
                      ],
                    ),
                    Text(cartState.discountAmount > 0
                        ? '-${_formatPrice(cartState.discountAmount)}'
                        : '0 TJS',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: cartState.discountAmount > 0 ? AppColors.error : context.textSecondary,
                      )),
                  ],
                ),
                if (cartState.birthdayDiscountAmount > 0) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.cake_outlined, size: 18, color: AppColors.primary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.posCheckoutBirthdayDiscountLabel(
                              moneyInputText(cartState.birthdayDiscountPercent)),
                          style: TextStyle(fontSize: 14, color: context.textSecondary),
                        ),
                      ),
                      Text('-${_formatPrice(cartState.birthdayDiscountAmount)}',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: AppColors.error,
                        )),
                    ],
                  ),
                ],
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Divider(),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(l10n.totalCaps, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                    Text(_formatPrice(cartState.total),
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Minimum tap target, in logical pixels.
  ///
  /// 48 is the Material floor (Apple asks 44). The three controls in a cart
  /// row used to be 32, which is what a measurement of the running app showed:
  /// quantity +/- at 32x32 and delete at 32 wide. They are the controls a
  /// cashier hits most often, at speed, one-handed and often through a case,
  /// so they were the worst place in the app to be under the floor.
  ///
  /// The icons stay at 18 — only the touch area grew, so the row does not
  /// suddenly look heavier.
  static const double _kTapTarget = 48;

  Widget _buildCartItem(CartItem item, AppLocalizations l10n) {
    final name = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(item.productName,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          maxLines: 1, overflow: TextOverflow.ellipsis),
        const SizedBox(height: 2),
        Text(_formatPrice(item.unitPrice),
          style: TextStyle(fontSize: 12, color: context.textSecondary)),
      ],
    );
    final total = Text(_formatPrice(item.total),
      textAlign: TextAlign.end,
      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700));
    final delete = SizedBox(
      width: _kTapTarget, height: _kTapTarget,
      child: IconButton(
        tooltip: l10n.a11yDeleteProduct,
        padding: EdgeInsets.zero,
        iconSize: 18,
        icon: const Icon(Icons.delete_outline, color: AppColors.error),
        onPressed: () {
          context.read<CartBloc>().add(CartItemRemoved(item.productId));
        },
      ),
    );
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.surface,
        borderRadius: BorderRadius.circular(AppConstants.radiusMd),
        boxShadow: AppShadows.sm,
      ),
      // A weight with its unit is several times wider than a count. On one
      // line with it, nothing would be left of the name.
      child: allowsFraction(item.unit)
          ? Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: name),
                    const SizedBox(width: 8),
                    total,
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [_buildQuantityStepper(item, l10n), delete],
                ),
              ],
            )
          : Row(
              children: [
                Expanded(child: name),
                _buildQuantityStepper(item, l10n),
                const SizedBox(width: 8),
                SizedBox(width: 70, child: total),
                delete,
              ],
            ),
    );
  }

  Widget _buildQuantityStepper(CartItem item, AppLocalizations l10n) {
    final isWeighed = allowsFraction(item.unit);
    return Container(
      decoration: BoxDecoration(
        color: context.bg,
        borderRadius: BorderRadius.circular(AppConstants.radiusSm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: _kTapTarget, height: _kTapTarget,
            child: IconButton(
              tooltip: l10n.a11yDecreaseQuantity,
              padding: EdgeInsets.zero,
              iconSize: 18,
              icon: const Icon(Icons.remove),
              onPressed: () {
                if (item.quantity > 1) {
                  context.read<CartBloc>().add(CartItemQuantityChanged(
                    productId: item.productId, quantity: item.quantity - 1));
                } else {
                  context.read<CartBloc>().add(CartItemRemoved(item.productId));
                }
              },
            ),
          ),
          Semantics(
            button: true,
            hint: l10n.enterQuantityHint,
            child: InkWell(
              onTap: () => _typeQuantity(item),
              borderRadius: BorderRadius.circular(AppConstants.radiusSm),
              child: SizedBox(
                width: isWeighed ? 88 : 28, height: _kTapTarget,
                child: Center(
                  // 1000 pieces do not fit into the width of 28.
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      isWeighed
                          ? quantityWithUnit(item.quantity, item.unit, l10n)
                          : formatQuantity(item.quantity),
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            width: _kTapTarget, height: _kTapTarget,
            child: IconButton(
              tooltip: l10n.a11yIncreaseQuantity,
              padding: EdgeInsets.zero,
              iconSize: 18,
              icon: const Icon(Icons.add),
              onPressed: () {
                // The clamp itself is enforced in CartBloc
                // (stockQuantity is captured on every CartItemAdded
                // regardless of which screen dispatched it — POS
                // quick-add, product-detail "Продать", or cart
                // restore — so it can't be bypassed). This check
                // only decides whether to surface the snackbar
                // before dispatching. SPEC.md #6.
                final stock = item.stockQuantity;
                if (stock != null && item.quantity >= stock) {
                  AppSnackbar.error(context, l10n.cartMaxStockReached);
                  return;
                }
                context.read<CartBloc>().add(CartItemQuantityChanged(
                  productId: item.productId, quantity: item.quantity + 1));
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _typeQuantity(CartItem item) async {
    final cart = context.read<CartBloc>();
    final quantity = await askQuantity(
      context,
      product: item.productName,
      unit: item.unit,
      quantity: item.quantity,
      max: item.stockQuantity,
    );
    if (quantity != null) {
      cart.add(CartItemQuantityChanged(
          productId: item.productId, quantity: quantity));
    }
  }

  Widget _buildBottomSection(CartState cartState, AppLocalizations l10n) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: context.surface,
        boxShadow: AppShadows.md,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 4 payment method buttons
          Row(
            children: [
              _paymentMethodButton('CASH', l10n.cash, Icons.money),
              const SizedBox(width: 6),
              _paymentMethodButton('CARD', l10n.card, Icons.credit_card),
              const SizedBox(width: 6),
              _paymentMethodButton('DEBT', l10n.debt, Icons.access_time),
              const SizedBox(width: 6),
              _paymentMethodButton('MIXED', l10n.paymentMixedShort, Icons.compare_arrows),
            ],
          ),
          const SizedBox(height: 8),
          _buildLoyaltyWidget(context, cartState, l10n),
          const SizedBox(height: 4),
          // CTA button using AppButton for gradient rendering
          AppButton(
            text: l10n.posCheckoutCta(_formatPrice(cartState.total)),
            onPressed: () => _checkout(cartState),
            height: 50,
          ),
        ],
      ),
    );
  }

  Widget _buildLoyaltyWidget(BuildContext context, CartState cart, AppLocalizations l10n) {
    if (cart.customerLoyaltyPoints <= 0 || cart.loyaltyPointValue <= 0) {
      return const SizedBox.shrink();
    }
    final redeemValue = (cart.redemptionPoints * cart.loyaltyPointValue).toStringAsFixed(2);
    final onContainer = Theme.of(context).colorScheme.onPrimaryContainer;
    return InkWell(
      onTap: () => _showRedemptionSheet(context, cart),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primaryContainer,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Icon(Icons.card_giftcard_outlined, size: 18, color: onContainer),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                cart.redemptionPoints > 0
                    ? l10n.posCheckoutPointsRedeemPreview(cart.redemptionPoints.toString(), redeemValue)
                    : l10n.posCheckoutPointsAvailableInline(cart.customerLoyaltyPoints.toString()),
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: onContainer),
              ),
            ),
            Icon(Icons.chevron_right, size: 18, color: onContainer),
          ],
        ),
      ),
    );
  }

  void _showRedemptionSheet(BuildContext context, CartState cart) {
    final l10n = AppLocalizations.of(context)!;
    int selected = cart.redemptionPoints;
    final maxByBalance = cart.customerLoyaltyPoints;
    final maxByTotal = cart.loyaltyPointValue > 0
        ? cart.payableBeforePoints ~/ cart.loyaltyPointValue
        : 0;
    final maxRedeemable = maxByBalance < maxByTotal ? maxByBalance : maxByTotal;

    showModalBottomSheet(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setInner) => Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.posCheckoutRedeemPointsTitle,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text(l10n.posCheckoutPointsAvailableLabel(cart.customerLoyaltyPoints.toString())),
              const SizedBox(height: 16),
              Slider(
                value: selected.toDouble(),
                min: 0,
                max: maxRedeemable > 0 ? maxRedeemable.toDouble() : 1,
                divisions: maxRedeemable > 0 ? maxRedeemable : 1,
                label: '$selected',
                onChanged: maxRedeemable > 0
                    ? (v) => setInner(() => selected = v.round())
                    : null,
              ),
              Text(
                l10n.posCheckoutDiscountPreview((selected * cart.loyaltyPointValue).toStringAsFixed(2)),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    context.read<CartBloc>().add(RedemptionPointsChanged(selected));
                    Navigator.pop(ctx);
                  },
                  child: Text(l10n.apply),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _paymentMethodButton(String method, String label, IconData icon) {
    final isSelected = _selectedPaymentMethod == method;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedPaymentMethod = method),
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(vertical: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: isSelected ? AppGradients.primary : null,
            color: isSelected ? null : Colors.transparent,
            border: isSelected ? null : Border.all(color: context.border),
            borderRadius: BorderRadius.circular(AppConstants.radiusLg),
            boxShadow: isSelected ? AppShadows.sm : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18,
                color: isSelected ? context.onPrimary : context.textSecondary),
              const SizedBox(height: 2),
              Text(label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: isSelected ? context.onPrimary : context.textSecondary,
                ),
                textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }

  void _showDiscountDialog() {
    showDialog(
      context: context,
      builder: (_) => BlocProvider<CartBloc>.value(
        value: context.read<CartBloc>(),
        child: _DiscountDialog(storeId: _storeId),
      ),
    );
  }
}

/// Owns its controller, so that it is still there while the dialog closes.
class _DiscountDialog extends StatefulWidget {
  final String? storeId;
  const _DiscountDialog({required this.storeId});

  @override
  State<_DiscountDialog> createState() => _DiscountDialogState();
}

class _DiscountDialogState extends State<_DiscountDialog> {
  late final CartState _cart = context.read<CartBloc>().state;
  late final _controller = TextEditingController(
    text: _cart.discount > 0 ? moneyInputText(_cart.discount) : '',
  );
  late String _type = _cart.discountType;
  String? _error;
  late final _storeDiscounts = _loadStoreDiscounts();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<List<Discount>> _loadStoreDiscounts() async {
    final storeId = widget.storeId;
    if (storeId == null || !sl.isRegistered<DiscountRepository>()) return [];
    return sl<DiscountRepository>()
        .getApplicable(storeId, total: _cart.subtotal);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(l10n.discount),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StoreDiscounts(
            discounts: _storeDiscounts,
            onSelected: (discount) {
              context.read<CartBloc>().add(CartDiscountApplied(
                    discount: discount.value,
                    type: discount.isPercentage ? 'PERCENTAGE' : 'FIXED',
                    minTotal: discount.minTotal,
                  ));
              Navigator.pop(context);
            },
          ),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() {
                    _type = 'FIXED';
                    _error = null;
                  }),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 44),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _type == 'FIXED'
                          ? AppColors.primary.withValues(alpha: 0.1)
                          : Colors.transparent,
                      border: Border.all(
                        color: _type == 'FIXED' ? AppColors.primary : context.border,
                      ),
                      borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                    ),
                    child: Text('TJS',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: _type == 'FIXED' ? AppColors.primary : context.textSecondary,
                      )),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() {
                    _type = 'PERCENTAGE';
                    _error = null;
                  }),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 44),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _type == 'PERCENTAGE'
                          ? AppColors.primary.withValues(alpha: 0.1)
                          : Colors.transparent,
                      border: Border.all(
                        color: _type == 'PERCENTAGE' ? AppColors.primary : context.border,
                      ),
                      borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                    ),
                    child: Text('%',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: _type == 'PERCENTAGE' ? AppColors.primary : context.textSecondary,
                      )),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              hintText: _type == 'PERCENTAGE' ? l10n.posCheckoutDiscountPercentHint : l10n.posCheckoutDiscountAmountHint,
              errorText: _error,
              errorMaxLines: 2,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppConstants.radiusMd)),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () {
            context.read<CartBloc>().add(
              const CartDiscountApplied(discount: 0, type: 'FIXED'));
            Navigator.pop(context);
          },
          child: Text(l10n.reset),
        ),
        TextButton(
          onPressed: () {
            final value = parseMoneyInput(_controller.text);
            if (value > (_type == 'PERCENTAGE' ? 100 : _cart.subtotal)) {
              setState(() => _error = l10n.posCheckoutDiscountTooBig);
              return;
            }
            context.read<CartBloc>().add(
              CartDiscountApplied(discount: value, type: _type));
            Navigator.pop(context);
          },
          child: Text(l10n.apply),
        ),
      ],
    );
  }
}

/// The discounts set up for the store, one tap each. Shown above the field for
/// a discount typed by hand.
class _StoreDiscounts extends StatelessWidget {
  final Future<List<Discount>> discounts;
  final ValueChanged<Discount> onSelected;

  const _StoreDiscounts({required this.discounts, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return FutureBuilder<List<Discount>>(
      future: discounts,
      builder: (context, snapshot) {
        final found = snapshot.data ?? const <Discount>[];
        if (snapshot.hasError) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Text(l10n.posCheckoutStoreDiscountsFailed,
                style: TextStyle(fontSize: 13, color: context.textSecondary)),
          );
        }
        if (found.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final discount in found)
                ActionChip(
                  label: Text(l10n.posCheckoutStoreDiscountLine(
                    discount.name,
                    discount.isPercentage
                        ? '${formatMoney(discount.value)}%'
                        : '${formatMoney(discount.value)} TJS',
                  )),
                  onPressed: () => onSelected(discount),
                ),
            ],
          ),
        );
      },
    );
  }
}
