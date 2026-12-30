import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:dukonpro/l10n/app_localizations.dart';
import '../../../core/errors/error_messages.dart';
import '../../../domain/repositories/sale_repository.dart';
import '../../../injection.dart';
import '../../../core/utils/money.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/router/route_names.dart';
import '../../../domain/entities/sale.dart';
import '../../blocs/dashboard/dashboard_bloc.dart';
import '../../blocs/dashboard/dashboard_event.dart';
import '../../blocs/dashboard/dashboard_state.dart';
import '../../blocs/store/store_bloc.dart';
import '../../blocs/store/store_event.dart';
import '../../blocs/store/store_permissions.dart';
import '../../blocs/store/store_state.dart';
import '../../l10n/app_message_l10n.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/reload_on_reconnect.dart';
import '../../widgets/common/gradient_header.dart';
import '../../widgets/common/glass_card.dart';
import '../../widgets/common/app_chip.dart';
import '../../widgets/common/app_error_widget.dart';
import '../../widgets/common/app_snackbar.dart';
import '../../widgets/home/active_banner.dart';
import '../../widgets/home/impersonation_banner.dart';
import '../../../core/theme/app_gradients.dart';
import '../../../core/theme/app_shadows.dart';
import '../../l10n/count_words_l10n.dart';

class DashboardPage extends StatefulWidget {
  final ValueChanged<int>? onTabChange;
  final void Function({String? initialFilter})? onSwitchToProducts;

  /// Whether this tab is the one on screen.
  final bool isActive;

  const DashboardPage({
    super.key,
    this.onTabChange,
    this.onSwitchToProducts,
    this.isActive = true,
  });

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage>
    with ReloadOnReconnect {
  String _selectedPeriod = 'today';
  DateTimeRange? _customDateRange;

  List<Map<String, String>> _periods(AppLocalizations l10n) => [
        {'key': 'today', 'label': l10n.today},
        {'key': 'week', 'label': l10n.week},
        {'key': 'month', 'label': l10n.month},
      ];

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  @override
  void onReconnected() => _loadDashboard();

  /// The tab is kept while others are used, and what is done there, such as an
  /// import or a stock intake, changes the figures here.
  @override
  void didUpdateWidget(covariant DashboardPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !oldWidget.isActive) _refresh();
  }

  void _refresh() {
    final storeId = _getStoreId();
    if (storeId == null) return;
    final range = _selectedPeriod == 'custom' ? _customDateRange : null;
    context.read<DashboardBloc>().add(DashboardRefreshRequested(
          storeId,
          period: _selectedPeriod,
          startDate: range?.start,
          endDate: range?.end,
        ));
  }

  String? _getStoreId() {
    final storeState = context.read<StoreBloc>().state;
    if (storeState is StoreLoaded && storeState.selectedStore != null) {
      return storeState.selectedStore!.id;
    }
    return null;
  }

  void _loadDashboard() {
    final storeId = _getStoreId();
    if (storeId != null) {
      context.read<DashboardBloc>().add(
        DashboardLoadRequested(storeId, period: _selectedPeriod),
      );
    }
  }

  void _onPeriodChanged(String period) {
    setState(() => _selectedPeriod = period);
    final storeId = _getStoreId();
    if (storeId != null) {
      context.read<DashboardBloc>().add(
        DashboardPeriodChanged(storeId, period),
      );
    }
  }

