import 'package:equatable/equatable.dart';

class ZakatCalculation extends Equatable {
  final double stockValue;

  /// Typed in the zakat settings; the server counts it among the assets.
  final double cashOnHand;
  final double receivables;
  final double payables;
  final double netAssets;
  final double nisabAmount;
  final double zakatDue;
  final bool isAboveNisab;
  final double zakatRate;

  const ZakatCalculation({
    required this.stockValue,
    this.cashOnHand = 0,
    required this.receivables,
    required this.payables,
    required this.netAssets,
    required this.nisabAmount,
    required this.zakatDue,
    required this.isAboveNisab,
    this.zakatRate = 2.5,
  });

  @override
  List<Object?> get props => [
        stockValue,
        cashOnHand,
        receivables,
        payables,
        netAssets,
        nisabAmount,
        zakatDue,
        isAboveNisab,
        zakatRate,
      ];
}
