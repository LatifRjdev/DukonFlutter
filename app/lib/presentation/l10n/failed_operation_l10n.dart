import 'package:dukonpro/l10n/app_localizations.dart';

import '../../core/errors/error_messages.dart';
import '../../core/errors/exceptions.dart';
import '../../data/sync/sync_queue.dart';
import 'app_message_l10n.dart';

/// Words for an operation the server refused.
extension FailedOperationL10n on SyncQueueItem {
  String title(AppLocalizations l10n) => switch (entityType) {
        'sale' => l10n.sale,
        'product' => l10n.product,
        'category' => l10n.category,
        'customer' => l10n.customer,
        'supplier' => l10n.supplier,
        'shift' => l10n.offlineOperationShift,
        'expense' => l10n.expense,
        'stock_movement' => l10n.offlineOperationStock,
        'debt_payment' => l10n.offlineOperationDebtPayment,
        'supplier_debt_payment' => l10n.offlineOperationSupplierPayment,
        _ => entityType,
      };

  /// The API answers in English, so its stock refusals are read out here.
  /// Every other refusal gets the same words as on the other screens.
  String reason(AppLocalizations l10n) {
    final error = lastError ?? '';
    final short = RegExp(r'^Insufficient stock for (.+)\. Available: (.+)$')
        .firstMatch(error);
    if (short != null) {
      return l10n.offlineFailedReasonStock(
          short.group(1)!, short.group(2)!.replaceAll('.', ','));
    }
    final whole = RegExp(r'^(.+) is sold in whole units only').firstMatch(error);
    if (whole != null) {
      return l10n.offlineFailedReasonWhole(whole.group(1)!);
    }
    final gone = RegExp(r'^Insufficient stock for (.+) \(another sale')
        .firstMatch(error);
    if (gone != null) {
      return l10n.offlineFailedReasonStockGone(gone.group(1)!);
    }
    return mapErrorToAppMessage(
      ServerException(error, statusCode: lastStatusCode),
    ).resolve(l10n);
  }
}
