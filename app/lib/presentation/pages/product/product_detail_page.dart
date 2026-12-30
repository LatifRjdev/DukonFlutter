import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:dukonpro/l10n/app_localizations.dart';
import '../../../core/router/home_tab.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/quantity.dart';
import '../../../core/utils/quantity_l10n.dart';
import '../../widgets/common/app_snackbar.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/theme/app_shadows.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/photo_url.dart';
import '../../../domain/entities/product.dart';
import '../../../injection.dart';
import '../../blocs/product/product_list_bloc.dart';
import '../../blocs/product/product_list_event.dart';
import '../../blocs/pos/cart_bloc.dart';
import '../../blocs/pos/cart_event.dart';
import '../../blocs/store/store_bloc.dart';
import '../../blocs/store/store_permissions.dart';
import '../../blocs/store/store_state.dart';
import '../settings/plan_gate.dart';

class ProductDetailPage extends StatefulWidget {
  final String productId;

  const ProductDetailPage({super.key, required this.productId});

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  /// The product as it is after goods came in. The one the page was opened
  /// with has the old stock and price.
  Product? _received;

  /// Counts the intakes, to have the sections below load again.
  int _intakes = 0;

  Future<void> _receive(Product product) async {
    final received =
        await context.push<Product>('/stock/intake', extra: product);
    if (received != null && mounted) {
      setState(() {
        _received = received;
        _intakes++;
      });
    }
  }

