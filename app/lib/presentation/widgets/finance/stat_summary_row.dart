import 'package:dukonpro/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/utils/money.dart';
import '../common/app_card.dart';

class StatSummaryRow extends StatelessWidget {
  final int salesCount;
  final double avgCheck;

  const StatSummaryRow({super.key, required this.salesCount, required this.avgCheck});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Row(
      children: [
        Expanded(
          child: AppCard(
            child: Column(
              children: [
                const Icon(Icons.receipt_long, color: AppColors.primary),
                const SizedBox(height: 4),
                Text('$salesCount', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                Text(l10n.salesCountAbbrev, style: TextStyle(fontSize: 12, color: context.textSecondary)),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: AppCard(
            child: Column(
              children: [
                const Icon(Icons.trending_up, color: AppColors.primary),
                const SizedBox(height: 4),
                Text(formatMoney(avgCheck), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                Text(l10n.avgCheck, style: TextStyle(fontSize: 12, color: context.textSecondary)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
