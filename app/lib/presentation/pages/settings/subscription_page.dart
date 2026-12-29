import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../../core/utils/money.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/constants/app_constants.dart';
import '../../blocs/subscription/subscription_bloc.dart';
import '../../blocs/subscription/subscription_event.dart';
import '../../blocs/subscription/subscription_state.dart';
import '../../blocs/store/store_bloc.dart';
import '../../blocs/store/store_state.dart';
import '../../l10n/app_message_l10n.dart';
import '../../widgets/common/app_snackbar.dart';
import 'payment_status.dart';
import 'subscription_status.dart';
import 'package:dukonpro/l10n/app_localizations.dart';

// ─── Plan metadata ────────────────────────────────────────────────────────────

class _PlanMeta {
  final String key;
  final String label;

  const _PlanMeta({required this.key, required this.label});
}

// Display order and labels only — price, limits and the discount-gated
// feature flags all come from `SubscriptionLoaded.availablePlans`, server
// data for THIS merchant (see SubscriptionPlanOption). `label` values
// ('Старт'/'Бизнес'/'Премиум') stay as literal proper nouns (tariff brand
// names) — see tool/i18n-allowlist.txt.
const List<_PlanMeta> _planOrder = [
  _PlanMeta(key: 'START', label: 'Старт'),
  _PlanMeta(key: 'BUSINESS', label: 'Бизнес'),
  _PlanMeta(key: 'PREMIUM', label: 'Премиум'),
];

// A numeric limit renders as the server's own "unlimited" convention — `-1`
// — rather than as the number itself. Used for products, staff and
// discounts alike: all three are plain `int` limits with the same
// convention, so one helper covers them rather than three copies of the
// same ternary.
String _limitLine(
  int value,
  String Function(String) line,
  AppLocalizations l10n,
) => value == -1 ? l10n.subscriptionFeatureUnlimited : line('$value');

// The feature bullets that are not a number from the plan config: selected
// per plan, as they were before this branch. Unlike the deleted
// subscriptionFeatureStores1/3/5, none of these advertise a limit the server
// does not enforce.
List<String> _planCopyFeatures(String planKey, AppLocalizations l10n) =>
    switch (planKey) {
      'START' => [
        l10n.subscriptionFeatureSalesReport,
        l10n.subscriptionFeatureCurrencies,
      ],
      'BUSINESS' => [
        l10n.subscriptionFeatureAllReports,
        l10n.settingsTileTelegramBot,
        l10n.deliveryListTitle,
        l10n.inventoryTitle,
      ],
      'PREMIUM' => [
        l10n.subscriptionFeatureExportPdfExcel,
        l10n.subscriptionFeaturePrioritySupport,
      ],
      _ => const [],
    };

// All bullets for one plan card: the three server-sourced limits first, then
// the plan's authored copy. Order doesn't carry meaning beyond readability —
// nothing downstream depends on it.
List<String> _planFeatureLines(
  SubscriptionPlanOption option,
  AppLocalizations l10n,
) => [
  _limitLine(option.maxProducts, l10n.subscriptionFeatureProductsLine, l10n),
  _limitLine(option.maxStaff, l10n.subscriptionFeatureStaffLine, l10n),
  _limitLine(option.maxDiscounts, l10n.subscriptionFeatureDiscountsLine, l10n),
  ..._planCopyFeatures(option.plan, l10n),
];

// ─── Page ─────────────────────────────────────────────────────────────────────

class SubscriptionPage extends StatefulWidget {
  const SubscriptionPage({super.key});

  @override
  State<SubscriptionPage> createState() => _SubscriptionPageState();
}

class _SubscriptionPageState extends State<SubscriptionPage> {
  String? _storeId;

  @override
  void initState() {
    super.initState();
    final storeState = context.read<StoreBloc>().state;
    if (storeState is StoreLoaded) {
      _storeId = storeState.selectedStore?.id;
    }
    if (_storeId != null) {
      context.read<SubscriptionBloc>().add(
        SubscriptionLoadRequested(storeId: _storeId!),
      );
    }
  }

  // ─── Status helpers ──────────────────────────────────────────────────────

