import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/utils/money.dart';
import '../../../domain/entities/shift.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/constants/app_constants.dart';
import '../../blocs/shift/shift_bloc.dart';
import '../../blocs/shift/shift_event.dart';
import '../../blocs/shift/shift_state.dart';
import '../../l10n/app_message_l10n.dart';
import '../../widgets/common/app_empty_state.dart';
import '../../widgets/common/app_error_widget.dart';
import '../../widgets/common/app_snackbar.dart';
import '../../widgets/common/app_text_field.dart';
import 'package:dukonpro/l10n/app_localizations.dart';
import '../../l10n/count_words_l10n.dart';

class ShiftsPage extends StatefulWidget {
  final String storeId;
  const ShiftsPage({super.key, required this.storeId});
  @override
  State<ShiftsPage> createState() => _ShiftsPageState();
}

class _ShiftsPageState extends State<ShiftsPage> {
  String _formatPrice(double value) {
    return '${formatMoney(value)} TJS';
  }

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    context.read<ShiftBloc>().add(LoadCurrentShift(storeId: widget.storeId));
    context.read<ShiftBloc>().add(LoadShifts(storeId: widget.storeId));
  }

  /// The report is loaded into the same bloc, so the shifts are asked for
  /// again once it is closed.
  Future<void> _openZReport(String shiftId) async {
    await context.push('/shifts/$shiftId/z-report', extra: widget.storeId);
    if (mounted) _loadData();
  }

  void _showCloseShiftDialog(ShiftModel currentShift) {
    showDialog<void>(
      context: context,
      builder: (_) => _CloseShiftDialog(
        onClose: (closingCash, withdrawn) =>
            context.read<ShiftBloc>().add(CloseShift(
          storeId: widget.storeId,
          shiftId: currentShift.id,
          closingCash: closingCash,
          cashWithdrawals: withdrawn,
        )),
      ),
    );
  }

  String _formatDuration(DateTime start) {
    final now = DateTime.now();
    final diff = now.difference(start);
    final hours = diff.inHours;
    final minutes = diff.inMinutes % 60;
    return AppLocalizations.of(context)!.shiftsDurationFormat(hours.toString(), minutes.toString());
  }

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
              padding: const EdgeInsets.fromLTRB(4, 4, 8, 0),
              child: Row(
                children: [
                  IconButton(icon: const Icon(Icons.arrow_back), tooltip: l10n.back, onPressed: () => context.pop()),
                  Text(l10n.shifts,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                  const Spacer(),
                  BlocBuilder<ShiftBloc, ShiftState>(
                    builder: (context, state) {
                      if (state is ShiftLoaded && state.currentShift == null) {
                        return IntrinsicWidth(
                          child: OutlinedButton(
                            onPressed: () => context.push('/shifts/open', extra: widget.storeId),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.primary,
                              side: const BorderSide(color: AppColors.primary),
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppConstants.radiusSm)),
                            ),
                            child: Text(l10n.openShift, style: const TextStyle(fontSize: 13)),
                          ),
                        );
                      }
                      return const SizedBox.shrink();
                    },
                  ),
                ],
              ),
            ),

            // Content
            Expanded(
              child: BlocConsumer<ShiftBloc, ShiftState>(
                listener: (context, state) {
                  if (state is ShiftOpened) {
                    AppSnackbar.success(context, l10n.snackShiftOpened);
                    _loadData();
                  }
                  if (state is ShiftClosed) {
                    AppSnackbar.success(context, l10n.snackShiftClosed);
                    _openZReport(state.shift.id);
                  }
                  if (state is ShiftError) {
                    AppSnackbar.error(context, state.message.resolve(l10n));
                  }
                },
                builder: (context, state) {
                  if (state is ShiftLoading) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (state is ShiftLoaded) {
                    return RefreshIndicator(
                      onRefresh: () async => _loadData(),
                      child: ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          // Current shift card
                          if (state.currentShift != null) ...[
                            _buildCurrentShiftCard(state.currentShift!),
                            const SizedBox(height: 20),
                          ],
                          // History
                          if (state.shifts.isNotEmpty) ...[
                            Text(l10n.shiftHistory,
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                            const SizedBox(height: 8),
                            ...state.shifts.map((shift) => _buildShiftHistoryCard(shift)),
                          ],
                          if (state.currentShift == null && state.shifts.isEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 60),
                              child: AppEmptyState(
                                icon: Icons.access_time,
                                title: l10n.noShifts,
                                subtitle: l10n.shiftsEmptySubtitle,
                              ),
                            ),
                        ],
                      ),
                    );
                  }
                  if (state is ShiftError) {
                    return AppErrorWidget(
                      message: state.message.resolve(l10n),
                      onRetry: _loadData,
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

  Widget _buildCurrentShiftCard(ShiftModel shift) {
    final l10n = AppLocalizations.of(context)!;
    final timeFormat = DateFormat('HH:mm');
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.surface,
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
        border: const Border(left: BorderSide(color: AppColors.success, width: 4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(l10n.currentShift,
                style: const TextStyle(fontSize: 12, color: AppColors.success, fontWeight: FontWeight.w500)),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                ),
                child: Text(l10n.shiftsActiveStatus,
                  style: const TextStyle(fontSize: 12, color: AppColors.success, fontWeight: FontWeight.w500)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(l10n.shiftsCashierLine(shift.staffName ?? l10n.shiftsUnknownCashier),
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(l10n.shiftsOpenedLine(timeFormat.format(shift.openedAt), _formatDuration(shift.openedAt)),
            style: TextStyle(fontSize: 13, color: context.textSecondary)),
          const SizedBox(height: 4),
          Text(l10n.shiftsSalesLine(shift.salesCount.toString(), _formatPrice(shift.salesTotal)),
            style: const TextStyle(fontSize: 13)),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => _showCloseShiftDialog(shift),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.warning,
                side: const BorderSide(color: AppColors.warning),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppConstants.radiusMd)),
              ),
              child: Text(l10n.closeShift, style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShiftHistoryCard(ShiftModel shift) {
    final l10n = AppLocalizations.of(context)!;
    final dateFormat = DateFormat('dd.MM');
    final timeFormat = DateFormat('HH:mm');

    return Semantics(
      label: l10n.a11yOpenZReport,
      button: true,
      child: GestureDetector(
      onTap: () => _openZReport(shift.id),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: context.surface,
          borderRadius: BorderRadius.circular(AppConstants.radiusLg),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(dateFormat.format(shift.openedAt),
                        style: TextStyle(fontSize: 13, color: context.textSecondary)),
                      const SizedBox(width: 8),
                      Text(shift.staffName ?? '—',
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.shiftsHistoryRowLine(
                      timeFormat.format(shift.openedAt),
                      shift.closedAt != null ? timeFormat.format(shift.closedAt!) : '...',
                      shift.salesCount.toString(),
                      saleWord(l10n, shift.salesCount),
                      _formatPrice(shift.salesTotal),
                    ),
                    style: TextStyle(fontSize: 12, color: context.textSecondary),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: shift.closedAt != null
                    ? AppColors.success.withValues(alpha: 0.12)
                    : AppColors.warning.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppConstants.radiusMd),
              ),
              child: Text(
                shift.closedAt != null ? l10n.shiftsClosedStatus : l10n.shiftsOpenStatus,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: shift.closedAt != null ? AppColors.success : AppColors.warning,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
    );
  }
}

class _CloseShiftDialog extends StatefulWidget {
  final void Function(double closingCash, double withdrawn) onClose;
  const _CloseShiftDialog({required this.onClose});

  @override
  State<_CloseShiftDialog> createState() => _CloseShiftDialogState();
}

class _CloseShiftDialogState extends State<_CloseShiftDialog> {
  final _formKey = GlobalKey<FormState>();
  final _cash = TextEditingController();
  final _withdrawn = TextEditingController();

  @override
  void dispose() {
    _cash.dispose();
    _withdrawn.dispose();
    super.dispose();
  }

  String? _amountError(String text) {
    final l10n = AppLocalizations.of(context)!;
    final amount = tryParseAmount(text);
    if (amount == null) return l10n.invalidAmount;
    if (amount < 0) return l10n.shiftsCashAmountNegative;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(l10n.closeShift),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l10n.shiftsCloseCashPrompt),
              const SizedBox(height: 12),
              AppTextField(
                controller: _cash,
                label: l10n.shiftsCashAmountLabel,
                prefixIcon: Icons.attach_money,
                keyboardType: TextInputType.number,
                validator: (v) => v == null || v.isEmpty
                    ? l10n.amountRequired
                    : _amountError(v),
              ),
              const SizedBox(height: 12),
              AppTextField(
                controller: _withdrawn,
                label: l10n.shiftsWithdrawalsLabel,
                hint: '0',
                prefixIcon: Icons.outbox_outlined,
                keyboardType: TextInputType.number,
                validator: (v) =>
                    v == null || v.isEmpty ? null : _amountError(v),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        ElevatedButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            widget.onClose(
              roundMoney(tryParseAmount(_cash.text)!),
              parseMoneyInput(_withdrawn.text),
            );
            Navigator.pop(context);
          },
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
          child: Text(l10n.close, style: const TextStyle(color: AppColors.onPrimary)),
        ),
      ],
    );
  }
}
