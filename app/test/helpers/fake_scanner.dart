import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

const _methodChannel =
    MethodChannel('dev.steenbakker.mobile_scanner/scanner/method');
const _eventChannel =
    EventChannel('dev.steenbakker.mobile_scanner/scanner/event');

/// Answers for the camera, which a test does not have.
void fakeScannerCamera(WidgetTester tester) {
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(_methodChannel, (_) async => null);
  messenger.setMockStreamHandler(
    _eventChannel,
    MockStreamHandler.inline(onListen: (_, _) {}, onCancel: (_) {}),
  );
  addTearDown(() {
    messenger.setMockMethodCallHandler(_methodChannel, null);
    messenger.setMockStreamHandler(_eventChannel, null);
  });
}

/// The camera sees [code].
void scan(WidgetTester tester, String code) => tester
    .widget<MobileScanner>(find.byType(MobileScanner))
    .onDetect!(BarcodeCapture(barcodes: [Barcode(rawValue: code)]));
