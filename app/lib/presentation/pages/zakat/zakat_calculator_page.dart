import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../../core/utils/money.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/constants/app_constants.dart';
import '../../../domain/entities/zakat_calculation.dart';
import '../../blocs/store/store_bloc.dart';
import '../../blocs/store/store_state.dart';
import '../../blocs/zakat/zakat_bloc.dart';
import '../../blocs/zakat/zakat_event.dart';
import '../../blocs/zakat/zakat_state.dart';
import '../../l10n/app_message_l10n.dart';
import '../../widgets/common/app_error_widget.dart';
import '../../widgets/common/app_snackbar.dart';
import 'package:dukonpro/l10n/app_localizations.dart';

class ZakatCalculatorPage extends StatefulWidget {
  final String storeId;
  const ZakatCalculatorPage({super.key, required this.storeId});
  @override
  State<ZakatCalculatorPage> createState() => _ZakatCalculatorPageState();
}

class _ZakatCalculatorPageState extends State<ZakatCalculatorPage> {
  /// Kept on screen when a payment fails.
  ZakatCalculation? _calculation;

  /// The same for every try at one payment: the first may have been recorded
  /// with only its answer lost.
  String _paymentId = const Uuid().v4();

  String _formatPrice(double value, String currency) {
    return '${formatMoney(value)} $currency';
  }

  @override
  void initState() {
    super.initState();
    _loadCalculation();
  }

  void _loadCalculation() {
    context.read<ZakatBloc>().add(ZakatCalculateRequested(storeId: widget.storeId));
  }

  // ZakatBloc is shared with ZakatSettingsPage/ZakatHistoryPage. A bare
  // context.push left this page mounted underneath with whatever state the
  // pushed page's own actions left the shared bloc in (e.g.
  // ZakatSettingsLoaded from tapping "Обновить" on the gold rate) — this
  // page's BlocConsumer doesn't recognize that state and falls through to
  // a blank screen on return (found during the 2026-09-21 manual QA pass;
  // same root-cause class as the Staff/Debts/Payroll reload fixes
  // elsewhere in this app). Re-request the calculation once the pushed
  // route returns, regardless of what it left the shared bloc's state as.
  Future<void> _openSettings() async {
    await context.push('/zakat/settings', extra: widget.storeId);
    if (mounted) _loadCalculation();
  }

