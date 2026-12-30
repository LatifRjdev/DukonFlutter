import 'package:dukonpro/l10n/app_localizations.dart';
import 'package:dukonpro/presentation/widgets/pos/sales_filter_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('should find partial returns and mixed payments',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    late SalesFilter applied;
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('ru'),
      home: Scaffold(
        body: SalesFilterSheet(onApply: (filter) => applied = filter),
      ),
    ));

    for (final choice in ['Смешанная', 'Возврат', 'Применить']) {
      await tester.ensureVisible(find.text(choice));
      await tester.pumpAndSettle();
      await tester.tap(find.text(choice));
      await tester.pump();
    }

    expect(applied.paymentTypeValue, 'MIXED');
    expect(applied.statusValue, 'RETURNED,PARTIALLY_RETURNED');
  });
}
