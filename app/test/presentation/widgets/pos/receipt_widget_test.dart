import 'package:dukonpro/domain/entities/sale.dart';
import 'package:dukonpro/l10n/app_localizations.dart';
import 'package:dukonpro/presentation/widgets/pos/receipt_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('should name the payment and the debt in words', (tester) async {
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('ru'),
      home: Scaffold(
        body: SingleChildScrollView(
          child: ReceiptWidget(
            sale: Sale(
              id: 's',
              storeId: 'st',
              receiptNo: 'R-1',
              subtotal: 20,
              total: 20,
              paymentType: 'MIXED',
              paidAmount: 5,
              debtAmount: 15,
              createdAt: DateTime(2026),
            ),
            storeName: 'Магазин',
          ),
        ),
      ),
    ));

    expect(find.text('Смешанная'), findsOneWidget);
    expect(find.text('MIXED'), findsNothing);
    expect(find.text('15,00 TJS'), findsOneWidget);
  });
}