  String _formatPrice(double value) {
    return '${formatMoney(value)} TJS';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final extra = GoRouterState.of(context).extra;
    final product = _received ?? (extra is Product ? extra : null);

    if (product == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.product)),
        body: Center(child: Text(l10n.productNotFound)),
      );
    }

    final profit = product.profit;
    final margin = product.margin;
    final stockPercent = product.minQuantity > 0
        ? (product.quantity / (product.minQuantity * 5)).clamp(0.0, 1.0)
        : product.quantity > 0
            ? 1.0
            : 0.0;

    return Scaffold(
      backgroundColor: context.bg,
      body: SafeArea(
        child: Column(
          children: [
            // Header: ← + "Товар" + edit + "..."
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
              child: Row(
                children: [
                  IconButton(
                    tooltip: l10n.back,
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => context.pop(),
                  ),
                  Text(l10n.product,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                  const Spacer(),
                  IconButton(
                    tooltip: l10n.editProduct,
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () => context.push('/products/add', extra: {'product': product, 'isEditing': true}),
                  ),
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert),
                    onSelected: (value) {
                      if (value == 'delete') {
                        _showDeleteDialog(context, product);
                      }
                    },
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        value: 'delete',
                        child: Text(l10n.delete, style: const TextStyle(color: AppColors.error)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // Content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Product image (~35% screen)
                    Container(
                      width: double.infinity,
                      height: MediaQuery.of(context).size.height * 0.28,
                      decoration: BoxDecoration(
                        color: context.surface,
                        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: product.imageUrl != null
                          ? Image.network(
                              photoUrl(product.imageUrl!),
                              fit: BoxFit.contain,
                              errorBuilder: (_, _, _) =>
                                  const Center(child: Icon(Icons.image_outlined, size: 64, color: AppColors.disabled)),
                            )
                          : const Center(
                              child: Icon(Icons.image_outlined, size: 64, color: AppColors.disabled),
                            ),
                    ),
                    const SizedBox(height: 16),

                    // Name + Active badge
                    Row(
                      children: [
                        Expanded(
                          child: Text(product.name,
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: product.isActive
                                ? AppColors.success.withValues(alpha: 0.15)
                                : AppColors.error.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(AppConstants.radiusXl),
                          ),
                          child: Text(
                            product.isActive ? l10n.productStatusActive : l10n.productStatusInactive,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: product.isActive ? AppColors.success : AppColors.error,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // 4 colored mini-cards 2x2
                    Row(
                      children: [
                        Expanded(
                          child: _MiniMetricCard(
                            label: l10n.sellPrice,
                            value: _formatPrice(product.sellPrice),
                            bgColor: context.successBg,
                            textColor: AppColors.success,
                          ),
                        ),
                        if (context.canSeeCost) ...[
                        const SizedBox(width: 12),
                        Expanded(
                          child: _MiniMetricCard(
                            label: l10n.costOfGoods,
                            value: product.costPrice != null
                                ? _formatPrice(product.costPrice!)
                                : '—',
                            bgColor: context.surfaceMuted,
                            textColor: AppColors.gradientMid,
                          ),
                        ),
                        ],
                      ],
                    ),
                    if (context.canSeeCost) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _MiniMetricCard(
                            label: l10n.profit,
                            value: profit != null ? _formatPrice(profit) : '—',
                            bgColor: context.warningBg,
                            textColor: AppColors.warning,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _MiniMetricCard(
                            label: l10n.margin,
                            value: margin != null ? '${margin.toStringAsFixed(0)}%' : '—',
                            bgColor: context.infoBg,
                            textColor: AppColors.info,
                          ),
                        ),
                      ],
                    ),
                    ],
                    const SizedBox(height: 20),

                    // Batch profitability — gated on hasBatchProfitability.
                    // `@RequiresFeature` already makes the endpoint 403 for a
                    // plan without it, and the section was already silently
                    // hiding on that 403 (see `_forbidden` below), so this
                    // adds no new visible behaviour. It only skips a request
                    // already known to fail when the plan is CONFIRMED to lack
                    // the flag. While undetermined (SubscriptionBloc hasn't
                    // loaded), the section still loads as before and leans on
                    // that same 403 handling — the only source of truth it
                    // had until now.
                    // PlanGateBuilder, not a bare BlocBuilder: this screen
                    // does not load the subscription and settings_page may
                    // never have been opened, which would leave the gate
                    // undetermined forever.
                    PlanGateBuilder(
                      storeId: () {
                        final storeState = context.read<StoreBloc>().state;
                        return storeState is StoreLoaded
                            ? storeState.selectedStore?.id ?? ''
                            : '';
                      }(),
                      needs: (f) => f.hasBatchProfitability,
                      builder: (context, gate) {
                        if (gate.verdict == PlanGateVerdict.blocked) {
                          return const SizedBox.shrink();
                        }
                        return _BatchProfitabilitySection(
                          key: ValueKey(_intakes),
                          storeId: () {
                            final storeState = context.read<StoreBloc>().state;
                            return storeState is StoreLoaded
                                ? storeState.selectedStore?.id ?? ''
                                : '';
                          }(),
                          productId: product.id,
                          unit: product.unit,
                        );
                      },
                    ),
                    const SizedBox(height: 20),

                    // Stock section with progress bar
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: context.surface,
                        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                        boxShadow: AppShadows.md,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(l10n.productDetailStockAvailabilityTitle,
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(l10n.productDetailCurrentStockLine(
                                  formatQuantity(product.quantity), unitName(product.unit, l10n)),
                                style: const TextStyle(fontSize: 14)),
                              Text(l10n.productDetailMinStockLine(
                                  formatQuantity(product.minQuantity), unitName(product.unit, l10n)),
                                style: TextStyle(fontSize: 13, color: context.textSecondary)),
                            ],
                          ),
                          const SizedBox(height: 10),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(AppConstants.radiusXs),
                            child: LinearProgressIndicator(
                              value: stockPercent,
                              minHeight: 8,
                              backgroundColor: context.border,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                product.isOutOfStock
                                    ? AppColors.error
                                    : product.isLowStock
                                        ? AppColors.warning
                                        : AppColors.success,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Information section
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: context.surface,
                        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                        boxShadow: AppShadows.md,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(l10n.productDetailInfoSectionTitle,
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 12),
                          _InfoRow(label: l10n.sku, value: product.sku ?? '—'),
                          const Divider(height: 20),
                          _InfoRow(label: l10n.productDetailBarcodeLabel, value: product.barcode ?? '—'),
                          const Divider(height: 20),
                          _InfoRow(label: l10n.category, value: product.categoryName ?? '—'),
                          const Divider(height: 20),
                          _InfoRow(label: l10n.productDetailUnitLabel, value: unitName(product.unit, l10n)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Stock movements history
                    _StockMovementsSection(
                      key: ValueKey(_intakes),
                      storeId: () {
                        final storeState = context.read<StoreBloc>().state;
                        return storeState is StoreLoaded
                            ? storeState.selectedStore?.id ?? ''
                            : '';
                      }(),
                      productId: product.id,
                    ),
                    const SizedBox(height: 80),
                  ],
                ),
              ),
            ),
            // 2 fixed bottom buttons: "Приход" + "Продать"
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              decoration: BoxDecoration(
                color: context.surface,
                boxShadow: AppShadows.md,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _receive(product),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        side: const BorderSide(color: AppColors.primary),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                        ),
                      ),
                      icon: const Icon(Icons.add_circle_outline, size: 20),
                      label: Text(l10n.intakeType,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        final l10n = AppLocalizations.of(context)!;
                        context.read<CartBloc>().add(CartItemAdded(product: product));
                        AppSnackbar.withAction(
                          context,
                          message: l10n.snackProductAddedToCart(product.name),
                          actionLabel: l10n.snackActionGoToCheckout,
                          onAction: () => context.go('/home', extra: HomeTab.till()),
                        );
                        context.go('/home', extra: HomeTab.till());
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: context.onPrimary,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                        ),
                      ),
                      icon: const Icon(Icons.shopping_cart_outlined, size: 20),
                      label: Text(l10n.productDetailSellButton,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showDeleteDialog(BuildContext context, Product product) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(AppLocalizations.of(ctx)!.productDetailDeleteConfirmTitle),
        content: Text(AppLocalizations.of(ctx)!.actionCannotBeUndone),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(AppLocalizations.of(ctx)!.cancel),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              final storeState = context.read<StoreBloc>().state;
              final storeId = storeState is StoreLoaded
                  ? storeState.selectedStore?.id ?? ''
                  : '';
              context.read<ProductListBloc>().add(ProductDeleteRequested(
                storeId: storeId,
                productId: product.id,
              ));
              context.pop();
            },
            child: Text(AppLocalizations.of(ctx)!.delete,
              style: const TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
  }
}

class _MiniMetricCard extends StatelessWidget {
  final String label;
  final String value;
  final Color bgColor;
  final Color textColor;

  const _MiniMetricCard({
    required this.label,
    required this.value,
    required this.bgColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppConstants.radiusMd),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
            style: TextStyle(fontSize: 12, color: textColor.withValues(alpha: 0.7))),
          const SizedBox(height: 4),
          Text(value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: textColor,
            )),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(color: context.textSecondary, fontSize: 14)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14)),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Stock Movements History
// ---------------------------------------------------------------------------

class _StockMovementsSection extends StatefulWidget {
  final String storeId;
  final String productId;

  const _StockMovementsSection({
    super.key,
    required this.storeId,
    required this.productId,
  });

  @override
  State<_StockMovementsSection> createState() => _StockMovementsSectionState();
}

class _StockMovementsSectionState extends State<_StockMovementsSection> {
  List<Map<String, dynamic>> _movements = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadMovements();
  }

  Future<void> _loadMovements() async {
    if (widget.storeId.isEmpty) {
      setState(() {
        _loading = false;
        _error = AppLocalizations.of(context)!.storeNotSelectedError;
      });
      return;
    }

    try {
      final resp = await sl<DioClient>().get<Map<String, dynamic>>(
        '/stores/${widget.storeId}/products/${widget.productId}/stock-movements',
        queryParameters: {'limit': 20},
      );
      final data = resp.data ?? {};
      final items = (data['data'] as List? ?? data['items'] as List? ?? [])
          .cast<Map<String, dynamic>>();
      setState(() {
        _movements = items;
        _loading = false;
      });
    } catch (_) {
      setState(() {
        _loading = false;
        _error = AppLocalizations.of(context)!.productDetailMovementHistoryLoadError;
      });
    }
  }

  /// What happened, and by how much the stock changed. Only a correction and a
  /// transfer say so by their sign: a sale of three is stored as 3.
  ({String label, num change}) _describe(String type, num quantity) {
    final l10n = AppLocalizations.of(context)!;
    return switch (type) {
      'PURCHASE' => (label: l10n.intakeType, change: quantity),
      'SALE' => (label: l10n.movementSale, change: -quantity),
      'RETURN' => (label: l10n.movementReturn, change: quantity),
      'WRITE_OFF' => (label: l10n.writeOff, change: -quantity),
      'TRANSFER' => (label: l10n.movementTransfer, change: quantity),
      _ => (label: l10n.adjustment, change: quantity),
    };
  }

  String _formatDate(String? dateStr) {
    if (dateStr == null) return '';
    final dt = DateTime.tryParse(dateStr)?.toLocal();
    if (dt == null) return dateStr;
    return DateFormat('dd.MM.yyyy HH:mm').format(dt);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.surface,
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
        boxShadow: AppShadows.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(AppLocalizations.of(context)!.productDetailMovementHistoryTitle,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          if (_loading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: AppColors.primary),
              ),
            )
          else if (_error != null)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(_error!,
                    style: TextStyle(
                        color: context.textSecondary, fontSize: 13)),
              ),
            )
          else if (_movements.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(AppLocalizations.of(context)!.productDetailNoMovements,
                    style: TextStyle(
                        color: context.textSecondary, fontSize: 13)),
              ),
            )
          else
            ...List.generate(_movements.length, (i) {
              final m = _movements[i];
              final type = m['type'] as String? ?? '';
              final (:label, :change) = _describe(type, m['quantity'] as num? ?? 0);
              final color = change < 0 ? AppColors.error : AppColors.success;
              final note = m['notes'] as String? ?? '';
              final date = m['createdAt'] as String? ?? m['date'] as String?;
              return Column(
                children: [
                  if (i > 0) const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                              change < 0
                                  ? Icons.arrow_upward_rounded
                                  : Icons.arrow_downward_rounded,
                              size: 16,
                              color: color),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(label,
                                  style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600)),
                              if (note.isNotEmpty)
                                Text(note,
                                    style: TextStyle(
                                        fontSize: 12,
                                        color: context.textSecondary),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis),
                              if (date != null)
                                Text(_formatDate(date),
                                    style: TextStyle(
                                        fontSize: 12,
                                        color: context.textMuted)),
                            ],
                          ),
                        ),
                        Text(
                          '${change > 0 ? '+' : ''}${formatQuantity(change)}',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: color,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            }),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Batch Profitability ("Окупаемость партии")