  String _formatPrice(double value) {
    return '${formatMoney(value)} TJS';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    // HomePage holds the five bottom-nav tabs in an IndexedStack, so this
    // page is built once and kept alive for the whole session — `initState`
    // never runs again. The store switcher lives in this page's own header,
    // so after a switch nothing would dispatch a load and the screen would
    // sit on the (freshly recreated, therefore empty) bloc's initial state.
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
        if (state is StoreLoaded && state.selectedStore != null) {
          // Deferred to the end of the frame on purpose. The store-scoped
          // BlocProviders in app.dart are keyed by store id, so DashboardBloc
          // is only replaced during the frame this very emission schedules.
          // Dispatching synchronously here would reach the *outgoing* bloc
          // and the response would land in an instance that is about to be
          // discarded — the screen would then sit on the new bloc's empty
          // initial state showing zeros, even though the request succeeded.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _loadDashboard();
          });
        }
      },
      child: Scaffold(
        backgroundColor: context.bg,
        body: Column(
          children: [
            // Active support-impersonation session, if any (see
            // ImpersonationBanner doc comment re: deep-link limitations)
            const ImpersonationBanner(),
            // Gradient Header
            _buildHeader(),
            // Active in-app banner (admin-targeted by plan/status), if any
            _buildActiveBanner(),
            // Period tabs
            _buildPeriodTabs(),
            // Content
            Expanded(
              child: BlocConsumer<DashboardBloc, DashboardState>(
                // A failed refresh is surfaced via the listener only
                // (snackbar) — it must not trigger a rebuild, otherwise the
                // builder below would fall through to its Loading/default
                // branch and the still-valid, already-rendered stats would
                // vanish from the screen (SPEC.md #41).
                listenWhen: (previous, current) => current is DashboardRefreshFailure,
                listener: (context, state) {
                  if (state is DashboardRefreshFailure) {
                    AppSnackbar.error(context, state.message.resolve(l10n));
                  }
                },
                buildWhen: (previous, current) => current is! DashboardRefreshFailure,
                builder: (context, state) {
                  if (state is DashboardLoading) {
                    return const Center(
                      child: CircularProgressIndicator(color: AppColors.primary),
                    );
                  }

                  if (state is DashboardError) {
                    return AppErrorWidget(
                      message: state.message.resolve(l10n),
                      onRetry: _loadDashboard,
                    );
                  }

                  final stats = state is DashboardLoaded
                      ? state.stats
                      : const DashboardStats();

                  return RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: () async => _refresh(),
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Hero revenue card.
                          //
                          // This used to be wrapped in
                          // `Transform.translate(offset: Offset(0, -36))` so
                          // it would overlap the gradient header. Two things
                          // were wrong with that. The card sits inside this
                          // SingleChildScrollView, which clips to its
                          // viewport, so translating it up pushed its top
                          // 36px — the whole period label, "Выручка за
                          // сегодня" — under the clip and simply deleted it
                          // from the screen. And the overlap it was reaching
                          // for had already stopped being possible: the
                          // period tabs were later inserted between the
                          // header and this scroll view, so there was no
                          // longer a header edge here to overlap.
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                            child: _HeroRevenueCard(
                              stats: stats,
                              period: _selectedPeriod,
                              formatPrice: _formatPrice,
                              onTap: () => context.push(
                                '/sales/history',
                                extra: _getStoreId(),
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(
                              left: AppConstants.spacingMd,
                              right: AppConstants.spacingMd,
                              bottom: AppConstants.spacingXl,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (stats.canViewProfit) _build3UpMetrics(stats),
                                const SizedBox(height: 24),
                                _buildActionTiles(stats),
                                const SizedBox(height: 24),
                                _buildRecentSalesSection(stats),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => widget.onTabChange?.call(2),
          backgroundColor: AppColors.primary,
          foregroundColor: context.onPrimary,
          icon: const Icon(Icons.add),
          label: Text(l10n.newSale,
            style: const TextStyle(fontWeight: FontWeight.w600)),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return BlocBuilder<StoreBloc, StoreState>(
      builder: (context, state) {
        final l10n = AppLocalizations.of(context)!;
        String storeName = l10n.appTitle;
        List stores = [];
        String? selectedStoreId;

        if (state is StoreLoaded) {
          stores = state.stores;
          storeName = state.selectedStore?.name ?? l10n.dashboardStoreFallback;
          selectedStoreId = state.selectedStore?.id;
        }

        return GradientHeader(
          greeting: l10n.dashboardGreeting,
          userName: storeName,
          storeName: storeName,
          onNotificationTap: () {
            context.push('/notifications', extra: _getStoreId());
          },
          onProfileTap: () => widget.onTabChange?.call(4),
          onStoreTap: stores.length > 1
              ? () => _showStoreSelector(stores, selectedStoreId)
              : null,
        );
      },
    );
  }

  Widget _buildActiveBanner() {
    return BlocBuilder<StoreBloc, StoreState>(
      builder: (context, state) {
        final storeId =
            state is StoreLoaded ? state.selectedStore?.id : null;
        if (storeId == null) return const SizedBox.shrink();
        // Keyed by storeId so switching stores (without a full app
        // relaunch, via _showStoreSelector) forces a fresh mount —
        // otherwise Flutter reuses the existing State and keeps
        // showing the previous store's banner.
        return ActiveBanner(key: ValueKey(storeId), storeId: storeId);
      },
    );
  }

  void _showStoreSelector(List stores, String? selectedId) {
    final l10n = AppLocalizations.of(context)!;
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.dashboardSelectStoreTitle,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            ...stores.map((store) => ListTile(
              leading: Icon(
                store.id == selectedId
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                color: store.id == selectedId
                    ? AppColors.primary
                    : ctx.textSecondary,
              ),
              title: Text(store.name),
              onTap: () {
                // Don't reload here: `add` only queues the event, so the
                // StoreBloc state (and the store-keyed DashboardBloc above
                // this page) is still the *previous* store's at this point —
                // a load dispatched now fetches the old store into a bloc
                // that is about to be discarded. The StoreBloc listener in
                // `build` reloads once the new selection has actually landed.
                context.read<StoreBloc>().add(StoreSelected(store.id));
                Navigator.pop(ctx);
              },
            )),
          ],
        ),
      ),
    );
  }

  Widget _buildPeriodTabs() {
    final l10n = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(
        children: [
          ..._periods(l10n).map((p) {
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: AppChip(
                label: p['label']!,
                isSelected: _selectedPeriod == p['key'],
                onTap: () => _onPeriodChanged(p['key']!),
              ),
            );
          }),
          Semantics(
            label: l10n.a11ySelectPeriod,
            button: true,
            child: GestureDetector(
              onTap: () async {
                final picked = await showDateRangePicker(
                  context: context,
                  firstDate: DateTime(2024),
                  lastDate: DateTime.now(),
                  initialDateRange: _customDateRange,
                  locale: const Locale('ru'),
                );
                if (picked != null && mounted) {
                  setState(() {
                    _selectedPeriod = 'custom';
                    _customDateRange = picked;
                  });
                  final storeId = _getStoreId();
                  if (storeId != null) {
                    context.read<DashboardBloc>().add(
                      DashboardPeriodChanged(
                        storeId,
                        'custom',
                        startDate: picked.start,
                        endDate: picked.end,
                      ),
                    );
                  }
                }
              },
              child: Container(
                constraints: const BoxConstraints(minHeight: 44),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: _selectedPeriod == 'custom' ? AppColors.primary : context.surface,
                  borderRadius: BorderRadius.circular(AppConstants.radiusXl),
                  border: Border.all(
                    color: _selectedPeriod == 'custom' ? AppColors.primary : context.border,
                  ),
                ),
                child: Icon(Icons.calendar_today,
                  size: 16,
                  color: _selectedPeriod == 'custom' ? context.onPrimary : context.textSecondary),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 3-up metric row: Прибыль (green, red for a loss) · Себестоимость (neutral) · Расходы (red).
  /// Revenue lives in the hero card above; avg check is shown inside the hero.
  Widget _build3UpMetrics(DashboardStats stats) {
    final l10n = AppLocalizations.of(context)!;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: _MetricTile(
            label: l10n.profit,
            value: _formatPrice(stats.todayProfit),
            accent: stats.todayProfit < 0 ? AppColors.error : AppColors.success,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _MetricTile(
            label: l10n.costOfGoods,
            value: _formatPrice(stats.todayCost),
            accent: AppColors.info,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _MetricTile(
            label: l10n.expenses,
            value: _formatPrice(stats.todayExpenses),
            accent: AppColors.error,
            onTap: () =>
                context.push(RouteNames.expenses, extra: _getStoreId() ?? ''),
          ),
        ),
      ],
      ),
    );
  }

  /// Actionable list tiles — full-width rows with icon badge, title/subtitle,
  /// and a right-aligned value or chevron. Much more scannable than the
  /// previous horizontal strip of tiny cards.
  Widget _buildActionTiles(DashboardStats stats) {
    final l10n = AppLocalizations.of(context)!;
    final hasCustomerDebt = stats.customerDebtsTotal > 0;
    final hasSupplierDebt = stats.supplierDebtsTotal > 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 10),
          child: Text(l10n.dashboardOperationsTitle,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        ),
        _ActionTile(
          icon: Icons.inventory_2_outlined,
          accent: AppColors.primary,
          title: l10n.dashboardStockTitle,
          subtitle: stats.lowStockProducts > 0
              ? l10n.dashboardStockSubtitleLow(
                  '${stats.totalProducts}',
                  productWord(l10n, stats.totalProducts),
                  '${stats.lowStockProducts}')
              : l10n.dashboardStockSubtitle('${stats.totalProducts}',
                  productWord(l10n, stats.totalProducts)),
          subtitleColor: stats.lowStockProducts > 0
              ? AppColors.warning
              : context.textSecondary,
          onTap: () =>
              widget.onSwitchToProducts?.call(initialFilter: 'attention'),
        ),
        _ActionTile(
          icon: Icons.arrow_downward_rounded,
          accent: AppColors.success,
          title: l10n.dashboardCustomerOwedTitle,
          subtitle: hasCustomerDebt
              ? l10n.dashboardCustomerOwedSubtitle
              : l10n.noDebts,
          trailingValue: hasCustomerDebt
              ? _formatPrice(stats.customerDebtsTotal)
              : null,
          trailingColor: AppColors.success,
          // BUG #30 (2026-05-11 final click test): the tile is the
          // "all customers who owe us" entry-point, NOT a single-
          // customer detail. Route to /debts (DebtsOverviewPage)
          // which has tabs for receivables vs payables. Previously
          // routed to /debts/customer which expects a customerId
          // (single-customer page) and showed an empty error.
          onTap: () => context.push(
            RouteNames.debtsOverview,
            extra: _getStoreId() ?? '',
          ),
        ),
        _ActionTile(
          icon: Icons.arrow_upward_rounded,
          accent: AppColors.error,
          title: l10n.dashboardSupplierOwedTitle,
          subtitle: hasSupplierDebt
              ? l10n.dashboardSupplierOwedSubtitle
              : l10n.noDebts,
          trailingValue: hasSupplierDebt
              ? _formatPrice(stats.supplierDebtsTotal)
              : null,
          trailingColor: AppColors.error,
          // BUG #30: same as "Вам должны" — route to /debts overview
          // which has both Нам должны / Мы должны tabs in one view.
          onTap: () => context.push(
            RouteNames.debtsOverview,
            extra: _getStoreId() ?? '',
          ),
        ),
        if (context.can('inventory.write')) _ActionTile(
          icon: Icons.fact_check_outlined,
          accent: AppColors.info,
          title: l10n.inventoryTitle,
          subtitle: l10n.dashboardInventorySubtitle,
          onTap: () => context.push(RouteNames.inventoryCount, extra: _getStoreId()),
        ),
      ],
    );
  }

  /// Recent sales — 2 cards + "Все продажи >"
  Widget _buildRecentSalesSection(DashboardStats stats) {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(l10n.dashboardRecentSalesTitle,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            if (stats.recentSales.isNotEmpty)
              GestureDetector(
                onTap: () => context.push('/sales/history', extra: _getStoreId()),
                child: Container(
                  constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                  alignment: Alignment.center,
                  child: Text(l10n.dashboardAllSalesLink,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.primary,
                      fontWeight: FontWeight.w500,
                    )),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (stats.recentSales.isEmpty)
          AppCard(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  children: [
                    Icon(Icons.receipt_long, size: 48, color: AppColors.disabled),
                    const SizedBox(height: 8),
                    Text(l10n.noSalesYet,
                      style: TextStyle(color: context.textSecondary)),
                  ],
                ),
              ),
            ),
          )
        else
          ...stats.recentSales.take(2).map((sale) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _SaleCard(sale: sale),
          )),
      ],
    );
  }
}