  Future<void> _openHistory() async {
    await context.push('/zakat/history', extra: widget.storeId);
    if (mounted) _loadCalculation();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final storeState = context.watch<StoreBloc>().state;
    final currency = (storeState is StoreLoaded && storeState.selectedStore != null)
        ? storeState.selectedStore!.currency
        : 'TJS';
    return Scaffold(
      backgroundColor: context.bg,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 8, 0),
              child: Row(
                children: [
                  IconButton(
                    tooltip: l10n.back,
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => context.pop(),
                  ),
                  Text(l10n.zakatCalculator,
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                  const Spacer(),
                  IconButton(
                    tooltip: l10n.zakatSettings,
                    icon: Icon(Icons.settings_outlined, color: context.textSecondary),
                    onPressed: _openSettings,
                  ),
                  IconButton(
                    tooltip: l10n.a11yCalculationHistory,
                    icon: Icon(Icons.list_alt_outlined, color: context.textSecondary),
                    onPressed: _openHistory,
                  ),
                ],
              ),
            ),

            // Content
            Expanded(
              child: BlocConsumer<ZakatBloc, ZakatState>(
                listener: (context, state) {
                  if (state is ZakatCalculated) {
                    _calculation = state.calculation;
                  }
                  if (state is ZakatActionSuccess) {
                    _paymentId = const Uuid().v4();
                    AppSnackbar.success(context, state.message.resolve(l10n));
                    context.read<ZakatBloc>().add(ZakatCalculateRequested(storeId: widget.storeId));
                  }
                  if (state is ZakatError) {
                    AppSnackbar.error(context, state.message.resolve(l10n));
                  }
                },
                builder: (context, state) {
                  if (state is ZakatLoading) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final calc = state is ZakatCalculated
                      ? state.calculation
                      : state is ZakatError
                          ? _calculation
                          : null;
                  if (calc == null && state is ZakatError) {
                    return AppErrorWidget(
                      message: state.message.resolve(l10n),
                      onRetry: _loadCalculation,
                    );
                  }
                  if (calc != null) {
                    final totalAssets = calc.stockValue + calc.cashOnHand + calc.receivables;

                    return ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        // Info banner
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: context.infoBg,
                            borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                            border: Border(left: BorderSide(color: AppColors.info, width: 3)),
                          ),
                          child: Text(
                            l10n.zakatCalculatorInfoBanner(calc.zakatRate.toStringAsFixed(1)),
                            style: const TextStyle(fontSize: 12, color: AppColors.info),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Assets section
                        Row(
                          children: [
                            Text(l10n.zakatCalculatorAssetsSection,
                              style: TextStyle(fontSize: 12, color: context.textSecondary, fontWeight: FontWeight.w600)),
                            const Spacer(),
                            Text(_formatPrice(totalAssets, currency),
                              style: const TextStyle(fontSize: 14, color: AppColors.primary, fontWeight: FontWeight.w600)),
                          ],
                        ),
                        const SizedBox(height: 8),

                        // Stock value card
                        _buildAssetCard(
                          icon: Icons.inventory_2_outlined,
                          title: l10n.zakatCalculatorStockValueLabel,
                          amount: calc.stockValue,
                          currency: currency,
                          subtitle: l10n.zakatCalculatorAutoFromCatalog,
                          badge: l10n.zakatCalculatorAutoBadge,
                        ),
                        const SizedBox(height: 8),

                        if (calc.cashOnHand > 0) ...[
                          _buildAssetCard(
                            icon: Icons.payments_outlined,
                            title: l10n.zakatSettingsCashOnHandLabel,
                            amount: calc.cashOnHand,
                            currency: currency,
                            subtitle: l10n.zakatSettings,
                          ),
                          const SizedBox(height: 8),
                        ],

                        // Receivables card
                        _buildAssetCard(
                          icon: Icons.people_outlined,
                          title: l10n.receivables,
                          amount: calc.receivables,
                          currency: currency,
                          subtitle: l10n.customerDebts,
                          badge: l10n.zakatCalculatorAutoBadge,
                        ),
                        const SizedBox(height: 20),

                        // Deductions section
                        Row(
                          children: [
                            Text(l10n.zakatCalculatorDeductionsSection,
                              style: TextStyle(fontSize: 12, color: context.textSecondary, fontWeight: FontWeight.w600)),
                            const Spacer(),
                            Text('-${_formatPrice(calc.payables, currency)}',
                              style: const TextStyle(fontSize: 14, color: AppColors.error, fontWeight: FontWeight.w600)),
                          ],
                        ),
                        const SizedBox(height: 8),

                        _buildAssetCard(
                          icon: Icons.remove_circle_outline,
                          iconColor: AppColors.error,
                          title: l10n.zakatCalculatorSupplierDebtsLabel,
                          amount: calc.payables,
                          currency: currency,
                          amountColor: AppColors.error,
                          amountPrefix: '-',
                          subtitle: l10n.zakatCalculatorAutoFromSupplierModule,
                          badge: l10n.zakatCalculatorAutoBadge,
                        ),
                        const SizedBox(height: 20),

                        // Dashed divider
                        CustomPaint(
                          painter: _DashedLinePainter(context.border),
                          size: const Size(double.infinity, 1),
                        ),
                        const SizedBox(height: 16),

                        // Totals card
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: context.surface,
                            borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                          ),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(l10n.zakatCalculatorTaxableAmountLabel,
                                    style: TextStyle(fontSize: 14, color: context.textSecondary)),
                                  Text(_formatPrice(calc.netAssets, currency),
                                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(l10n.zakatCalculatorNisabLabel,
                                    style: TextStyle(fontSize: 14, color: context.textSecondary)),
                                  Row(
                                    children: [
                                      Text(_formatPrice(calc.nisabAmount, currency),
                                        style: const TextStyle(fontSize: 14)),
                                      if (calc.isAboveNisab) ...[
                                        const SizedBox(width: 6),
                                        const Icon(Icons.check_circle, size: 14, color: AppColors.success),
                                        const SizedBox(width: 2),
                                        Text(l10n.zakatCalculatorNisabExceededBadge,
                                          style: const TextStyle(fontSize: 12, color: AppColors.success)),
                                      ],
                                    ],
                                  ),
                                ],
                              ),
                              const Divider(height: 24),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(l10n.zakatCalculatorZakatAmountLabel(calc.zakatRate.toStringAsFixed(1)),
                                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                                  Text(_formatPrice(calc.zakatDue, currency),
                                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: AppColors.primary)),
                                ],
                              ),
                            ],
                          ),
                        ),

                        if (!calc.isAboveNisab) ...[
                          // A nisab of 0 means it was never configured, not
                          // that the assets fall short of it — the backend
                          // deliberately declines to compute zakat without a
                          // threshold. Saying "below the nisab" there asserts
                          // a comparison that never happened.
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: context.warningBg,
                              borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.info_outline, size: 18, color: AppColors.warning),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    calc.nisabAmount > 0
                                        ? l10n.belowNisabNotice
                                        : l10n.nisabNotConfiguredNotice,
                                    style: const TextStyle(fontSize: 13, color: AppColors.warning)),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 24),

                        // Pay button
                        if (calc.isAboveNisab && calc.zakatDue > 0)
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: ElevatedButton(
                              onPressed: () {
                                context.read<ZakatBloc>().add(ZakatPaymentSubmitted(
                                  storeId: widget.storeId,
                                  data: {
                                    'amount': calc.zakatDue,
                                    'totalAssets': calc.netAssets,
                                    'zakatDue': calc.zakatDue,
                                    'localId': _paymentId,
                                  },
                                ));
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: AppColors.onPrimary,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppConstants.radiusMd)),
                              ),
                              child: Text(l10n.zakatCalculatorMarkPaidButton,
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                            ),
                          ),
                        const SizedBox(height: 12),

                        // Share button
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: OutlinedButton.icon(
                            onPressed: () {
                              Share.share(l10n.zakatCalculatorShareText(
                                calc.zakatDue.toStringAsFixed(2),
                                calc.nisabAmount.toStringAsFixed(2),
                                calc.netAssets.toStringAsFixed(2),
                              ));
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.primary,
                              side: const BorderSide(color: AppColors.primary),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppConstants.radiusMd)),
                            ),
                            icon: const Icon(Icons.share_outlined, size: 18),
                            label: Text(l10n.zakatCalculatorShareButton,
                              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                          ),
                        ),
                        const SizedBox(height: 16),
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
    );
  }

  Widget _buildAssetCard({
    required IconData icon,
    required String title,
    required double amount,
    required String currency,
    String? subtitle,
    String? badge,
    Color? iconColor,
    Color? amountColor,
    String amountPrefix = '',
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.surface,
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: (iconColor ?? AppColors.primary).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppConstants.radiusMd),
            ),
            child: Icon(icon, color: iconColor ?? AppColors.primary, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    // Flexible, not a bare Text: nothing in this row could
                    // shrink, so a long title ("Дебиторская задолженность")
                    // plus the badge overflowed the card by a few pixels.
                    Flexible(
                      child: Text(
                        title,
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w500),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (badge != null) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                        decoration: BoxDecoration(
                          color: AppColors.success.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                        ),
                        child: Text(badge,
                          style: const TextStyle(fontSize: 12, color: AppColors.success, fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ],
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(subtitle, style: TextStyle(fontSize: 12, color: context.textSecondary)),
                ],
              ],
            ),
          ),
          Text('$amountPrefix${_formatPrice(amount, currency)}',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: amountColor)),
        ],
      ),
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  final Color color;
  const _DashedLinePainter(this.color);
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    const dashWidth = 6.0;
    const dashSpace = 4.0;
    double x = 0;
    while (x < size.width) {
      canvas.drawLine(Offset(x, 0), Offset(x + dashWidth, 0), paint);
      x += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
