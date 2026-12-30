import 'package:dukonpro/domain/entities/sale_item.dart';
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

  testWidgets('should show a weight with its price, and pieces as a number',
      (tester) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SaleItem line(String name, double quantity, String unit, double total) =>
        SaleItem(
          id: name,
          saleId: 's',
          productId: name,
          productName: name,
          quantity: quantity,
          unit: unit,
          unitPrice: 12.5,
          total: total,
        );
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
              subtotal: 68.75,
              total: 68.75,
              paymentType: 'CASH',
              paidAmount: 68.75,
              createdAt: DateTime(2026),
              items: [
                line('Сахар', 1.5, 'KG', 18.75),
                line('Лампа', 2, 'PCS', 25),
                line('Сок', 3, 'BOX', 37.5),
              ],
            ),
            storeName: 'Магазин',
          ),
        ),
      ),
    ));

    expect(find.text('1,5 кг × 12,50 TJS'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('3 кор × 12,50 TJS'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
