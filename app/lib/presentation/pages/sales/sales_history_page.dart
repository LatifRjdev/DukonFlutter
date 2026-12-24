import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../core/utils/money.dart';
import '../../../core/router/route_names.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/theme/app_shadows.dart';
import '../../../domain/entities/sale.dart';
import '../../blocs/sales/sales_history_bloc.dart';
import '../../blocs/sales/sales_history_event.dart';
import '../../blocs/sales/sales_history_state.dart';
import '../../blocs/store/store_bloc.dart';
import '../../blocs/store/store_state.dart';
import '../../l10n/app_message_l10n.dart';
import '../../widgets/common/app_chip.dart';
import '../../widgets/common/app_empty_state.dart';
import '../../widgets/common/app_error_widget.dart';
import '../../widgets/pos/sales_filter_sheet.dart';
import 'package:dukonpro/l10n/app_localizations.dart';

import '../../l10n/plural_ru.dart';

class SalesHistoryPage extends StatefulWidget {
  const SalesHistoryPage({super.key});

  @override
  State<SalesHistoryPage> createState() => _SalesHistoryPageState();
}

class _SalesHistoryPageState extends State<SalesHistoryPage> {
  SalesFilter _filter = const SalesFilter();

  String get _storeId {
    final storeState = context.read<StoreBloc>().state;
    return storeState is StoreLoaded
        ? storeState.selectedStore?.id ?? ''
        : '';
  }

