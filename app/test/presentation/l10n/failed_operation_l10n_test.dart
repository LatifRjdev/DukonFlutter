import 'package:dukonpro/data/sync/sync_queue.dart';
import 'package:dukonpro/l10n/app_localizations.dart';
import 'package:dukonpro/presentation/l10n/failed_operation_l10n.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<String> reason(String error, String language) async => SyncQueueItem(
        id: 1,
        entityType: 'sale',
        entityId: 'store:temp_1',
        operation: 'CREATE',
        payload: '{}',
        createdAt: DateTime(2026, 12, 30),
        lastStatusCode: 400,
        lastError: error,
      ).reason(await AppLocalizations.delegate.load(Locale(language)));

  test('should say how many kilograms are left', () async {
    expect(await reason('Insufficient stock for Рис. Available: 1.5', 'ru'),
        'Не хватает товара «Рис», на складе 1,5');
  });

  // The words of the server, see api/src/common/quantity/quantity.ts.
  test('should name what cannot be sold in part, in the shop\'s language',
      () async {
    const error = 'Лампа is sold in whole units only: 1.5 PCS';

    expect(await reason(error, 'ru'), '«Лампа» продаётся только целыми');
    expect(await reason(error, 'tg'), '«Лампа» танҳо бутун фурӯхта мешавад');
    expect(await reason(error, 'uz'), '«Лампа» faqat butun sotiladi');
  });
}
