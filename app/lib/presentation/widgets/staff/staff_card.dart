import 'package:flutter/material.dart';
import '../../../core/utils/money.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/photo_url.dart';
import '../../../domain/entities/staff_member.dart';
import '../common/app_card.dart';
import 'package:dukonpro/l10n/app_localizations.dart';

class StaffCard extends StatelessWidget {
  final StaffMember staff;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;

  const StaffCard({super.key, required this.staff, this.onTap, this.onDelete});

  String _roleLabel(BuildContext context, String role) {
    final l10n = AppLocalizations.of(context)!;
    switch (role) {
      case 'OWNER':
        return l10n.owner;
      case 'ADMIN':
        return l10n.adminRoleShort;
      case 'CASHIER':
        return l10n.cashier;
      case 'WAREHOUSE':
        return l10n.warehouse;
      default:
        return role;
    }
  }

  Color _roleColor(BuildContext context, String role) {
    switch (role) {
      case 'OWNER':
        return AppColors.warning;
      case 'ADMIN':
        return AppColors.info;
      case 'CASHIER':
        return AppColors.success;
      case 'WAREHOUSE':
        return AppColors.warning;
      default:
        return context.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final roleColor = _roleColor(context, staff.role);

    return AppCard(
      onTap: onTap,
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: roleColor.withValues(alpha: 0.15),
            backgroundImage: staff.avatar != null ? NetworkImage(photoUrl(staff.avatar!)) : null,
            child: staff.avatar == null
                ? Text(
                    staff.name.isNotEmpty ? staff.name[0].toUpperCase() : '?',
                    style: TextStyle(color: roleColor, fontWeight: FontWeight.bold, fontSize: 18),
                  )
                : null,
          ),
          const SizedBox(width: AppConstants.spacingMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        staff.name,
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (staff.isOnShift)
                      Container(
                        width: 8,
                        height: 8,
                        margin: const EdgeInsets.only(left: 6),
                        decoration: const BoxDecoration(
                          color: AppColors.success,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: roleColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                      ),
                      child: Text(
                        _roleLabel(context, staff.role),
                        style: TextStyle(color: roleColor, fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ),
                    if (staff.phone != null) ...[
                      const SizedBox(width: AppConstants.spacingSm),
                      Text(
                        staff.phone!,
                        style: TextStyle(fontSize: 12, color: context.textSecondary),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          if (staff.todaySales != null)
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${formatMoney(staff.todaySales!)} TJS',
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppColors.success),
                ),
                Text(
                  l10n.staffCardTodayLabel,
                  style: TextStyle(fontSize: 12, color: context.textSecondary),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