  // Both switches are exhaustive over SubscriptionStatusKind with no `default`,
  // so a value added to the enum fails the build instead of silently taking a
  // neutral grey and printing its own name. `_statusLabel`'s old `default:`
  // returned the raw status, which is how PAST_DUE reached a merchant's screen
  // in Latin capitals.
  Color _statusColor(String status) => switch (subscriptionStatusKind(status)) {
    SubscriptionStatusKind.active => AppColors.success,
    SubscriptionStatusKind.trial => AppColors.info,
    // PAST_DUE shares EXPIRED's error colour rather than CANCELLED's muted
    // one: it is a problem the merchant has to act on, not a settled end
    // state.
    SubscriptionStatusKind.pastDue => AppColors.error,
    SubscriptionStatusKind.expired => AppColors.error,
    SubscriptionStatusKind.cancelled => context.textMuted,
    SubscriptionStatusKind.unknown => context.textMuted,
  };

  String _statusLabel(String status) {
    final l10n = AppLocalizations.of(context)!;
    return switch (subscriptionStatusKind(status)) {
      SubscriptionStatusKind.active => l10n.subscriptionActiveStatus,
      SubscriptionStatusKind.trial => l10n.subscriptionTrialStatus,
      SubscriptionStatusKind.pastDue => l10n.subscriptionPastDueStatus,
      SubscriptionStatusKind.expired => l10n.subscriptionExpiredStatus,
      SubscriptionStatusKind.cancelled => l10n.cancelled,
      SubscriptionStatusKind.unknown => l10n.subscriptionUnknownStatus,
    };
  }

  String _planLabel(String plan) {
    switch (plan) {
      case 'START':
        return 'Старт';
      case 'BUSINESS':
        return 'Бизнес';
      case 'PREMIUM':
        return 'Премиум';
      default:
        return plan;
    }
  }

  // ─── Payment flow ─────────────────────────────────────────────────────────

