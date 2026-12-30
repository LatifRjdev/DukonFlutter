import 'package:dukonpro/l10n/app_localizations.dart';

/// How a sale was paid, in words.
String paymentTypeName(AppLocalizations l10n, String type) =>
    switch (type.toUpperCase()) {
      'CASH' => l10n.cash,
      'CARD' => l10n.card,
      'DEBT' => l10n.debt,
      'MIXED' => l10n.paymentMixedShort,
      _ => type,
    };
