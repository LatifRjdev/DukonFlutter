import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// How this phone scans barcodes. Set on the scanner settings page, used by
/// every place that opens the camera.
class ScannerSettings {
  static const _keyCamera = 'scanner_camera';
  static const _keySound = 'scanner_sound';
  static const _keyVibration = 'scanner_vibration';
  static const _keyAutoAdd = 'scanner_auto_add';
  static const _keyFormats = 'scanner_formats';

  static const _formats = <String, List<BarcodeFormat>>{
    // UPC-A is an EAN-13 that starts with a zero, printed on American goods.
    'EAN-13': [BarcodeFormat.ean13, BarcodeFormat.upcA],
    'EAN-8': [BarcodeFormat.ean8],
    'QR': [BarcodeFormat.qrCode],
    'Code128': [BarcodeFormat.code128],
  };

  /// Names of the kinds of code that can be ticked.
  static const allFormats = ['EAN-13', 'EAN-8', 'QR', 'Code128'];

  /// `back` or `front`.
  final String camera;
  final bool sound;
  final bool vibration;

  /// At the till: a scanned product goes to the cart without a tap.
  final bool autoAdd;
  final Set<String> formats;

  const ScannerSettings({
    this.camera = 'back',
    this.sound = true,
    this.vibration = true,
    this.autoAdd = false,
    this.formats = const {'EAN-13', 'EAN-8', 'QR', 'Code128'},
  });

  static Future<ScannerSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    return ScannerSettings(
      camera: prefs.getString(_keyCamera) ?? 'back',
      sound: prefs.getBool(_keySound) ?? true,
      vibration: prefs.getBool(_keyVibration) ?? true,
      autoAdd: prefs.getBool(_keyAutoAdd) ?? false,
      formats: (prefs.getStringList(_keyFormats) ?? allFormats).toSet(),
    );
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyCamera, camera);
    await prefs.setBool(_keySound, sound);
    await prefs.setBool(_keyVibration, vibration);
    await prefs.setBool(_keyAutoAdd, autoAdd);
    await prefs.setStringList(_keyFormats, formats.toList());
  }

  CameraFacing get facing =>
      camera == 'front' ? CameraFacing.front : CameraFacing.back;

  /// Empty means any. Ticking everything must not leave out the kinds that
  /// have no tick of their own, and ticking nothing would find nothing.
  List<BarcodeFormat> get barcodeFormats =>
      formats.isEmpty || formats.length == allFormats.length
          ? const []
          : [for (final name in allFormats) if (formats.contains(name)) ..._formats[name]!];

  /// Tells the person that a code was read.
  void confirmScan() {
    if (sound) SystemSound.play(SystemSoundType.click);
    if (vibration) HapticFeedback.vibrate();
  }
}