  void _onSelectPlan(String planKey, String planLabel, String priceLine) {
    if (_storeId == null) return;
    final state = context.read<SubscriptionBloc>().state;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _PaymentMethodSheet(
        planKey: planKey,
        planLabel: planLabel,
        priceLine: priceLine,
        storeId: _storeId!,
        bloc: context.read<SubscriptionBloc>(),
        details: state is SubscriptionLoaded ? state.paymentDetails : null,
      ),
    );
  }

  // ─── Build helpers ────────────────────────────────────────────────────────

  Widget _buildCurrentPlanCard(SubscriptionLoaded state) {
    final isExpired = state.isExpired;
    final gradient = isExpired
        ? const LinearGradient(
            colors: [Color(0xFF757575), Color(0xFF9E9E9E)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          )
        : const LinearGradient(
            colors: [AppColors.gradientStart, AppColors.gradientEnd],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          );

    String expiryText = '';
    if (state.status == 'TRIAL' && state.trialDaysLeft != null) {
      expiryText = AppLocalizations.of(
        context,
      )!.subscriptionTrialDaysLeftLine('${state.trialDaysLeft}');
    } else if (state.expiresAt != null) {
      final formatted = DateFormat('dd.MM.yyyy').format(state.expiresAt!);
      expiryText = AppLocalizations.of(
        context,
      )!.subscriptionExpiryUntilLine(formatted);
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.workspace_premium,
                color: Colors.amber,
                size: 28,
              ),
              const SizedBox(width: 10),
              Text(
                _planLabel(state.plan),
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  letterSpacing: 1.2,
                ),
              ),
              const Spacer(),
              // Status badge
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: _statusColor(state.status).withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(AppConstants.radiusXl),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.4),
                    width: 1,
                  ),
                ),
                child: Text(
                  _statusLabel(state.status),
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          if (expiryText.isNotEmpty) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(
                  Icons.calendar_today_outlined,
                  color: Colors.white70,
                  size: 14,
                ),
                const SizedBox(width: 6),
                Text(
                  expiryText,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
          if ((state.adminDiscount ?? 0) > 0) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.amber.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(AppConstants.radiusXl),
              ),
              child: Text(
                AppLocalizations.of(context)!.subscriptionAdminDiscountBadge(
                  state.adminDiscount!.toStringAsFixed(0),
                ),
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPendingBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: context.warningBg,
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          const Text('⏳', style: TextStyle(fontSize: 16)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              AppLocalizations.of(context)!.subscriptionPendingBannerText,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.warning,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlanCard(
    SubscriptionPlanOption option,
    String label,
    bool isCurrent,
    SubscriptionLoaded state,
    AppLocalizations l10n,
  ) {
    final priceLine = l10n.subscriptionPriceLine(
      option.price.toStringAsFixed(0),
    );
    final features = _planFeatureLines(option, l10n);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
        border: Border.all(
          color: isCurrent
              ? AppColors.primary
              : Theme.of(context).colorScheme.outline.withValues(alpha: 0.2),
          width: isCurrent ? 2 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: isCurrent ? AppColors.primary : null,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        priceLine,
                        style: TextStyle(
                          fontSize: 13,
                          color: context.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isCurrent)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(
                        AppConstants.radiusXl,
                      ),
                    ),
                    child: Text(
                      l10n.subscriptionCurrentPlanBadge,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  )
                else
                  ElevatedButton(
                    onPressed: () =>
                        _onSelectPlan(option.plan, label, priceLine),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppConstants.radiusMd,
                        ),
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      l10n.subscriptionSelectPlanButton,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            ...features.map(
              (f) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    const Icon(
                      Icons.check_circle_rounded,
                      size: 15,
                      color: AppColors.success,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        f,
                        style: TextStyle(
                          fontSize: 13,
                          color: context.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Shown instead of the plan cards when `availablePlans` is empty: a merchant
  // could be charged a price this screen never verified with the server, so
  // an empty list renders no price at all — not a hardcoded fallback card.
  Widget _buildPlansUnavailable(AppLocalizations l10n) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.noData, style: TextStyle(color: context.textSecondary)),
            const SizedBox(height: 12),
            if (_storeId != null)
              TextButton(
                onPressed: () => context.read<SubscriptionBloc>().add(
                  SubscriptionLoadRequested(storeId: _storeId!),
                ),
                child: Text(l10n.retry),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentHistory(
    List<PaymentRecord> payments,
    AppLocalizations l10n,
  ) {
    if (payments.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.paymentHistory,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: context.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        ...payments.map((p) => _buildPaymentTile(p)),
      ],
    );
  }

  Widget _buildPaymentTile(PaymentRecord payment) {
    final l10n = AppLocalizations.of(context)!;
    // Switching on the mapped kind rather than the raw string: the raw switch
    // tested for 'CONFIRMED', which PaymentStatus does not contain, so every
    // APPROVED payment landed in the default branch and read as pending.
    final (Color statusColor, String statusLabel) = switch (paymentStatusKind(
      payment.status,
    )) {
      PaymentStatusKind.approved => (
        AppColors.success,
        l10n.subscriptionPaymentConfirmedStatus,
      ),
      PaymentStatusKind.rejected => (
        AppColors.error,
        l10n.subscriptionPaymentRejectedStatus,
      ),
      PaymentStatusKind.pending => (
        AppColors.warning,
        l10n.subscriptionPaymentPendingStatus,
      ),
      PaymentStatusKind.failed => (
        AppColors.error,
        l10n.subscriptionPaymentFailedStatus,
      ),
      PaymentStatusKind.refunded => (
        AppColors.info,
        l10n.subscriptionPaymentRefundedStatus,
      ),
      PaymentStatusKind.unknown => (
        context.textSecondary,
        l10n.subscriptionPaymentUnknownStatus,
      ),
    };

    return Semantics(
      label: AppLocalizations.of(context)!.a11yPaymentOf(statusLabel),
      button: true,
      child: GestureDetector(
        onTap: () => _showPaymentDetail(payment),
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(AppConstants.radiusMd),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // There is no plan to title this with — the Payment model
                    // has no such column, which is why this slot rendered
                    // empty for every row. The date is the row's identity.
                    Text(
                      DateFormat('dd.MM.yyyy HH:mm').format(payment.createdAt),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (payment.adminNote != null &&
                        payment.adminNote!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        payment.adminNote!,
                        style: TextStyle(
                          fontSize: 12,
                          color: context.textMuted,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${formatMoney(payment.amount)} TJS',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: context.bg,
                          borderRadius: BorderRadius.circular(
                            AppConstants.radiusSm,
                          ),
                        ),
                        child: Text(
                          payment.method == 'CARD'
                              ? AppLocalizations.of(context)!.card
                              : AppLocalizations.of(context)!.cash,
                          style: TextStyle(
                            fontSize: 12,
                            color: context.textSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(
                            AppConstants.radiusSm,
                          ),
                        ),
                        child: Text(
                          statusLabel,
                          style: TextStyle(
                            fontSize: 12,
                            color: statusColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showPaymentDetail(PaymentRecord payment) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          AppLocalizations.of(ctx)!.subscriptionPaymentDialogTitle(
            DateFormat('dd.MM.yyyy').format(payment.createdAt),
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppLocalizations.of(ctx)!.subscriptionPaymentAmountLine(
                payment.amount.toStringAsFixed(0),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              AppLocalizations.of(ctx)!.subscriptionPaymentMethodLine(
                payment.method == 'CARD'
                    ? AppLocalizations.of(ctx)!.subscriptionCardTransferMethod
                    : AppLocalizations.of(ctx)!.cash,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              AppLocalizations.of(
                ctx,
              )!.subscriptionPaymentStatusLine(payment.status),
            ),
            const SizedBox(height: 6),
            Text(
              AppLocalizations.of(ctx)!.subscriptionPaymentDateLine(
                DateFormat('dd.MM.yyyy HH:mm').format(payment.createdAt),
              ),
            ),
            if (payment.adminNote != null && payment.adminNote!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                AppLocalizations.of(
                  ctx,
                )!.subscriptionAdminNoteLine(payment.adminNote!),
              ),
            ],
            if (payment.receiptUrl != null &&
                payment.receiptUrl!.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                AppLocalizations.of(ctx)!.subscriptionReceiptLabel,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                child: Image.network(
                  payment.receiptUrl!,
                  height: 200,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (ctx2, err, st) => Text(
                    AppLocalizations.of(
                      ctx,
                    )!.subscriptionReceiptImageUnavailable,
                    style: TextStyle(color: context.textMuted),
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(AppLocalizations.of(ctx)!.close),
          ),
        ],
      ),
    );
  }

  // ─── Main build ──────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return BlocListener<SubscriptionBloc, SubscriptionState>(
      listener: (context, state) {
        if (state is SubscriptionActionSuccess) {
          AppSnackbar.success(context, state.message.resolve(l10n));
        }
        if (state is SubscriptionError) {
          AppSnackbar.error(context, state.message.resolve(l10n));
        }
      },
      child: Scaffold(
        backgroundColor: context.bg,
        appBar: AppBar(
          title: Text(l10n.settingsSectionSubscription),
          backgroundColor: Theme.of(context).colorScheme.surface,
          elevation: 0,
        ),
        body: BlocBuilder<SubscriptionBloc, SubscriptionState>(
          builder: (context, state) {
            if (state is SubscriptionLoading ||
                state is SubscriptionUploading) {
              return const Center(child: CircularProgressIndicator());
            }

            if (state is SubscriptionError) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      state.message.resolve(l10n),
                      style: const TextStyle(color: AppColors.error),
                    ),
                    const SizedBox(height: 16),
                    if (_storeId != null)
                      TextButton(
                        onPressed: () => context.read<SubscriptionBloc>().add(
                          SubscriptionLoadRequested(storeId: _storeId!),
                        ),
                        child: Text(l10n.retry),
                      ),
                  ],
                ),
              );
            }

            if (state is! SubscriptionLoaded) {
              return const Center(child: CircularProgressIndicator());
            }

            return RefreshIndicator(
              onRefresh: () async {
                if (_storeId != null) {
                  context.read<SubscriptionBloc>().add(
                    SubscriptionLoadRequested(storeId: _storeId!),
                  );
                }
              },
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Current plan card ──────────────────────────────
                    _buildCurrentPlanCard(state),
                    const SizedBox(height: 16),

                    // ── Pending payment banner ─────────────────────────
                    if (state.pendingPayment != null) ...[
                      _buildPendingBanner(),
                      const SizedBox(height: 16),
                    ],

                    // ── Plan selection ─────────────────────────────────
                    Text(
                      l10n.subscriptionPlansSectionTitle,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: context.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (state.availablePlans.isEmpty)
                      _buildPlansUnavailable(l10n)
                    else
                      for (final meta in _planOrder)
                        for (final option in state.availablePlans.where(
                          (o) => o.plan == meta.key,
                        ))
                          _buildPlanCard(
                            option,
                            meta.label,
                            meta.key == state.plan,
                            state,
                            l10n,
                          ),

                    const SizedBox(height: 8),

                    // ── Payment history ────────────────────────────────
                    _buildPaymentHistory(state.payments, l10n),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

// ─── Payment method bottom sheet ──────────────────────────────────────────────

class _PaymentMethodSheet extends StatefulWidget {
  final String planKey;
  final String planLabel;
  final String priceLine;
  final String storeId;
  final SubscriptionBloc bloc;
  final SubscriptionPaymentDetails? details;

  const _PaymentMethodSheet({
    required this.planKey,
    required this.planLabel,
    required this.priceLine,
    required this.storeId,
    required this.bloc,
    required this.details,
  });

  @override
  State<_PaymentMethodSheet> createState() => _PaymentMethodSheetState();
}

class _PaymentMethodSheetState extends State<_PaymentMethodSheet> {
  bool _showCardDetails = false;
  bool _uploading = false;

  Future<void> _pickAndUploadReceipt() async {
    final picker = ImagePicker();
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: Text(AppLocalizations.of(ctx)!.subscriptionCameraSource),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(AppLocalizations.of(ctx)!.subscriptionGallerySource),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );

    if (source == null) return;

    final picked = await picker.pickImage(source: source, imageQuality: 80);
    if (picked == null) return;

    if (!mounted) return;
    setState(() => _uploading = true);

    widget.bloc.add(
      SubscriptionReceiptUploaded(
        storeId: widget.storeId,
        plan: widget.planKey,
        paymentMethod: 'CARD',
        receiptPath: picked.path,
      ),
    );

    if (mounted) {
      Navigator.pop(context);
    }
  }

  void _submitCash() {
    widget.bloc.add(
      SubscriptionPlanChangeRequested(
        storeId: widget.storeId,
        plan: widget.planKey,
        paymentMethod: 'CASH',
      ),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final details = widget.details;
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: context.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            AppLocalizations.of(
              context,
            )!.subscriptionPaymentSheetTitle(widget.planLabel),
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            widget.priceLine,
            style: TextStyle(fontSize: 14, color: context.textSecondary),
          ),
          const SizedBox(height: 20),

          if (details == null || !_showCardDetails) ...[
            // Method selection
            if (details != null) ...[
              _MethodTile(
                icon: Icons.credit_card_outlined,
                label: AppLocalizations.of(
                  context,
                )!.subscriptionCardTransferMethod,
                onTap: () => setState(() => _showCardDetails = true),
              ),
              const SizedBox(height: 10),
            ],
            _MethodTile(
              icon: Icons.payments_outlined,
              label: AppLocalizations.of(context)!.cash,
              onTap: _submitCash,
            ),
          ] else ...[
            // Card details
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: context.bg,
                borderRadius: BorderRadius.circular(AppConstants.radiusMd),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppLocalizations.of(
                      context,
                    )!.subscriptionTransferDetailsTitle,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _CardDetailRow(
                    label: AppLocalizations.of(context)!.card,
                    value: details.card,
                  ),
                  if (details.recipient.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    _CardDetailRow(
                      label: AppLocalizations.of(
                        context,
                      )!.subscriptionRecipientLabel,
                      value: details.recipient,
                    ),
                  ],
                  if (details.bank.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    _CardDetailRow(
                      label:
                          AppLocalizations.of(context)!.subscriptionBankLabel,
                      value: details.bank,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _uploading ? null : _pickAndUploadReceipt,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                  ),
                ),
                icon: _uploading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.upload_outlined, size: 18),
                label: Text(
                  _uploading
                      ? AppLocalizations.of(context)!.loading
                      : AppLocalizations.of(
                          context,
                        )!.subscriptionUploadReceiptButton,
                ),
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => setState(() => _showCardDetails = false),
              child: Text(AppLocalizations.of(context)!.back),
            ),
          ],
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _MethodTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _MethodTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(AppConstants.radiusMd),
          border: Border.all(
            color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.2),
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.primary, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: context.textMuted),
          ],
        ),
      ),
    );
  }
}

class _CardDetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _CardDetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 90,
          child: Text(
            label,
            style: TextStyle(fontSize: 12, color: context.textSecondary),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}