  String _formatPrice(double value) {
    return '${formatMoney(value)} TJS';
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  /// Everything the page shows as selected goes into one request.
  void _load() {
    var from = _filter.from;
    DateTime? to;
    if (_filter.period == SalesFilterPeriod.custom) {
      // The picker gives midnight, which would leave the last day out.
      to = _filter.to == null
          ? null
          : DateTime(_filter.to!.year, _filter.to!.month, _filter.to!.day + 1)
              .subtract(const Duration(milliseconds: 1));
    } else {
      // Counted anew each time, so a refresh after midnight moves on. No upper
      // bound: a phone clock that runs behind would hide the newest sale.
      from = SalesFilter.periodToDates(_filter.period).$1;
    }
    context.read<SalesHistoryBloc>().add(
      SalesHistoryLoadRequested(
        storeId: _storeId,
        dateFrom: from,
        dateTo: to,
        paymentType: _filter.paymentTypeValue,
        status: _filter.statusValue,
      ),
    );
  }

  void _applyFilter(SalesFilter filter) {
    setState(() => _filter = filter);
    _load();
  }

  void _onPeriodSelected(SalesFilterPeriod period) =>
      _applyFilter(_filter.copyWith(period: period));

  Future<void> _onRefresh() async => _load();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: context.bg,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
              child: Row(
                children: [
                  Text(l10n.salesHistory,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.filter_list_outlined),
                    tooltip: l10n.a11yFilter,
                    onPressed: () => SalesFilterSheet.show(
                      context,
                      initial: _filter,
                      onApply: _applyFilter,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.file_download_outlined),
                    tooltip: l10n.a11yDownloadReport,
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

            // Period filter chips
            Padding(
              padding: const EdgeInsets.fromLTRB(0, 8, 0, 8),
              child: SizedBox(
                height: 36,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    AppChip(
                      label: l10n.today,
                      isSelected: _filter.period == SalesFilterPeriod.today,
                      onTap: () => _onPeriodSelected(SalesFilterPeriod.today),
                    ),
                    const SizedBox(width: 8),
                    AppChip(
                      label: l10n.week,
                      isSelected: _filter.period == SalesFilterPeriod.week,
                      onTap: () => _onPeriodSelected(SalesFilterPeriod.week),
                    ),
                    const SizedBox(width: 8),
                    AppChip(
                      label: l10n.month,
                      isSelected: _filter.period == SalesFilterPeriod.month,
                      onTap: () => _onPeriodSelected(SalesFilterPeriod.month),
                    ),
                    const SizedBox(width: 8),
                    AppChip(
                      label: l10n.salesHistoryCustomDateChip,
                      isSelected: _filter.period == SalesFilterPeriod.custom,
                      onTap: _showDatePicker,
                    ),
                  ],
                ),
              ),
            ),

            // Sales content
            Expanded(
              child: BlocBuilder<SalesHistoryBloc, SalesHistoryState>(
                builder: (context, state) {
                  if (state is SalesHistoryLoading) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (state is SalesHistoryError) {
                    return AppErrorWidget(
                      message: state.message.resolve(l10n),
                      onRetry: _onRefresh,
                    );
                  }
                  if (state is SalesHistoryLoaded) {
                    if (state.sales.isEmpty) {
                      return AppEmptyState(
                        icon: Icons.receipt_long_outlined,
                        title: l10n.noSales,
                        subtitle: l10n.salesHistoryEmptySubtitle,
                      );
                    }

                    // The same sums as the home page: what was handed back is not revenue.
                    final summary = state.summary;

                    return RefreshIndicator(
                      onRefresh: _onRefresh,
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: state.sales.length + 2,
                        itemBuilder: (context, index) {
                          if (index == 0) {
                            return _StatsCard(
                              text: l10n.salesHistoryStatsLine(
                                summary.count.toString(),
                                _formatPrice(summary.netRevenue),
                              ),
                            );
                          }
                          if (index > state.sales.length) {
                            return _ListEnd(state: state);
                          }
                          final sale = state.sales[index - 1];
                          return _SaleCard(
                            sale: sale,
                            formatPrice: _formatPrice,
                            onTap: () => context.push('/sales/${sale.id}', extra: sale),
                          );
                        },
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

  Future<void> _showDatePicker() async {
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (range != null && mounted) {
      _applyFilter(_filter.copyWith(
        period: SalesFilterPeriod.custom,
        from: range.start,
        to: range.end,
      ));
    }
  }
}

class _StatsCard extends StatelessWidget {
  final String text;

  const _StatsCard({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppConstants.radiusMd),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: AppColors.primary,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }
}

/// What follows the last row: the next page on its way, or a note.
class _ListEnd extends StatelessWidget {
  final SalesHistoryLoaded state;

  const _ListEnd({required this.state});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      children: [
        if (state.hasMore && state.loadMoreFailed)
          TextButton(
            onPressed: () =>
                context.read<SalesHistoryBloc>().add(SalesHistoryLoadMore()),
            child: Text(l10n.loadMore),
          )
        else if (state.hasMore)
          _NextPageLoader(key: ValueKey(state.currentPage)),
        // BUG #28: when the parser skipped any rows we tell the user
        // rather than silently swallowing them. The skip-and-warn
        // policy lives in sale_remote_datasource.dart.
        if (state.skippedRows > 0)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            child: Text(
              l10n.salesHistorySkippedRowsLine(state.skippedRows.toString(), pluralFormRu(
                state.skippedRows,
                one: l10n.recordsCountOne,
                few: l10n.recordsCountFew,
                many: l10n.recordsCountMany,
              )),
              style: TextStyle(
                color: context.textSecondary,
                fontSize: 12,
                fontStyle: FontStyle.italic,
              ),
              textAlign: TextAlign.center,
            ),
          ),
      ],
    );
  }
}

/// Asks for the next page by coming into being. The list builds it only near
/// the end, and also when the rows do not fill the screen and there is nothing
/// to scroll. Keyed by page, so each page asks once.
class _NextPageLoader extends StatefulWidget {
  const _NextPageLoader({super.key});

  @override
  State<_NextPageLoader> createState() => _NextPageLoaderState();
}

class _NextPageLoaderState extends State<_NextPageLoader> {
  @override
  void initState() {
    super.initState();
    context.read<SalesHistoryBloc>().add(SalesHistoryLoadMore());
  }

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      );
}

class _SaleCard extends StatelessWidget {
  final Sale sale;
  final String Function(double) formatPrice;
  final VoidCallback onTap;

  const _SaleCard({
    required this.sale,
    required this.formatPrice,
    required this.onTap,
  });

  IconData _statusIcon() {
    if (sale.isUndone || sale.isPartlyReturned) return Icons.undo;
    if (sale.paymentType == 'DEBT') return Icons.access_time;
    return Icons.check_circle;
  }

  Color _statusColor() {
    if (sale.isUndone) return AppColors.error;
    if (sale.isPartlyReturned) return AppColors.warning;
    if (sale.paymentType == 'DEBT') return AppColors.warning;
    return AppColors.success;
  }

  Color _statusBgColor(BuildContext context) {
    if (sale.isUndone) return context.dangerBg;
    if (sale.isPartlyReturned) return context.warningBg;
    if (sale.paymentType == 'DEBT') return context.warningBg;
    return context.successBg;
  }

  String _paymentLabel(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    switch (sale.paymentType.toUpperCase()) {
      case 'CASH': return l10n.cash;
      case 'CARD': return l10n.card;
      case 'DEBT': return l10n.debt;
      case 'MIXED': return l10n.paymentMixedShort;
      default: return sale.paymentType;
    }
  }

  IconData _paymentIcon() {
    switch (sale.paymentType.toUpperCase()) {
      case 'CASH': return Icons.payments_outlined;
      case 'CARD': return Icons.credit_card;
      case 'DEBT': return Icons.access_time;
      default: return Icons.payment;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final dateFormat = DateFormat('dd.MM HH:mm');
    final isRefund = sale.isUndone;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: context.surface,
          borderRadius: BorderRadius.circular(AppConstants.radiusLg),
          boxShadow: AppShadows.sm,
        ),
        child: Row(
          children: [
            // Status icon
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: _statusBgColor(context),
                shape: BoxShape.circle,
              ),
              child: Icon(_statusIcon(), size: 18, color: _statusColor()),
            ),
            const SizedBox(width: 12),
            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(l10n.transactionDetailReceiptTitle(sale.receiptNo),
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                      Text(dateFormat.format(sale.createdAt),
                        style: TextStyle(fontSize: 12, color: context.textSecondary)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        l10n.salesHistorySaleSummaryLine(sale.customerName ?? l10n.transactionDetailRetailCustomerFallback, sale.items.length.toString()),
                        style: TextStyle(fontSize: 12, color: context.textSecondary),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        isRefund
                            ? '-${formatPrice(sale.total)}'
                            : formatPrice(sale.keptAmount),
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: isRefund ? AppColors.error : context.textPrimary,
                        ),
                      ),
                      Row(
                        children: [
                          Icon(_paymentIcon(), size: 14, color: context.textSecondary),
                          const SizedBox(width: 4),
                          Text(
                            isRefund
                                ? l10n.refund
                                : sale.isPartlyReturned
                                    ? l10n.partiallyReturned
                                    : _paymentLabel(context),
                            style: TextStyle(
                              fontSize: 12,
                              color: isRefund ? AppColors.error : context.textSecondary,
                            )),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

