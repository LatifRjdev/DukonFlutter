import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:dukonpro/l10n/app_localizations.dart';
import '../../domain/entities/receipt_template.dart';
import '../../domain/entities/sale.dart';
import '../utils/formatters.dart';
import '../utils/quantity.dart';
import '../utils/quantity_l10n.dart';
import 'pdf_theme.dart';

class ReceiptPdfService {
  pw.ThemeData? _theme;

  Future<Uint8List> generateReceipt({
    required Sale sale,
    required String storeName,
    required AppLocalizations l10n,
    String? storeAddress,
    String? storePhone,
    String? cashierName,
    ReceiptTemplate template = const ReceiptTemplate(),
  }) async {
    final doc = pw.Document(theme: _theme ??= await loadPdfTheme());
    final scale = switch (template.fontSize) {
      ReceiptFontSize.small => 0.85,
      ReceiptFontSize.medium => 1.0,
      ReceiptFontSize.large => 1.2,
    };
    pw.TextStyle text(double size, {bool bold = false}) => pw.TextStyle(
          fontSize: size * scale,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        );
    final regular = text(10);
    final smallRegular = text(8);
    final smallBold = text(8, bold: true);
    final titleStyle = text(14, bold: true);
    final totalStyle = text(13, bold: true);

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat(
          (template.paper == ReceiptPaper.mm58 ? 58 : 80) * PdfPageFormat.mm,
          double.infinity,
          marginAll: 4 * PdfPageFormat.mm,
        ),
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: [
            pw.Text(template.header.isEmpty ? storeName : template.header,
                style: titleStyle, textAlign: pw.TextAlign.center),
            pw.SizedBox(height: 4),
            if (storeAddress != null)
              pw.Text(storeAddress, style: smallRegular, textAlign: pw.TextAlign.center),
            if (storePhone != null)
              pw.Text(storePhone, style: smallRegular, textAlign: pw.TextAlign.center),
            pw.SizedBox(height: 6),
            pw.Text('#${sale.receiptNo}', style: regular, textAlign: pw.TextAlign.center),
            if (template.showDate)
              pw.Text(Formatters.dateTime(sale.createdAt), style: smallRegular, textAlign: pw.TextAlign.center),
            if (template.showCashier && cashierName != null)
              pw.Text(l10n.shiftsCashierLine(cashierName), style: smallRegular, textAlign: pw.TextAlign.center),
            pw.SizedBox(height: 6),
            _dashedDivider(),
            pw.SizedBox(height: 4),
            pw.Row(children: [
              pw.Expanded(flex: 3, child: pw.Text(l10n.product, style: smallBold)),
              pw.Expanded(child: pw.Text(l10n.receiptQtyAbbrev, style: smallBold, textAlign: pw.TextAlign.center)),
              pw.Expanded(flex: 2, child: pw.Text(l10n.amount, style: smallBold, textAlign: pw.TextAlign.right)),
            ]),
            pw.SizedBox(height: 3),
            pw.Divider(height: 0.5),
            pw.SizedBox(height: 3),
            ...sale.items.map((item) => pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 2),
              child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                pw.Row(children: [
                  pw.Expanded(flex: 3, child: pw.Text(item.productName, style: smallRegular, maxLines: 1)),
                  pw.Expanded(child: pw.Text(item.unit == 'PCS' ? formatQuantity(item.quantity) : '', style: smallRegular, textAlign: pw.TextAlign.center)),
                  pw.Expanded(flex: 2, child: pw.Text(Formatters.price(item.total), style: smallRegular, textAlign: pw.TextAlign.right)),
                ]),
                if (item.unit != 'PCS')
                  pw.Text(
                    l10n.quantityByPrice(quantityWithUnit(item.quantity, item.unit, l10n), Formatters.price(item.unitPrice)),
                    style: smallRegular,
                  ),
              ]),
            )),
            pw.SizedBox(height: 4),
            _dashedDivider(),
            pw.SizedBox(height: 4),
            _totalRow(l10n.subtotal, Formatters.price(sale.subtotal), regular),
            if (template.showDiscount && sale.discount > 0)
              _totalRow(l10n.discount, '- ${Formatters.price(sale.discount)}', regular),
            pw.SizedBox(height: 2),
            _totalRow(l10n.totalCaps, Formatters.price(sale.total), totalStyle),
            pw.SizedBox(height: 4),
            _dashedDivider(),
            pw.SizedBox(height: 4),
            _totalRow(l10n.payment, _paymentTypeName(sale.paymentType, l10n), regular),
            _totalRow(l10n.paidAmount, Formatters.price(sale.paidAmount), regular),
            if (sale.change > 0)
              _totalRow(l10n.change, Formatters.price(sale.change), regular),
            if (sale.debtAmount > 0)
              _totalRow(l10n.debtLabel, Formatters.price(sale.debtAmount), regular),
            pw.SizedBox(height: 10),
            pw.Text(
                template.footer.isEmpty
                    ? l10n.receiptPreviewDefaultFooter
                    : template.footer,
                style: regular, textAlign: pw.TextAlign.center),
          ],
        ),
      ),
    );

    return doc.save();
  }

  pw.Widget _totalRow(String label, String value, pw.TextStyle style) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 1),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label, style: style),
          pw.Text(value, style: style),
        ],
      ),
    );
  }

  pw.Widget _dashedDivider() {
    return pw.Container(
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          bottom: pw.BorderSide(color: PdfColor(0.74, 0.74, 0.74), width: 0.5, style: pw.BorderStyle.dashed),
        ),
      ),
      height: 1,
    );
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
}
