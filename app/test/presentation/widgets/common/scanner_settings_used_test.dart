import 'package:dukonpro/core/services/scanner_settings.dart';
import 'package:dukonpro/presentation/widgets/common/barcode_scanner_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../helpers/fake_scanner.dart';
import '../../../helpers/golden_pump_helper.dart';

void main() {
  late List<String> feedback;

  Future<MobileScannerController> open(
      WidgetTester tester, Map<String, Object> saved) async {
    SharedPreferences.setMockInitialValues(saved);
    fakeScannerCamera(tester);
    feedback = [];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform, (call) async {
      feedback.add(call.method);
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null));
    await pumpPageWithTheme(
      tester,
      Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () =>
                BarcodeScannerSheet.show(context, onScanned: (_) {}),
            child: const Text('open'),
          ),
        ),
      ),
      brightness: Brightness.light,
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return tester
        .widget<MobileScanner>(find.byType(MobileScanner))
        .controller!;
  }

  testWidgets('should read any code with the back camera when nothing was set',
      (tester) async {
    final camera = await open(tester, {});

    expect(camera.facing, CameraFacing.back);
    expect(camera.formats, isEmpty);
    feedback.clear();
    scan(tester, '4600000000017');
    await tester.pumpAndSettle();
    expect(feedback,
        containsAll(['SystemSound.play', 'HapticFeedback.vibrate']));
  });

  testWidgets('should follow what was set', (tester) async {
    final camera = await open(tester, {
      'scanner_camera': 'front',
      'scanner_sound': false,
      'scanner_vibration': false,
      'scanner_formats': ['EAN-13'],
    });

    expect(camera.facing, CameraFacing.front);
    // UPC-A is an EAN-13 that starts with a zero.
    expect(camera.formats, [BarcodeFormat.ean13, BarcodeFormat.upcA]);
    feedback.clear();
    scan(tester, '4600000000017');
    await tester.pumpAndSettle();
    expect(feedback, isNot(contains('SystemSound.play')));
    expect(feedback, isNot(contains('HapticFeedback.vibrate')));
  });

  test('should not narrow the search when all kinds are ticked, or none', () {
    expect(const ScannerSettings().barcodeFormats, isEmpty);
    expect(const ScannerSettings(formats: {}).barcodeFormats, isEmpty);
  });
}
