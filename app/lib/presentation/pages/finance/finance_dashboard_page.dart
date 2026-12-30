import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/quantity_l10n.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../blocs/finance/finance_bloc.dart';
import '../../blocs/finance/finance_event.dart';
import '../../blocs/finance/finance_state.dart';
import '../../blocs/store/store_bloc.dart';
import '../../blocs/store/store_state.dart';
import '../../l10n/app_message_l10n.dart';
import '../../widgets/common/app_chip.dart';
import '../../widgets/common/app_error_widget.dart';
import '../../widgets/common/app_snackbar.dart';
import '../../widgets/common/header_back_button.dart';
import '../../widgets/common/glass_card.dart';
import '../../../core/router/route_names.dart';
import 'package:dukonpro/l10n/app_localizations.dart';

/// Clamp helper for revenue-style finance cards (Общий доход, Общие
/// расходы). These fields are sums of money flowing in or out and
/// cannot be negative conceptually — yet legacy data and UI bugs have
/// produced "-127 TJS" displays in the past. The migration fixes the
/// data; this clamp is the display safety net that protects against
/// future re-occurrence (e.g. cached stale state, unexpected API
/// edge cases).
///
/// Profit cards (Валовая прибыль, Чистая прибыль) deliberately do NOT
/// use this — a loss is a real signal the merchant must see.
@visibleForTesting
double clampRevenueCard(double value) => value < 0 ? 0 : value;

class FinanceDashboardPage extends StatefulWidget {
  final String? storeId;

  /// Whether this tab is the one on screen.
  final bool isActive;

  const FinanceDashboardPage({super.key, this.storeId, this.isActive = true});
  @override
  State<FinanceDashboardPage> createState() => _FinanceDashboardPageState();
}

class _FinanceDashboardPageState extends State<FinanceDashboardPage> {
  String _period = 'month';

  String? get _storeId {
    if (widget.storeId != null && widget.storeId!.isNotEmpty) return widget.storeId;
    final storeState = context.read<StoreBloc>().state;
    return storeState is StoreLoaded ? storeState.selectedStore?.id : null;
  }

  String _formatPrice(double value) {
    return '${formatMoney(value)} TJS';
  }

  @override
  void initState() {
    super.initState();
    _loadFinance();
  }

