import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:bluetooth_print_plus/bluetooth_print_plus.dart';
import 'package:dukonpro/l10n/app_localizations.dart';
import '../../domain/entities/receipt_template.dart';
import '../../domain/entities/sale.dart';
import '../utils/formatters.dart';
import '../utils/cp1251_codec.dart';
import '../utils/quantity.dart';
import '../utils/quantity_l10n.dart';

class ThermalPrinterService {
  BluetoothDevice? _connectedDevice;

  bool get isConnected => BluetoothPrintPlus.isConnected;
  BluetoothDevice? get connectedDevice => _connectedDevice;

  Future<List<BluetoothDevice>> scanDevices() async {
    final devices = <BluetoothDevice>[];
    final subscription = BluetoothPrintPlus.scanResults.listen((list) {
      devices
        ..clear()
        ..addAll(list);
    });
    await BluetoothPrintPlus.startScan(timeout: const Duration(seconds: 4));
    await Future.delayed(const Duration(seconds: 4));
    await BluetoothPrintPlus.stopScan();
    await subscription.cancel();
    return List<BluetoothDevice>.from(devices);
  }

  Future<bool> connect(BluetoothDevice device) async {
    try {
      await BluetoothPrintPlus.connect(device);
      // Wait briefly for connectState to flip.
      await Future.delayed(const Duration(milliseconds: 800));
      _connectedDevice = device;
      return BluetoothPrintPlus.isConnected;
    } catch (e) {
      debugPrint('Bluetooth connect failed: $e');
      return false;
    }
  }

  Future<void> disconnect() async {
    try {
      await BluetoothPrintPlus.disconnect();
    } catch (_) {}
    _connectedDevice = null;
  }

  Future<bool> printReceipt({
    required Sale sale,
    required String storeName,
    required AppLocalizations l10n,
    String? storeAddress,
    String? storePhone,
    String? cashierName,
    ReceiptTemplate template = const ReceiptTemplate(),
  }) async {
    if (!BluetoothPrintPlus.isConnected) return false;

    try {
      final bytes = await _buildReceiptBytes(
        sale: sale,
        storeName: storeName,
        l10n: l10n,
        storeAddress: storeAddress,
        storePhone: storePhone,
        cashierName: cashierName,
        template: template,
      );

      await BluetoothPrintPlus.write(Uint8List.fromList(bytes));
      return BluetoothPrintPlus.isConnected;
    } catch (e) {
      return false;
    }
  }

  Future<bool> testPrint() async {
    if (!BluetoothPrintPlus.isConnected) return false;

    try {
      final profile = await CapabilityProfile.load();
      final generator = Generator(PaperSize.mm80, profile);
      generator.setGlobalCodeTable('CP1251');
      var bytes = <int>[];
      bytes += generator.text('DukonPro - Test Print',
          styles: const PosStyles(align: PosAlign.center, bold: true));
      bytes += generator.text('Printer is working!',
          styles: const PosStyles(align: PosAlign.center));
      bytes += generator.text(Formatters.dateTime(DateTime.now()),
          styles: const PosStyles(align: PosAlign.center));
      bytes += generator.feed(2);
      bytes += generator.cut();

      await BluetoothPrintPlus.write(Uint8List.fromList(bytes));
      return BluetoothPrintPlus.isConnected;
    } catch (e) {
      return false;
    }
  }

  /// Public for tests. The print path itself is BLE-bound and not
  /// hermetically testable without a real printer, but the byte
  /// stream we hand to the printer IS deterministic, so the test
  /// suite (deferred #4) builds bytes for representative sales and
  /// asserts shape — codepage selection, line wrapping, totals are
  /// present. Production code should keep calling printReceipt().
  @visibleForTesting
  Future<List<int>> buildReceiptBytesForTest({
    required Sale sale,
    required String storeName,
    required AppLocalizations l10n,
    String? storeAddress,
    String? storePhone,
    String? cashierName,
    ReceiptTemplate template = const ReceiptTemplate(),
  }) =>
      _buildReceiptBytes(
        sale: sale,
        storeName: storeName,
        l10n: l10n,
        storeAddress: storeAddress,
        storePhone: storePhone,
        cashierName: cashierName,
        template: template,
      );

