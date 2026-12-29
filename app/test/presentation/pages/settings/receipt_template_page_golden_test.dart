import 'package:dukonpro/domain/repositories/receipt_template_repository.dart';
import 'package:dukonpro/injection.dart';
import 'package:dukonpro/presentation/pages/settings/receipt_template_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_toolkit/golden_toolkit.dart';
import '../../../fixtures/fake_receipt_templates.dart';
import '../../../helpers/golden_pump_helper.dart';

void main() {
  setUp(() => sl
      .registerSingleton<ReceiptTemplateRepository>(FakeReceiptTemplates()));
  tearDown(() => sl.unregister<ReceiptTemplateRepository>());

  Widget page() => const ReceiptTemplatePage(storeId: 'test-store-id');

  group('ReceiptTemplatePage goldens', () {
    testGoldens('light theme', (tester) async {
      await pumpPageWithTheme(
        tester,
        page(),
        brightness: Brightness.light,
        size: const Size(412, 900),
      );
      tester.takeException();
      await screenMatchesGolden(tester, 'receipt_template_light');
    });

    testGoldens('dark theme', (tester) async {
      await pumpPageWithTheme(
        tester,
        page(),
        brightness: Brightness.dark,
        size: const Size(412, 900),
      );
      tester.takeException();
      await screenMatchesGolden(tester, 'receipt_template_dark');
    });
  });
}
