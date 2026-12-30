import 'package:dukonpro/domain/entities/receipt_template.dart';
import 'package:dukonpro/domain/repositories/receipt_template_repository.dart';
import 'package:dukonpro/injection.dart';
import 'package:dukonpro/presentation/pages/settings/receipt_template_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/golden_pump_helper.dart';

class _Templates extends Mock implements ReceiptTemplateRepository {}

void main() {
  late _Templates templates;

  setUpAll(() => registerFallbackValue(const ReceiptTemplate()));
  setUp(() {
    templates = _Templates();
    sl.registerSingleton<ReceiptTemplateRepository>(templates);
  });
  tearDown(() => sl.unregister<ReceiptTemplateRepository>());

  Future<void> open(WidgetTester tester) => pumpPageWithTheme(
        tester,
        const ReceiptTemplatePage(storeId: 'store-1'),
        brightness: Brightness.light,
        size: const Size(412, 1600),
      );

  testWidgets('should save what is on the screen', (tester) async {
    when(() => templates.load('store-1')).thenAnswer((_) async =>
        const ReceiptTemplate(header: 'Старое', paper: ReceiptPaper.mm58));
    when(() => templates.save(any(), any())).thenAnswer((_) async {});
    await open(tester);

    await tester.enterText(find.byType(TextField).first, 'Дукони Алишер');
    await tester.tap(find.byType(Switch).last);
    await tester.pump();
    await tester.tap(find.byType(ElevatedButton));
    await tester.pumpAndSettle();

    verify(() => templates.save(
          'store-1',
          const ReceiptTemplate(
            header: 'Дукони Алишер',
            paper: ReceiptPaper.mm58,
            showDiscount: false,
          ),
        )).called(1);
  });

  // Saving over a template that did not load would wipe it.
  testWidgets('should offer to try again when it does not load',
      (tester) async {
    when(() => templates.load(any())).thenThrow(Exception('offline'));
    await open(tester);

    expect(find.byType(TextField), findsNothing);
    expect(find.text('Повторить'), findsOneWidget);
  });
}