  Future<List<int>> _buildReceiptBytes({
    required Sale sale,
    required String storeName,
    required AppLocalizations l10n,
    String? storeAddress,
    String? storePhone,
    String? cashierName,
    ReceiptTemplate template = const ReceiptTemplate(),
  }) async {
    final profile = await CapabilityProfile.load();
    final paperSize =
        template.paper == ReceiptPaper.mm58 ? PaperSize.mm58 : PaperSize.mm80;
    final generator = Generator(paperSize, profile, codec: cp1251);
    // Tells the printer hardware to use CP1251 character table.
    generator.setGlobalCodeTable('CP1251');
    var bytes = <int>[];
    // A printer has one smaller letter and whole multiples of the usual one.
    if (template.fontSize == ReceiptFontSize.small) {
      bytes += generator.setGlobalFont(PosFontType.fontB);
    }
    final height = template.fontSize == ReceiptFontSize.large
        ? PosTextSize.size2
        : PosTextSize.size1;
    PosStyles styles({PosAlign align = PosAlign.left, bool bold = false}) =>
        PosStyles(align: align, bold: bold, height: height);

    bytes += generator.text(template.header.isEmpty ? storeName : template.header,
        styles: const PosStyles(align: PosAlign.center, bold: true, height: PosTextSize.size2));
    if (storeAddress != null) {
      bytes += generator.text(storeAddress, styles: styles(align: PosAlign.center));
    }
    if (storePhone != null) {
      bytes += generator.text(storePhone, styles: styles(align: PosAlign.center));
    }
    bytes += generator.feed(1);

    bytes += generator.text('#${sale.receiptNo}', styles: styles(align: PosAlign.center));
    if (template.showDate) {
      bytes += generator.text(Formatters.dateTime(sale.createdAt), styles: styles(align: PosAlign.center));
    }
    if (template.showCashier && cashierName != null) {
      bytes += generator.text(l10n.shiftsCashierLine(cashierName), styles: styles(align: PosAlign.center));
    }
    bytes += generator.hr(ch: '-');

    bytes += generator.row([
      PosColumn(text: l10n.product, width: 6, styles: styles(bold: true)),
      PosColumn(text: l10n.receiptQtyAbbrevShort, width: 2, styles: styles(bold: true, align: PosAlign.center)),
      PosColumn(text: l10n.amount, width: 4, styles: styles(bold: true, align: PosAlign.right)),
    ]);

    for (final item in sale.items) {
      final name = item.productName.length > 16 ? item.productName.substring(0, 16) : item.productName;
      bytes += generator.row([
        PosColumn(text: name, width: 6, styles: styles()),
        PosColumn(
            text: item.unit == 'PCS' ? formatQuantity(item.quantity) : '',
            width: 2, styles: styles(align: PosAlign.center)),
        PosColumn(text: item.total.toStringAsFixed(2), width: 4, styles: styles(align: PosAlign.right)),
      ]);
      // The column is five characters wide on 58 mm paper: "1,533 кг" would
      // break in two. The sign is a letter because cp1251 has no "×".
      if (item.unit != 'PCS') {
        bytes += generator.text(
            '${quantityWithUnit(item.quantity, item.unit, l10n)} x ${item.unitPrice.toStringAsFixed(2)}',
            styles: styles());
      }
    }

    bytes += generator.hr(ch: '-');
    bytes += generator.row([
      PosColumn(text: l10n.subtotal, width: 6, styles: styles()),
      PosColumn(text: Formatters.price(sale.subtotal), width: 6, styles: styles(align: PosAlign.right)),
    ]);
    if (template.showDiscount && sale.discount > 0) {
      bytes += generator.row([
        PosColumn(text: l10n.discount, width: 6, styles: styles()),
        PosColumn(text: '- ${Formatters.price(sale.discount)}', width: 6, styles: styles(align: PosAlign.right)),
      ]);
    }
    bytes += generator.row([
      PosColumn(text: l10n.totalCaps, width: 6, styles: const PosStyles(bold: true, height: PosTextSize.size2)),
      PosColumn(text: Formatters.price(sale.total), width: 6,
          styles: const PosStyles(bold: true, align: PosAlign.right, height: PosTextSize.size2)),
    ]);
    bytes += generator.hr(ch: '-');

    bytes += generator.row([
      PosColumn(text: l10n.payment, width: 6, styles: styles()),
      PosColumn(text: _paymentTypeName(sale.paymentType, l10n), width: 6, styles: styles(align: PosAlign.right)),
    ]);
    bytes += generator.row([
      PosColumn(text: l10n.paidAmount, width: 6, styles: styles()),
      PosColumn(text: Formatters.price(sale.paidAmount), width: 6, styles: styles(align: PosAlign.right)),
    ]);
    if (sale.change > 0) {
      bytes += generator.row([
        PosColumn(text: l10n.change, width: 6, styles: styles()),
        PosColumn(text: Formatters.price(sale.change), width: 6, styles: styles(align: PosAlign.right)),
      ]);
    }

    if (sale.pointsEarned > 0) {
      bytes += generator.hr(ch: '-');
      bytes += generator.text(
        l10n.receiptPointsEarnedLine(sale.pointsEarned.toString()),
        styles: styles(align: PosAlign.left),
      );
      bytes += generator.text(
        l10n.receiptPointsBalanceLine(sale.pointsBalance.toString()),
        styles: styles(align: PosAlign.left),
      );
    }

    bytes += generator.feed(1);
    bytes += generator.text(
        template.footer.isEmpty
            ? l10n.receiptPreviewDefaultFooter
            : template.footer,
        styles: styles(align: PosAlign.center));
    bytes += generator.feed(2);
    bytes += generator.cut();

    return bytes;
  }

  String _paymentTypeName(String type, AppLocalizations l10n) {
    switch (type) {
      case 'CASH': return l10n.cash;
      case 'CARD': return l10n.card;
      case 'DEBT': return l10n.debt;
      case 'MIXED': return l10n.paymentMixedShort;
      default: return type;
    }
  }

  Future<String?> getDefaultPrinterAddress() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('default_printer_address');
  }

  Future<String?> getDefaultPrinterName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('default_printer_name');
  }

  Future<void> setDefaultPrinter(String name, String address) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('default_printer_name', name);
    await prefs.setString('default_printer_address', address);
  }
}
