import 'package:equatable/equatable.dart';

enum ReceiptFontSize { small, medium, large }

enum ReceiptPaper { mm58, mm80 }

/// How the store wants its receipts to look.
class ReceiptTemplate extends Equatable {
  /// Printed on top in place of the store's name; empty for the name.
  final String header;

  /// Printed at the end; empty for the usual thanks.
  final String footer;
  final ReceiptFontSize fontSize;
  final ReceiptPaper paper;
  final bool showDate;
  final bool showCashier;
  final bool showDiscount;

  const ReceiptTemplate({
    this.header = '',
    this.footer = '',
    this.fontSize = ReceiptFontSize.medium,
    this.paper = ReceiptPaper.mm80,
    this.showDate = true,
    this.showCashier = true,
    this.showDiscount = true,
  });

  @override
  List<Object?> get props =>
      [header, footer, fontSize, paper, showDate, showCashier, showDiscount];
}
