import 'package:dukonpro/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/utils/money.dart';
import '../../../data/sync/sync_queue.dart';
import '../../l10n/failed_operation_l10n.dart';

/// Operations the server refused, with the reason and what to do about them.
class FailedOperationsList extends StatelessWidget {
  const FailedOperationsList({
    super.key,
    required this.items,
    required this.onRetry,
    required this.onDiscard,
  });

  final List<SyncQueueItem> items;
  final VoidCallback? onRetry;
  final ValueChanged<SyncQueueItem> onDiscard;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.offlineFailedTitle,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text(l10n.offlineFailedBody,
            style: TextStyle(fontSize: 13, color: context.textSecondary)),
        const SizedBox(height: 8),
        for (final item in items) _row(context, l10n, item),
        const SizedBox(height: 4),
        SizedBox(
          width: double.infinity,
          height: AppConstants.buttonHeight,
          child: OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.sync),
            label: Text(l10n.offlineFailedRetryButton),
          ),
        ),
      ],
    );
  }

  Widget _row(BuildContext context, AppLocalizations l10n, SyncQueueItem item) {
    final name = item.summary ?? item.payloadName;
    final amount = item.amount ?? item.payloadAmount;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    [
                      item.title(l10n),
                      if (amount != null) '${formatMoney(amount)} TJS',
                    ].join(' · '),
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                  if (name != null) Text(name),
                  Text(
                    DateFormat('dd.MM.yyyy HH:mm').format(item.createdAt),
                    style:
                        TextStyle(fontSize: 12, color: context.textSecondary),
                  ),
                  const SizedBox(height: 4),
                  Text(item.reason(l10n),
                      style: const TextStyle(color: AppColors.error)),
                ],
              ),
            ),
            IconButton(
              tooltip: l10n.delete,
              icon: const Icon(Icons.delete_outline),
              onPressed: () => onDiscard(item),
            ),
          ],
        ),
      ),
    );
  }
}
