import 'package:flutter/material.dart';
import '../../../core/utils/money.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/constants/app_constants.dart';
import '../../../domain/entities/shift.dart';
import '../common/app_card.dart';
import 'package:dukonpro/l10n/app_localizations.dart';
import '../../l10n/count_words_l10n.dart';

class ShiftCard extends StatelessWidget {
  final ShiftModel shift;
  final VoidCallback? onTap;

  /// Optional clock for deterministic golden tests. Defaults to [DateTime.now].
  final DateTime Function()? now;

  const ShiftCard({
    super.key,
    required this.shift,
    this.onTap,
    this.now,
  });

  String _formatDateTime(DateTime dt) {
    return '${dt.day.toString().padLeft(2, '0')}.${dt.month.toString().padLeft(2, '0')}.${dt.year} '
        '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  String _formatDuration(AppLocalizations l10n, DateTime open, DateTime? close) {
    final end = close ?? (now ?? DateTime.now)();
    final diff = end.difference(open);
    final hours = diff.inHours;
    final minutes = diff.inMinutes.remainder(60);
    return l10n.shiftsDurationFormat('$hours', '$minutes');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isOpen = shift.status == 'OPEN';

    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: (isOpen ? AppColors.success : context.textSecondary).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                ),
                child: Icon(
                  isOpen ? Icons.access_time : Icons.check_circle_outline,
                  color: isOpen ? AppColors.success : context.textSecondary,
                  size: 20,
                ),
              ),
              const SizedBox(width: AppConstants.spacingMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            shift.staffName ?? l10n.unknownStaffLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                          ),
                        ),
                        const SizedBox(width: AppConstants.spacingSm),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: (isOpen ? AppColors.success : AppColors.disabled).withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                          ),
                          child: Text(
                            isOpen ? l10n.shiftsOpenStatus : l10n.shiftCardClosedStatus,
                            style: TextStyle(
                              color: isOpen ? AppColors.success : context.textSecondary,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${_formatDateTime(shift.openedAt)} - ${_formatDuration(l10n, shift.openedAt, shift.closedAt)}',
                      style: TextStyle(fontSize: 12, color: context.textSecondary),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${formatMoney(shift.salesTotal)} TJS',
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                  Text(
                    l10n.shiftCardSalesCountLine('${shift.salesCount}',
                        saleWord(l10n, shift.salesCount)),
                    style: TextStyle(fontSize: 12, color: context.textSecondary),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