// ─── Hero Revenue Card ─────────────────────────────────────────

class _HeroRevenueCard extends StatelessWidget {
  final DashboardStats stats;
  final String period;
  final String Function(double) formatPrice;
  final VoidCallback? onTap;

  const _HeroRevenueCard({
    required this.stats,
    required this.period,
    required this.formatPrice,
    this.onTap,
  });

  String _periodLabel(AppLocalizations l10n) {
    switch (period) {
      case 'week':
        return l10n.dashboardRevenueWeek;
      case 'month':
        return l10n.dashboardRevenueMonth;
      case 'custom':
        return l10n.dashboardRevenuePeriod;
      default:
        return l10n.dashboardRevenueToday;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final avgCheck = stats.todaySalesCount > 0
        ? stats.todayRevenue / stats.todaySalesCount
        : 0.0;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
          decoration: BoxDecoration(
            gradient: AppGradients.primaryFull,
            borderRadius: BorderRadius.circular(AppConstants.radiusLg),
            boxShadow: AppShadows.lg,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    _periodLabel(l10n),
                    style: const TextStyle(
                      color: Color(0xCCFFFFFF),
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const Spacer(),
                  const Icon(Icons.chevron_right,
                    size: 20, color: Color(0xCCFFFFFF)),
                ],
              ),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  formatPrice(stats.todayRevenue),
                  style: TextStyle(
                    color: context.onPrimary,
                    fontSize: 34,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                    height: 1.0,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  _HeroMeta(
                    icon: Icons.receipt_long_outlined,
                    label: l10n.dashboardSalesCountLabel(
                        '${stats.todaySalesCount}',
                        saleWord(l10n, stats.todaySalesCount)),
                  ),
                  const SizedBox(width: 16),
                  _HeroMeta(
                    icon: Icons.payments_outlined,
                    label: l10n.dashboardAvgCheckLabel(formatPrice(avgCheck)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroMeta extends StatelessWidget {
  final IconData icon;
  final String label;

  const _HeroMeta({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Flexible(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: const Color(0xCCFFFFFF)),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xE6FFFFFF),
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Metric Tile ───────────────────────────────────────────────

class _MetricTile extends StatelessWidget {
  final String label;
  final String value;
  final Color accent;
  final VoidCallback? onTap;

  const _MetricTile({
    required this.label,
    required this.value,
    required this.accent,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final content = Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
      decoration: BoxDecoration(
        color: context.surface,
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
        boxShadow: AppShadows.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 4,
            height: 16,
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              color: accent,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: context.textSecondary,
              letterSpacing: 0.1,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: accent,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );

    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(AppConstants.radiusLg),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
        child: content,
      ),
    );
  }
}

// ─── Action Tile ───────────────────────────────────────────────

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final Color accent;
  final String title;
  final String subtitle;
  final Color? subtitleColor;
  final String? trailingValue;
  final Color? trailingColor;
  final VoidCallback onTap;

  const _ActionTile({
    required this.icon,
    required this.accent,
    required this.title,
    required this.subtitle,
    this.subtitleColor,
    this.trailingValue,
    this.trailingColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: context.surface,
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppConstants.radiusLg),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                  ),
                  child: Icon(icon, size: 20, color: accent),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: context.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: subtitleColor ?? context.textSecondary,
                          fontWeight: subtitleColor != null
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
                if (trailingValue != null) ...[
                  const SizedBox(width: 8),
                  Text(
                    trailingValue!,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: trailingColor ?? context.textPrimary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
                const SizedBox(width: 4),
                Icon(Icons.chevron_right,
                  size: 20, color: context.textMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Sale Card ─────────────────────────────────────────────────

class _SaleCard extends StatelessWidget {
  final Sale sale;

  const _SaleCard({required this.sale});

  /// The dashboard knows only the headline of a sale. The receipt page needs
  /// the lines, and a refund made from it needs them too.
  Future<void> _open(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final storeState = context.read<StoreBloc>().state;
    final storeId =
        storeState is StoreLoaded ? storeState.selectedStore?.id ?? '' : '';
    try {
      final full = await sl<SaleRepository>().getSale(storeId, sale.id);
      if (context.mounted) context.push('/sales/${full.id}', extra: full);
    } catch (e) {
      if (context.mounted) {
        AppSnackbar.error(context, mapErrorToAppMessage(e).resolve(l10n));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final timeFormat = DateFormat('HH:mm');

    // Same wording and sums as the sales history.
    final label = sale.isUndone
        ? l10n.refund
        : sale.isPartlyReturned
            ? l10n.partiallyReturned
            : switch (sale.paymentType) {
                'CASH' => l10n.cash,
                'CARD' => l10n.card,
                'DEBT' => l10n.debt,
                _ => sale.paymentType,
              };
    final amount = sale.isUndone
        ? '-${formatMoney(sale.total)}'
        : formatMoney(sale.keptAmount);

    return GlassCard(
      elevated: true,
      onTap: () => _open(context),
      padding: const EdgeInsets.all(10),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppConstants.radiusMd),
            ),
            child: const Icon(Icons.receipt_outlined,
              size: 20, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.dashboardSaleReceiptLabel(sale.receiptNo),
                  style: const TextStyle(
                    fontWeight: FontWeight.w600, fontSize: 14)),
                const SizedBox(height: 2),
                Text(
                  '${timeFormat.format(sale.createdAt)} · $label',
                  style: TextStyle(
                    fontSize: 12, color: context.textSecondary),
                ),
              ],
            ),
          ),
          Text('$amount TJS',
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 14,
            )),
        ],
      ),
    );
  }
}