// ---------------------------------------------------------------------------

class _BatchProfitabilitySection extends StatefulWidget {
  final String storeId;
  final String productId;
  final String unit;

  const _BatchProfitabilitySection({
    super.key,
    required this.storeId,
    required this.productId,
    required this.unit,
  });

  @override
  State<_BatchProfitabilitySection> createState() =>
      _BatchProfitabilitySectionState();
}

class _BatchProfitabilitySectionState
    extends State<_BatchProfitabilitySection> {
  Map<String, dynamic>? _data;
  bool _loading = true;
  bool _forbidden = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (widget.storeId.isEmpty) {
      setState(() => _loading = false);
      return;
    }
    try {
      final resp = await sl<DioClient>().get<Map<String, dynamic>>(
        ApiEndpoints.productBatchProfitability(widget.storeId, widget.productId),
      );
      setState(() {
        _data = resp.data;
        _loading = false;
      });
    } on DioException catch (e) {
      // 403 = plan doesn't include this feature, or caller's role can't
      // view it — both cases just hide the section, no error UI.
      setState(() {
        _forbidden = e.response?.statusCode == 403;
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  String _formatMoney(num? value) =>
      value == null ? '—' : Formatters.price(value.toDouble());

  @override
  Widget build(BuildContext context) {
    if (_loading || _forbidden || _data == null) {
      return const SizedBox.shrink();
    }
    final data = _data!;
    if (data['hasBatch'] != true) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: context.surface,
          borderRadius: BorderRadius.circular(AppConstants.radiusLg),
          boxShadow: AppShadows.md,
        ),
        child: Text(
          AppLocalizations.of(context)!.productDetailBatchNoDataMessage,
          style: TextStyle(color: context.textSecondary, fontSize: 13),
        ),
      );
    }

    final paybackPercent = (data['paybackPercent'] as num?)?.toDouble();
    final paybackShortfall = (data['paybackShortfall'] as num?)?.toDouble();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.surface,
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
        boxShadow: AppShadows.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppLocalizations.of(context)!.productDetailBatchPayabilityTitle,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          _InfoRow(
            label: AppLocalizations.of(context)!.productDetailBatchCostLabel,
            value: _formatMoney((data['batchCost'] as num?)),
          ),
          const Divider(height: 20),
          _InfoRow(
            label: AppLocalizations.of(context)!.productDetailBatchRevenueLabel,
            value: _formatMoney((data['revenue'] as num?)),
          ),
          const Divider(height: 20),
          _InfoRow(
            label: AppLocalizations.of(context)!.productDetailBatchProfitEarnedLabel,
            value: _formatMoney((data['profitEarned'] as num?)),
          ),
          const Divider(height: 20),
          _InfoRow(
            label: AppLocalizations.of(context)!.productDetailBatchTimeToPaybackLabel,
            value: paybackShortfall == null
                ? '—'
                : paybackShortfall >= 0
                    ? AppLocalizations.of(context)!.productDetailBatchPaidOffLabel
                    : _formatMoney(paybackShortfall),
          ),
          const Divider(height: 20),
          _InfoRow(
            label: AppLocalizations.of(context)!.productDetailStockRemainingLabel,
            value: AppLocalizations.of(context)!.productDetailStockRemainingValue(
                quantityWithUnit(data['remainingQuantity'] as num? ?? 0, widget.unit,
                    AppLocalizations.of(context)!),
                _formatMoney((data['remainingStockValue'] as num?))),
          ),
          if (paybackPercent != null) ...[
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: (paybackPercent / 100).clamp(0.0, 1.0),
              backgroundColor: context.surfaceMuted,
              color: paybackPercent >= 100
                  ? AppColors.success
                  : paybackPercent >= 50
                      ? AppColors.warning
                      : AppColors.error,
            ),
            const SizedBox(height: 4),
            Text(
              AppLocalizations.of(context)!.productDetailBatchPaybackPercentLine(paybackPercent.toStringAsFixed(0)),
              style: TextStyle(fontSize: 12, color: context.textSecondary),
            ),
          ],
        ],
      ),
    );
  }
}
