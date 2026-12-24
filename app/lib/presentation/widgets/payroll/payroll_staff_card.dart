import 'package:flutter/material.dart';
import 'package:dukonpro/l10n/app_localizations.dart';
import '../../../core/utils/money.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/constants/app_constants.dart';
import '../../../domain/entities/payroll_entry.dart';
import '../../../domain/entities/payroll_adjustment.dart';
import '../common/app_card.dart';

class PayrollStaffCard extends StatelessWidget {
  final PayrollEntry entry;
  final VoidCallback? onTap;
  final VoidCallback? onPay;
  final void Function(PayrollAdjustment)? onDeleteAdjustment;

  const PayrollStaffCard({
    super.key,
    required this.entry,
    this.onTap,
    this.onPay,
    this.onDeleteAdjustment,
  });

  String _roleLabel(BuildContext context, String? role) {
    switch (role) {
      case 'OWNER':
        return AppLocalizations.of(context)!.owner;
      case 'ADMIN':
        return AppLocalizations.of(context)!.adminRoleShort;
      case 'CASHIER':
        return AppLocalizations.of(context)!.cashier;
      case 'WAREHOUSE':
        return AppLocalizations.of(context)!.warehouse;
      default:
        return role ?? '';
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                backgroundImage: entry.staffAvatar != null ? NetworkImage(entry.staffAvatar!) : null,
                child: entry.staffAvatar == null
                    ? Text(
                        entry.staffName.isNotEmpty ? entry.staffName[0].toUpperCase() : '?',
                        style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold),
                      )
                    : null,
              ),
              const SizedBox(width: AppConstants.spacingMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.staffName,
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                    ),
                    if (entry.staffRole != null)
                      Text(
                        _roleLabel(context, entry.staffRole),
                        style: TextStyle(fontSize: 12, color: context.textSecondary),
                      ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: (entry.isPaid ? AppColors.success : AppColors.warning).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                ),
                child: Text(
                  entry.isPaid ? AppLocalizations.of(context)!.paid : AppLocalizations.of(context)!.unpaid,
                  style: TextStyle(
                    color: entry.isPaid ? AppColors.success : AppColors.warning,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spacingMd),
          Divider(height: 1, color: context.border),
          const SizedBox(height: AppConstants.spacingSm),
          Row(
            children: [
              _PayrollItem(
                label: AppLocalizations.of(context)!.baseSalary,
                value: '${formatMoney(entry.baseSalary)} TJS',
              ),
              _PayrollItem(
                label: AppLocalizations.of(context)!.commission,
                value: '${formatMoney(entry.commission)} TJS',
              ),
              _PayrollItem(
                label: AppLocalizations.of(context)!.total,
                value: '${formatMoney(entry.totalAmount)} TJS',
                isBold: true,
              ),
            ],
          ),
          if (entry.adjustments.isNotEmpty) ...[
            const SizedBox(height: AppConstants.spacingSm),
            ...entry.adjustments.map((adj) => Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(
                children: [
                  Icon(
                    adj.type == 'BONUS' ? Icons.add_circle_outline : Icons.remove_circle_outline,
                    size: 14,
                    color: adj.type == 'BONUS' ? AppColors.success : AppColors.error,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      adj.description,
                      style: TextStyle(fontSize: 12, color: context.textSecondary),
                    ),
                  ),
                  Text(
                    '${adj.type == 'BONUS' ? '+' : '-'}${formatMoney(adj.amount)} TJS',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: adj.type == 'BONUS' ? AppColors.success : AppColors.error,
                    ),
                  ),
                  if (onDeleteAdjustment != null)
                    IconButton(
                      icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.error),
                      tooltip: AppLocalizations.of(context)!.delete,
                      onPressed: () => onDeleteAdjustment!(adj),
                    ),
                ],
              ),
            )),
          ],
          if (!entry.isPaid && onPay != null) ...[
            const SizedBox(height: AppConstants.spacingSm),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: onPay,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                  ),
                ),
                child: Text(AppLocalizations.of(context)!.payrollStaffCardPayButton),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PayrollItem extends StatelessWidget {
  final String label;
  final String value;
  final bool isBold;

  const _PayrollItem({required this.label, required this.value, this.isBold = false});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
              fontSize: isBold ? 15 : 13,
              color: isBold ? AppColors.primary : context.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(fontSize: 12, color: context.textSecondary)),
        ],
      ),
    );
  }
}
