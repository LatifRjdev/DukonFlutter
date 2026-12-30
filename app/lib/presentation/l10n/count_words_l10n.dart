import 'package:dukonpro/l10n/app_localizations.dart';
import 'plural_ru.dart';

/// The word to put after a number of products.
String productWord(AppLocalizations l10n, int count) => pluralFormRu(count,
    one: l10n.productCountOne,
    few: l10n.productCountFew,
    many: l10n.productCountMany);

/// The word to put after a number of sales.
String saleWord(AppLocalizations l10n, int count) => pluralFormRu(count,
    one: l10n.saleCountOne,
    few: l10n.saleCountFew,
    many: l10n.saleCountMany);