  /// The tab is kept while others are used, and what is done there, such as a
  /// refund or a stock count, changes the figures here.
  @override
  void didUpdateWidget(covariant FinanceDashboardPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !oldWidget.isActive) {
      context.read<FinanceBloc>().add(const FinanceRefreshRequested());
    }
  }

  /// Loads the period the chips show. The month has a request of its own, which
  /// brings the best sellers too.
  void _loadFinance() {
    final id = _storeId;
    if (id != null) {
      context.read<FinanceBloc>().add(_period == 'month'
          ? FinanceDashboardRequested(storeId: id)
          : FinancePeriodChanged(storeId: id, period: _period));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    // HomePage holds the five bottom-nav tabs in an IndexedStack, so this
    // page is built once and kept alive for the whole session — `initState`
    // never runs again. After a store switch (the switcher lives in the
    // dashboard header) nothing would dispatch a load, and the finance cards
    // would sit on the freshly recreated, therefore empty, bloc's initial
    // state. This listener re-runs the normal load path instead. It also
    // covers the cold-start case where StoreBloc only resolves a selected
    // store after `initState` has already run.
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
          // BlocProviders in app.dart are keyed by store id, so FinanceBloc
          // is only replaced during the frame this very emission schedules.
          // Dispatching synchronously here would reach the *outgoing* bloc
          // and the response would land in an instance that is about to be
          // discarded — the cards would then sit on the new bloc's empty
          // initial state, even though the request succeeded.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _loadFinance();
          });
        }
      },
      child: Scaffold(
        backgroundColor: context.bg,
        body: SafeArea(
          child: Column(
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
                child: Row(
                  children: [
                    const HeaderBackButton(),
                    Text(l10n.finances,
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                    const Spacer(),
                    IconButton(
                      tooltip: l10n.a11yOpenReports,
                      icon: const Icon(Icons.bar_chart),
                      onPressed: () {
                        final storeState = context.read<StoreBloc>().state;
                        final storeId = storeState is StoreLoaded
                            ? (storeState.selectedStore?.id ?? '')
                            : '';
                        context.push(RouteNames.financeReports, extra: storeId);
                      },
                    ),
                  ],
                ),
              ),

              Expanded(
                child: BlocConsumer<FinanceBloc, FinanceState>(
                  listener: (context, state) {
                    if (state is FinanceLoaded && state.refreshError != null) {
                      AppSnackbar.error(context, state.refreshError!.resolve(l10n));
                    }
                  },
                  builder: (context, state) {
                    if (state is FinanceLoading) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (state is FinanceError) {
                      return AppErrorWidget(
                        message: state.message.resolve(l10n),
                        onRetry: _loadFinance,
                      );
                    }
                    if (state is FinanceLoaded) {
                      final s = state.summary;
                      return RefreshIndicator(
                        onRefresh: () async => _loadFinance(),
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Sections grid
                              _buildSectionsGrid(),
                              const SizedBox(height: 16),

                              // Period tabs
                              SizedBox(
                                height: 36,
                                child: ListView(
                                  scrollDirection: Axis.horizontal,
                                  children: [
                                    AppChip(
                                      label: l10n.day,
                                      isSelected: _period == 'day',
                                      onTap: () => _setPeriod('day'),
                                    ),
                                    const SizedBox(width: 8),
                                    AppChip(
                                      label: l10n.week,
                                      isSelected: _period == 'week',
                                      onTap: () => _setPeriod('week'),
                                    ),
                                    const SizedBox(width: 8),
                                    AppChip(
                                      label: l10n.month,
                                      isSelected: _period == 'month',
                                      onTap: () => _setPeriod('month'),
                                    ),
                                    const SizedBox(width: 8),
                                    AppChip(
                                      label: l10n.financeDashboardPeriodHalfYear,
                                      isSelected: _period == 'half_year',
                                      onTap: () => _setPeriod('half_year'),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),

                              // 4 KPI cards 2x2
                              Row(
                                children: [
                                  Expanded(
                                    child: GlassCard(
                                      padding: const EdgeInsets.all(16),
                                      child: _KpiCardContent(
                                        label: l10n.financeTotalIncome,
                                        value: _formatPrice(clampRevenueCard(s.totalIncome)),
                                        textColor: AppColors.primary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: GlassCard(
                                      padding: const EdgeInsets.all(16),
                                      child: _KpiCardContent(
                                        label: l10n.financeTotalExpenses,
                                        value: _formatPrice(clampRevenueCard(s.totalExpenses)),
                                        textColor: context.danger,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: GlassCard(
                                      padding: const EdgeInsets.all(16),
                                      child: _KpiCardContent(
                                        label: l10n.financeGrossProfit,
                                        value: _formatPrice(s.grossProfit),
                                        textColor: context.warning,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: GlassCard(
                                      padding: const EdgeInsets.all(16),
                                      child: _KpiCardContent(
                                        label: l10n.financeNetProfit,
                                        value: _formatPrice(s.netProfit),
                                        textColor: context.success,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 20),

                              // Bar chart
                              Text(l10n.dynamics,
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                              const SizedBox(height: 12),
                              GlassCard(
                                padding: const EdgeInsets.all(16),
                                child: SizedBox(
                                  height: 200,
                                  // With no income and no expenses, maxY below
                                  // works out to 0 and the chart paints an
                                  // empty white box with three axis labels
                                  // under it — which reads as a broken widget
                                  // rather than as "no sales yet". A new store,
                                  // or any period before the first sale, sees
                                  // exactly that. Same height either way, so
                                  // nothing jumps when the first sale lands.
                                  child: (s.totalIncome == 0 && s.totalExpenses == 0)
                                      ? Center(
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(Icons.bar_chart_outlined,
                                                  size: 40, color: context.textMuted),
                                              const SizedBox(height: 8),
                                              Text(l10n.noData,
                                                  style: TextStyle(
                                                      fontSize: 14,
                                                      color: context.textSecondary)),
                                            ],
                                          ),
                                        )
                                      : BarChart(
                                    BarChartData(
                                      alignment: BarChartAlignment.spaceAround,
                                      maxY: (s.totalIncome > s.totalExpenses ? s.totalIncome : s.totalExpenses) * 1.2,
                                      barTouchData: BarTouchData(enabled: true),
                                      titlesData: FlTitlesData(
                                        show: true,
                                        bottomTitles: AxisTitles(
                                          sideTitles: SideTitles(
                                            showTitles: true,
                                            getTitlesWidget: (value, meta) {
                                              final labels = [l10n.income, l10n.expense, l10n.profit];
                                              if (value.toInt() >= 0 && value.toInt() < labels.length) {
                                                return Padding(
                                                  padding: const EdgeInsets.only(top: 8),
                                                  child: Text(labels[value.toInt()],
                                                    style: TextStyle(fontSize: 12, color: context.textSecondary)),
                                                );
                                              }
                                              return const Text('');
                                            },
                                          ),
                                        ),
                                        leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                      ),
                                      borderData: FlBorderData(show: false),
                                      gridData: const FlGridData(show: false),
                                      barGroups: [
                                        BarChartGroupData(x: 0, barRods: [
                                          BarChartRodData(
                                            toY: s.totalIncome,
                                            color: AppColors.primary,
                                            width: 32,
                                            borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                                          ),
                                        ]),
                                        BarChartGroupData(x: 1, barRods: [
                                          BarChartRodData(
                                            toY: s.totalExpenses,
                                            color: context.danger,
                                            width: 32,
                                            borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                                          ),
                                        ]),
                                        BarChartGroupData(x: 2, barRods: [
                                          BarChartRodData(
                                            toY: s.netProfit > 0 ? s.netProfit : 0,
                                            color: context.success,
                                            width: 32,
                                            borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                                          ),
                                        ]),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 20),

                              // Top products
                              if (s.topProducts.isNotEmpty) ...[
                                Text(l10n.topProducts,
                                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                                const SizedBox(height: 8),
                                Container(
                                  decoration: BoxDecoration(
                                    color: context.surface,
                                    borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                                  ),
                                  child: Column(
                                    children: [
                                      for (int i = 0; i < s.topProducts.length; i++) ...[
                                        if (i > 0) const Divider(height: 1),
                                        Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                          child: Row(
                                            children: [
                                              Text('${i + 1}',
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w600,
                                                  color: context.textSecondary,
                                                )),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Text(s.topProducts[i].name,
                                                  style: const TextStyle(fontWeight: FontWeight.w500)),
                                              ),
                                              Text(quantityWithUnit(s.topProducts[i].quantity, s.topProducts[i].unit, l10n),
                                                style: TextStyle(fontSize: 13, color: context.textSecondary)),
                                              const SizedBox(width: 12),
                                              Text(_formatPrice(s.topProducts[i].revenue),
                                                style: const TextStyle(fontWeight: FontWeight.w600)),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                              const SizedBox(height: 80),
                            ],
                          ),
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
      ),
    );
  }

  void _setPeriod(String period) {
    setState(() => _period = period);
    _loadFinance();
  }

  Widget _buildSectionsGrid() {
    final l10n = AppLocalizations.of(context)!;
    final storeId = _storeId ?? '';
    final sections = [
      _SectionItem(l10n.balance, Icons.account_balance_wallet_outlined,
          () => context.push('/finance/balance', extra: storeId)),
      _SectionItem(l10n.credits, Icons.credit_card_outlined,
          () => context.push('/finance/credits', extra: storeId)),
      _SectionItem(l10n.investments, Icons.trending_up_outlined,
          () => context.push(RouteNames.investments, extra: storeId)),
      _SectionItem(l10n.zakat, Icons.volunteer_activism_outlined,
          () => context.push('/zakat', extra: storeId)),
      _SectionItem(l10n.financeDashboardCurrencies, Icons.currency_exchange_outlined,
          () => context.push('/finance/currencies', extra: storeId)),
      _SectionItem(l10n.financeDashboardDelivery, Icons.local_shipping_outlined,
          () => context.push('/deliveries', extra: storeId)),
      _SectionItem(l10n.financeDashboardReport, Icons.bar_chart_outlined,
          () => context.push('/finance/reports', extra: storeId)),
      _SectionItem(l10n.expenses, Icons.money_off_outlined,
          () => context.push(RouteNames.expenses, extra: storeId)),
    ];

    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 4,
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      childAspectRatio: 0.9,
      children: sections.map((s) => GestureDetector(
        onTap: s.onTap,
        child: Container(
          decoration: BoxDecoration(
            color: context.surface,
            borderRadius: BorderRadius.circular(AppConstants.radiusMd),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(s.icon, size: 24, color: AppColors.primary),
              const SizedBox(height: 4),
              Text(s.label,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                textAlign: TextAlign.center),
            ],
          ),
        ),
      )).toList(),
    );
  }
}

class _SectionItem {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  _SectionItem(this.label, this.icon, this.onTap);
}

class _KpiCardContent extends StatelessWidget {
  final String label;
  final String value;
  final Color textColor;

  const _KpiCardContent({
    required this.label,
    required this.value,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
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
    );
  }
}
