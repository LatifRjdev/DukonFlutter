// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Tajik (`tg`).
class AppLocalizationsTg extends AppLocalizations {
  AppLocalizationsTg([String locale = 'tg']) : super(locale);

  @override
  String get appTitle => 'DukonPro';

  @override
  String get appTagline => 'Идоракунии магазин';

  @override
  String get save => 'Нигоҳ доштан';

  @override
  String get cancel => 'Бекор кардан';

  @override
  String get delete => 'Нест кардан';

  @override
  String get actionCannotBeUndone => 'Ин амалро бекор кардан мумкин нест.';

  @override
  String deleteConfirmBody(String name) {
    return 'Шумо мутмаин ҳастед, ки «$name»-ро нест кардан мехоҳед?';
  }

  @override
  String get edit => 'Таҳрир кардан';

  @override
  String get modify => 'Тағйир додан';

  @override
  String get create => 'Сохтан';

  @override
  String get search => 'Ҷустуҷӯ';

  @override
  String get searchPlaceholder => 'Ҷустуҷӯ...';

  @override
  String get back => 'Бозгашт';

  @override
  String get next => 'Навбатӣ';

  @override
  String get done => 'Тайёр';

  @override
  String get share => 'Мубодила';

  @override
  String get printLabel => 'Чоп';

  @override
  String get close => 'Пӯшидан';

  @override
  String get confirm => 'Тасдиқ кардан';

  @override
  String get allow => 'Иҷозат додан';

  @override
  String get decline => 'Рад кардан';

  @override
  String get apply => 'Татбиқ кардан';

  @override
  String get retry => 'Аз нав кӯшиш кардан';

  @override
  String get clear => 'Тоза кардан';

  @override
  String get restore => 'Барқарор кардан';

  @override
  String get reset => 'Аз нав танзим кардан';

  @override
  String get loadMore => 'Боз нишон додан';

  @override
  String get justNow => 'ҳозир';

  @override
  String minutesAgo(String minutes) {
    return '$minutes дақ пеш';
  }

  @override
  String hoursAgo(String hours) {
    return '$hours соат пеш';
  }

  @override
  String daysAgo(String days) {
    return '$days рӯз пеш';
  }

  @override
  String daysAgoShort(String days) {
    return '$days р пеш';
  }

  @override
  String get loading => 'Боргирӣ...';

  @override
  String get processing => 'Коркард...';

  @override
  String get error => 'Хатогӣ';

  @override
  String get errorSessionExpired =>
      'Вақти воридшавӣ гузашт. Аз нав ворид шавед.';

  @override
  String get errorBadRequest => 'Маълумот нодуруст аст';

  @override
  String get errorForbidden => 'Ҳуқуқи кофӣ надоред';

  @override
  String get errorNotFound => 'Чунин чиз ёфт нашуд';

  @override
  String get errorConflict => 'Ихтилоф: чунин сабт аллакай ҳаст';

  @override
  String get errorBarcodeTaken => 'Мол бо чунин штрихкод аллакай ҳаст';

  @override
  String get errorSkuTaken => 'Мол бо чунин артикул аллакай ҳаст';

  @override
  String get errorQuantityNotWhole => 'Ин мол танҳо бутун фурӯхта мешавад';

  @override
  String get errorUnitNeedsWholeStock =>
      'Воҳидро иваз кардан мумкин нест: бақия ё ҳадди ақал касрӣ аст';

  @override
  String get errorFileTooLarge => 'Файл хеле калон аст: то 5 МБ мумкин';

  @override
  String get errorTooManyRequests =>
      'Кӯшишҳо хеле зиёданд, дертар такрор кунед';

  @override
  String get errorServer => 'Хатои сервер, дертар такрор кунед';

  @override
  String get errorCache => 'Хатои хотираи дохилӣ';

  @override
  String get errorUnknown => 'Амал иҷро нашуд';

  @override
  String get success => 'Бомуваффақият';

  @override
  String get saved => 'Нигоҳ дошта шуд';

  @override
  String get noCustomer => 'Бе муштарӣ';

  @override
  String get noData => 'Маълумот нест';

  @override
  String get noResults => 'Ҳеҷ чиз ёфт нашуд';

  @override
  String get emptyList => 'Рӯйхат холӣ аст';

  @override
  String get noCustomers => 'Муштарӣ нест';

  @override
  String get product => 'Мол';

  @override
  String get productNotFound => 'Мол ёфт нашуд';

  @override
  String get storeNotSelectedError => 'Магазин интихоб нашудааст';

  @override
  String get difference => 'Фарқ';

  @override
  String get all => 'Ҳама';

  @override
  String get login => 'Даромадан';

  @override
  String get register => 'Бақайдгирӣ';

  @override
  String get logout => 'Баромадан';

  @override
  String get phone => 'Рақами телефон';

  @override
  String get phoneLabel => 'Телефон';

  @override
  String get password => 'Парол';

  @override
  String get wrongPassword => 'Парол нодуруст аст';

  @override
  String get wrongCredentials => 'Рақами телефон ё парол нодуруст аст';

  @override
  String get accountBlocked =>
      'Аккаунт баста шудааст. Ба дастгирӣ муроҷиат кунед.';

  @override
  String get name => 'Ном';

  @override
  String get email => 'Почтаи электронӣ';

  @override
  String get emailInvalid => 'Суроғаи почтаро санҷед';

  @override
  String get forgotPassword => 'Паролро фаромӯш кардед?';

  @override
  String get forgotPasswordSubtitle =>
      'Рақами телефони ба аккаунтатон пайвастшударо ворид кунед. Мо рамзи тасдиқ мефиристем.';

  @override
  String get forgotPasswordSendCodeButton => 'Фиристодани рамз';

  @override
  String get forgotPasswordBackToLogin => 'Бозгашт ба воридшавӣ';

  @override
  String get forgotPasswordNoEmail =>
      'Ба аккаунт почта пайваст нест, бинобар ин рамзро фиристодан имкон надорад. Ба дастгирӣ муроҷиат кунед.';

  @override
  String get createPassword => 'Парол созед';

  @override
  String get createPasswordSubtitle => 'Барои аккаунтатон пароли нав созед';

  @override
  String get createPasswordSaveButton => 'Паролро нигоҳ доштан';

  @override
  String get enterOtp => 'Рамзи тасдиқро ворид кунед';

  @override
  String get otpSent => 'Рамз ба рақами шумо фиристода шуд';

  @override
  String get wrongCode => 'Рамз нодуруст аст ё мӯҳлаташ гузаштааст';

  @override
  String get otpPageTitle => 'Тасдиқ';

  @override
  String otpInstructions(String destination) {
    return 'Рамзи 6-рақамаро, ки ба ин ҷо фиристода шуд, ворид кунед:\n$destination';
  }

  @override
  String get otpResendButton => 'Рамзро аз нав фиристодан';

  @override
  String otpResendCountdown(String seconds) {
    return 'Фиристодани такрорӣ баъд аз $seconds сония';
  }

  @override
  String get phoneHint => '+992XXXXXXXXX';

  @override
  String get loginWelcome => 'Хуш омадед!';

  @override
  String get registerWelcome => 'Аккаунт созед';

  @override
  String get confirmPassword => 'Паролро такрор кунед';

  @override
  String get noAccount => 'Аккаунт надоред?';

  @override
  String get hasAccount => 'Аккаунт доред?';

  @override
  String get registerTitle => 'Бақайдгирӣ';

  @override
  String get registerSubtitle => 'Барои идораи магазин аккаунт созед';

  @override
  String get registerEmailLabel => 'Почтаи электронӣ (ихтиёрӣ)';

  @override
  String get registerEmailHelper =>
      'Барои барқарор кардани парол кӯмак мекунад';

  @override
  String get registerPhoneTaken =>
      'Ин рақам аллакай сабт шудааст. Агар шуморо магазин илова карда бошад, бо рамзи даъват ворид шавед.';

  @override
  String get registerPasswordSameAsContact =>
      'Парол набояд бо рақами телефон ё почта якхела бошад';

  @override
  String get inviteCode => 'Рамзи даъват';

  @override
  String get acceptInviteTitle => 'Бо рамзи даъват ворид шудан';

  @override
  String get acceptInviteSubtitle =>
      'Рақамеро, ки магазин шуморо бо он илова кардааст, ва рамзеро, ки ба шумо додаанд, ворид кунед. Паролро худатон созед.';

  @override
  String get acceptInviteWrongCode =>
      'Рамз нодуруст аст ё дигар амал намекунад. Аз магазин рамзи нав пурсед.';

  @override
  String get onboardingTitle1 => 'Магазинро идора кунед';

  @override
  String get onboardingTitle2 => 'Фурӯши тез';

  @override
  String get onboardingTitle3 => 'Ҳисоби молҳо';

  @override
  String get onboardingTitle4 => 'Таҳлил';

  @override
  String get onboardingDesc1 =>
      'Назорати пурра бар тиҷорати шумо дар як барнома';

  @override
  String get onboardingDesc2 =>
      'Фурӯшро дар чанд сония бо кассаи қулай анҷом диҳед';

  @override
  String get onboardingDesc3 =>
      'Бақияи молҳо, воридот ва содиротро пайгирӣ кунед';

  @override
  String get onboardingDesc4 =>
      'Ҳисоботи муфассал дар бораи даромад, фоида ва фурӯш';

  @override
  String get onboardingSalesDesc =>
      'Дар кассаи қулай фурӯшро дар чанд сония анҷом диҳед';

  @override
  String get onboardingInventoryDesc =>
      'Назорати пурраи анбор: воридот, хароҷот ва бақия дар вақти воқеӣ';

  @override
  String get onboardingAnalyticsDesc =>
      'Даромад, фоида ва омори фурӯш дар як экран';

  @override
  String get onboardingOfflineTitle => 'Бе интернет кор мекунад';

  @override
  String get onboardingOfflineDesc =>
      'Бе интернет фурӯшед, маълумот худкор ҳамоҳанг мешавад';

  @override
  String get skip => 'Гузаштан';

  @override
  String get getStarted => 'Оғоз кардан';

  @override
  String get createStore => 'Магазин созед';

  @override
  String get storeName => 'Номи магазин';

  @override
  String get createStoreNameRequiredError => 'Номро ворид кунед';

  @override
  String get storeCategory => 'Навъи магазин';

  @override
  String get storeAddress => 'Суроғаи магазин';

  @override
  String get createStoreAddressLabel => 'Суроға (ихтиёрӣ)';

  @override
  String get createStorePhoneLabel => 'Телефони магазин (ихтиёрӣ)';

  @override
  String get grocery => 'Хӯрокворӣ';

  @override
  String get clothing => 'Пӯшок';

  @override
  String get electronics => 'Электроника';

  @override
  String get hardware => 'Масолеҳи сохтмонӣ';

  @override
  String get pharmacy => 'Дорухона';

  @override
  String get other => 'Дигар';

  @override
  String get currency => 'Асъор';

  @override
  String get myStoresEditTitle => 'Магазинро таҳрир кардан';

  @override
  String get myStoresAddTitle => 'Магазин илова кардан';

  @override
  String get myStoresNameLabel => 'Ном *';

  @override
  String get myStoresCategoryLabel => 'Категория *';

  @override
  String get myStoresEmptyState => 'Магазин нест';

  @override
  String get myStoresActiveStatus => 'Фаъол';

  @override
  String get myStoresDeleteAction => 'Магазинро нест кардан';

  @override
  String get myStoresDeleteTitle => 'Магазин нест карда шавад?';

  @override
  String myStoresDeleteBody(String name) {
    return 'Магазини «$name» бо молҳо, фурӯшҳо ва ҳисоботҳояш барои шумо ва кормандонатон нопадид мешавад. Дар барнома онро баргардондан мумкин нест.';
  }

  @override
  String get products => 'Молҳо';

  @override
  String get addProduct => 'Мол илова кардан';

  @override
  String get editProduct => 'Молро таҳрир кардан';

  @override
  String get newProductTitle => 'Моли нав';

  @override
  String get addProductStepBasic => 'Асосӣ';

  @override
  String get addProductStepPrices => 'Нархҳо';

  @override
  String get addProductStepStock => 'Анбор';

  @override
  String get addProductNameRequiredLabel => 'Номи мол *';

  @override
  String get addProductSkuLabel => 'Артикул (SKU)';

  @override
  String get addProductImageSizeHint => 'JPG, PNG то 5 МБ';

  @override
  String get addProductInitialQuantityLabel => 'Миқдори аввала *';

  @override
  String get addProductQuantityRequiredError => 'Миқдорро ворид кунед';

  @override
  String get addProductMinStockLabel => 'Бақияи камтарин';

  @override
  String get addProductPhotoSectionLabel => 'Акси мол';

  @override
  String get addProductTapToUploadHint => 'Барои боркунӣ пахш кунед';

  @override
  String get addProductSavedSyncingMessage =>
      'Мол нигоҳ дошта шуд. Ҳамоҳангсозӣ идома дорад.';

  @override
  String get addProductSavedMessage => 'Мол нигоҳ дошта шуд';

  @override
  String get addProductSavedWithoutPhotoMessage =>
      'Мол нигоҳ дошта шуд, вале бе акс: акс танҳо бо интернет бор мешавад. Онро дертар илова кунед';

  @override
  String get addPhotoLabel => 'Акс илова кардан';

  @override
  String get productName => 'Номи мол';

  @override
  String get productCountOne => 'мол';

  @override
  String get productCountFew => 'мол';

  @override
  String get productCountMany => 'мол';

  @override
  String get saleCountOne => 'фурӯш';

  @override
  String get saleCountFew => 'фурӯш';

  @override
  String get saleCountMany => 'фурӯш';

  @override
  String get itemName => 'Ном';

  @override
  String get barcode => 'Штрихкод';

  @override
  String get barcodeScannerTitle => 'Сканери штрихкод';

  @override
  String get barcodeScannerHint => 'Камераро ба штрихкод рост кунед';

  @override
  String get costPrice => 'Нархи харид';

  @override
  String get sellPrice => 'Нархи фурӯш';

  @override
  String get price => 'Нарх';

  @override
  String get wholesalePrice => 'Нархи яклухт';

  @override
  String get costPriceRequiredLabel => 'Арзиши аслӣ *';

  @override
  String get sellPriceRequiredLabel => 'Нархи фурӯш *';

  @override
  String get costPriceRequiredError => 'Арзиши аслиро ворид кунед';

  @override
  String get sellPriceRequiredError => 'Нархи фурӯшро ворид кунед';

  @override
  String get invalidFormatError => 'Формат нодуруст аст';

  @override
  String get wholeNumberOnlyError => 'Танҳо адади бутун';

  @override
  String quantityByPrice(String quantity, String price) {
    return '$quantity × $price';
  }

  @override
  String get quantityDecimalsError => 'Пас аз вергул на бештар аз се рақам';

  @override
  String quantityMaxError(String value) {
    return 'На бештар аз $value';
  }

  @override
  String get enterName => 'Номро ворид кунед';

  @override
  String get enterQuantityHint => 'Миқдорро ворид кунед';

  @override
  String get enterCostPriceHint => 'Арзиши аслиро ворид кунед';

  @override
  String get phoneRequired => 'Рақами телефонро ворид кунед';

  @override
  String get passwordMinLength => 'Камаш 6 аломат';

  @override
  String get passwordsDoNotMatch => 'Паролҳо мувофиқ нестанд';

  @override
  String get invalidAmount => 'Маблағ нодуруст аст';

  @override
  String get amountMustBePositive => 'Маблағ бояд аз 0 зиёд бошад';

  @override
  String amountExceedsMax(String maxAmount) {
    return 'Маблағ аз $maxAmount зиёд буда наметавонад';
  }

  @override
  String get invalidValue => 'Қимат нодуруст аст';

  @override
  String get percentRangeError => 'Аз 0 то 100';

  @override
  String get percentRangeErrorFrom1 => 'Аз 1 то 100';

  @override
  String get quantity => 'Миқдор';

  @override
  String get quantityShort => 'Миқдор';

  @override
  String get category => 'Категория';

  @override
  String get categories => 'Категорияҳо';

  @override
  String get categoriesEditTitle => 'Категорияро таҳрир кардан';

  @override
  String get categoriesNewTitle => 'Категорияи нав';

  @override
  String get categoriesDeleteTitle => 'Категория нест карда шавад?';

  @override
  String get categoriesEmptyTitle => 'Категория нест';

  @override
  String get categoriesEmptySubtitle =>
      'Барои молҳоятон категорияи аввалро созед';

  @override
  String get categoriesEmptyButton => 'Категория сохтан';

  @override
  String get allCategories => 'Ҳамаи категорияҳо';

  @override
  String get uncategorized => 'Бе категория';

  @override
  String get unit => 'Воҳиди ченак';

  @override
  String get pcs => 'дона';

  @override
  String get kg => 'кг';

  @override
  String get liter => 'л';

  @override
  String get meter => 'м';

  @override
  String get pack => 'қут';

  @override
  String get box => 'қуттӣ';

  @override
  String get unitPiece => 'Дона';

  @override
  String get unitKilogram => 'Килограмм';

  @override
  String get unitLiter => 'Литр';

  @override
  String get unitMeter => 'Метр';

  @override
  String get unitBox => 'Қуттӣ';

  @override
  String get unitPack => 'Баста';

  @override
  String get inStock => 'Дар анбор';

  @override
  String get outOfStock => 'Дар анбор нест';

  @override
  String get lowStock => 'Дар анбор кам';

  @override
  String get importProducts => 'Воридоти молҳо';

  @override
  String get importProductsSubtitle =>
      'Рӯйхати молҳоро аз файли Excel (.xlsx) бор кунед.\nБарои формати дуруст қолабро боргирӣ кунед.';

  @override
  String get importProductsSelectFile => 'Файлро интихоб кардан';

  @override
  String get importProductsDownloadTemplate => 'Қолабро боргирӣ кардан';

  @override
  String importProductsFoundCount(String count) {
    return '$count мол ёфт шуд';
  }

  @override
  String importProductsErrorsBadge(String count) {
    return '$count хато';
  }

  @override
  String importProductsRowError(String row, String message) {
    return 'Сатри $row: $message';
  }

  @override
  String importProductsConfirmButton(String count) {
    return '$count молро ворид кардан';
  }

  @override
  String get importProductsCompleted => 'Воридот анҷом ёфт';

  @override
  String importProductsCreatedCount(String count) {
    return 'Сохта шуд: $count';
  }

  @override
  String importProductsSkippedCount(String count) {
    return 'Гузаронда шуд: $count';
  }

  @override
  String importProductsErrorsSummary(String count) {
    return 'Хатоҳо: $count';
  }

  @override
  String importProductsMoreErrorsCount(String count) {
    return '...ва боз $count';
  }

  @override
  String get importProductsNotExcelError =>
      'Файл кушода нашуд. Ҷадвалро дар формати Excel (.xlsx) нигоҳ доред ва аз нав бор кунед';

  @override
  String get importProductsEmptyError =>
      'Дар файл мол нест. Қолабро пур кунед ва аз нав бор кунед';

  @override
  String get importProductsTooMuchError =>
      'Дар файл маълумот хеле зиёд аст. Танҳо рӯйхати молҳоро гузоред, то 1000 сатр';

  @override
  String get importProductsTooComplexError =>
      'Ҷадвал аз сабаби ороиши мураккаб хонда нашуд. Молҳоро ба қолаби мо нусха кунед ва онро бор кунед';

  @override
  String get importProductsTemplateSaved =>
      'Қолаб боргирӣ шуд, вале дар телефон барномаи ҷадвал нест. Файлро ба ҷое фиристед, ки Excel дорад';

  @override
  String get scanBarcode => 'Штрихкодро скан кунед';

  @override
  String get step1BasicInfo => 'Маълумоти асосӣ';

  @override
  String get step2PriceStock => 'Нарх ва бақия';

  @override
  String get step3Additional => 'Иловагӣ';

  @override
  String get sku => 'Артикул';

  @override
  String get noProducts => 'Мол нест';

  @override
  String get noProductsFound => 'Мол ёфт нашуд';

  @override
  String get emptyProductsTitle => 'Моли аввалини худро илова кунед';

  @override
  String get emptyProductsSubtitle =>
      'Ба магазинатон мол илова кунед, то фурӯш ва анборро идора намоед';

  @override
  String get importFromExcel => 'Воридот аз Excel';

  @override
  String get productSearchHint => 'Ҷустуҷӯи мол';

  @override
  String get productFilterLowStock => 'Тамом шуда истодааст';

  @override
  String get productFilterAttention => 'Диққат лозим аст';

  @override
  String get productsEmptyFilteredTitle => 'Аз рӯи филтр мол нест';

  @override
  String get productsEmptyAddSubtitle => 'Ба феҳрист моли аввалро илова кунед';

  @override
  String get productsEmptyFilteredSubtitle =>
      'Филтр ё дархости ҷустуҷӯро иваз карда бинед';

  @override
  String productSkuLine(String sku) {
    return 'Арт: $sku';
  }

  @override
  String productStockQuantityLine(String value) {
    return 'Дар анбор: $value';
  }

  @override
  String get productStatusActive => 'Фаъол';

  @override
  String get productStatusInactive => 'Ғайрифаъол';

  @override
  String get productDetailUnitLabel => 'Воҳид';

  @override
  String productDetailCurrentStockLine(String qty, String unit) {
    return 'Бақияи ҷорӣ: $qty $unit';
  }

  @override
  String productDetailMinStockLine(String qty, String unit) {
    return 'Камтарин: $qty $unit';
  }

  @override
  String get productDetailBarcodeLabel => 'Штрихкод';

  @override
  String get productDetailStockAvailabilityTitle => 'Мавҷудият дар анбор';

  @override
  String get productDetailInfoSectionTitle => 'Маълумот';

  @override
  String get productDetailSellButton => 'Фурӯхтан';

  @override
  String get productDetailDeleteConfirmTitle => 'Мол нест карда шавад?';

  @override
  String get productDetailMovementHistoryLoadError =>
      'Таърихи ҳаракат бор нашуд';

  @override
  String get productDetailMovementHistoryTitle => 'Таърихи ҳаракат';

  @override
  String get productDetailNoMovements => 'Ҳаракат нест';

  @override
  String get productDetailBatchNoDataMessage =>
      'Дар бораи хариди охирин маълумот нест. Воридотро ба қайд гиред, то баргашти хароҷоти партияро бинед.';

  @override
  String get productDetailBatchPayabilityTitle => 'Баргашти хароҷоти партия';

  @override
  String get productDetailBatchCostLabel => 'Арзиши аслии партия';

  @override
  String get productDetailBatchRevenueLabel => 'Даромад аз партия';

  @override
  String get productDetailBatchProfitEarnedLabel => 'Фоидаи бадастомада';

  @override
  String get productDetailBatchTimeToPaybackLabel =>
      'То баргашти хароҷоти партия';

  @override
  String get productDetailBatchPaidOffLabel => 'Партия хароҷоташро баровард';

  @override
  String get productDetailStockRemainingLabel => 'Бақия';

  @override
  String productDetailStockRemainingValue(String qty, String value) {
    return '$qty ба маблағи $value';
  }

  @override
  String productDetailBatchPaybackPercentLine(String percent) {
    return '$percent% баргашт';
  }

  @override
  String get pos => 'Касса';

  @override
  String get checkout => 'Фурӯшро анҷом додан';

  @override
  String get cart => 'Сабад';

  @override
  String get emptyCart => 'Сабад холӣ аст';

  @override
  String get subtotal => 'Ҷамъи қисмӣ';

  @override
  String get discount => 'Тахфиф';

  @override
  String get total => 'Ҳамагӣ';

  @override
  String get totalCaps => 'ҲАМАГӢ';

  @override
  String totalTjsLine(String amount) {
    return 'Ҳамагӣ: $amount TJS';
  }

  @override
  String get cash => 'Нақд';

  @override
  String get card => 'Корт';

  @override
  String get cardPaymentConfirmTitle => 'Бо корт пардохт мешавад?';

  @override
  String cardPaymentConfirmMessage(String total) {
    return 'Маблағи пардохт: $total';
  }

  @override
  String get debt => 'Қарз';

  @override
  String get mixed => 'Пардохти омехта';

  @override
  String get paymentMixedShort => 'Омехта';

  @override
  String get posCheckoutSearchHint => 'Ҷустуҷӯ аз рӯи ном';

  @override
  String get posCheckoutEmptyCartSubtitle =>
      'Молро тавассути ҷустуҷӯ ёбед ё аз рӯйхати боло интихоб кунед';

  @override
  String posCheckoutCartHeader(String count, String word) {
    return 'Сабад ($count $word)';
  }

  @override
  String posCheckoutCta(String total) {
    return 'Фурӯшро анҷом додан — $total';
  }

  @override
  String posCheckoutBirthdayDiscountLabel(String percent) {
    return 'Зодрӯз (-$percent%)';
  }

  @override
  String posCheckoutPointsRedeemPreview(String points, String value) {
    return '$points хол = -$value TJS';
  }

  @override
  String posCheckoutPointsAvailableInline(String points) {
    return '$points хол дастрас аст';
  }

  @override
  String get posCheckoutRedeemPointsTitle => 'Холҳоро истифода бурдан';

  @override
  String posCheckoutPointsAvailableLabel(String points) {
    return 'Дастрас: $points хол';
  }

  @override
  String posCheckoutDiscountPreview(String amount) {
    return 'Тахфиф: -$amount TJS';
  }

  @override
  String get posCheckoutDiscountTooBig =>
      'Тахфиф аз маблағи чек зиёд буда наметавонад';

  @override
  String get posCheckoutFreeSaleTitle => 'Ройгон дода шавад?';

  @override
  String get posCheckoutFreeSaleBody =>
      'Тахфиф ба маблағи чек баробар аст: харидор чизе намепардозад.';

  @override
  String get posCheckoutDiscountPercentHint => 'Фоиз';

  @override
  String get posCheckoutDiscountAmountHint => 'Маблағ';

  @override
  String posCheckoutStoreDiscountLine(String name, String value) {
    return '$name: $value';
  }

  @override
  String get posCheckoutStoreDiscountsFailed =>
      'Тахфифҳои магазин бор нашуданд';

  @override
  String get transfer => 'Интиқол';

  @override
  String get paidAmount => 'Пардохт шуд';

  @override
  String get change => 'Баргардонӣ';

  @override
  String get debtAmount => 'Маблағи қарз';

  @override
  String get addToCart => 'Ба сабад';

  @override
  String get removeFromCart => 'Аз сабад хориҷ кардан';

  @override
  String get clearCart => 'Сабадро холӣ кардан';

  @override
  String get cartMaxStockReached => 'Дар анбор дигар нест';

  @override
  String get cartRestoreDialogTitle => 'Сабад барқарор карда шавад?';

  @override
  String cartRestoreDialogMessage(String time, String count) {
    return 'Сабади нигоҳдошташуда ёфт шуд ($time, $count мол).';
  }

  @override
  String get saleSuccess => 'Фурӯш анҷом дода шуд';

  @override
  String get saleSuccessTitle => 'Фурӯш анҷом дода шуд!';

  @override
  String saleSuccessChangeLine(String amount) {
    return 'Бақия: $amount';
  }

  @override
  String get saleSuccessSendToTelegramButton => 'Ба Telegram фиристодан';

  @override
  String saleSuccessReceiptShareTextWhatsapp(String receiptNo, String total) {
    return 'Чек №$receiptNo\nҲамагӣ: $total TJS';
  }

  @override
  String saleSuccessReceiptShareTextSms(String receiptNo, String total) {
    return 'Чек №$receiptNo, Ҳамагӣ: $total TJS';
  }

  @override
  String get receiptNo => 'Чек №';

  @override
  String get receiptQtyAbbrev => 'Миқ.';

  @override
  String get receiptQtyAbbrevShort => 'Миқ';

  @override
  String receiptPointsEarnedLine(String points) {
    return 'Холҳои ҳисобшуда: +$points';
  }

  @override
  String receiptPointsBalanceLine(String points) {
    return 'Бақияи шумо: $points хол';
  }

  @override
  String get printReceipt => 'Чопи чек';

  @override
  String get printReceiptButton => 'Чекро чоп кардан';

  @override
  String get shareReceipt => 'Фиристодани чек';

  @override
  String get newSale => 'Фурӯши нав';

  @override
  String get payment => 'Пардохт';

  @override
  String get receipt => 'Чек';

  @override
  String get sales => 'Фурӯш';

  @override
  String get salesHistory => 'Таърихи фурӯш';

  @override
  String get salesFilterSheetTitle => 'Филтрҳо';

  @override
  String get salesFilterReset => 'Аз нав танзим кардан';

  @override
  String get salesFilterCustomDates => 'Санаҳоро интихоб кардан';

  @override
  String get salesFilterPaymentTypeSectionLabel => 'Навъи пардохт';

  @override
  String get debtLabel => 'Қарз';

  @override
  String get salesFilterStatusSectionLabel => 'Ҳолат';

  @override
  String get salesFilterStatusCompleted => 'Иҷро шуд';

  @override
  String get salesFilterStatusCancelled => 'Бекор шуд';

  @override
  String get salesHistoryCustomDateChip => 'Интихоб';

  @override
  String get salesHistoryEmptySubtitle =>
      'Таърихи фурӯш баъд аз амалиёти аввал дар ин ҷо пайдо мешавад';

  @override
  String salesHistoryStatsLine(String count, String word, String amount) {
    return '$count $word  |  $amount';
  }

  @override
  String salesHistorySkippedRowsLine(String count, String word) {
    return '$count $word гузаронда шуд';
  }

  @override
  String salesHistorySaleSummaryLine(
    String customer,
    String itemsCount,
    String word,
  ) {
    return '$customer  •  $itemsCount $word';
  }

  @override
  String get recordsCountOne => 'сабт';

  @override
  String get recordsCountFew => 'сабт';

  @override
  String get recordsCountMany => 'сабт';

  @override
  String get todaySales => 'Фурӯши имрӯза';

  @override
  String get transactionDetail => 'Тафсилоти амалиёт';

  @override
  String get transactionDetailRefundedLabel => 'Баргардонида шуд';

  @override
  String get transactionDetailStatusReturned => 'Баргардонида шуд';

  @override
  String get transactionDetailInfoSectionTitle => 'Маълумот';

  @override
  String get transactionDetailNoItemsData => 'Маълумот дар бораи мол нест';

  @override
  String get transactionDetailStatusPaid => 'Пардохт шуд';

  @override
  String transactionDetailReceiptTitle(String receiptNo) {
    return 'Чек $receiptNo';
  }

  @override
  String get transactionDetailRetailCustomerFallback => 'Чакана';

  @override
  String get refund => 'Баргардонӣ';

  @override
  String get refundConfirmTitle => 'Баргардонӣ тасдиқ карда шавад?';

  @override
  String refundConfirmBody(String amount, String count) {
    return 'Маблағи баргардонӣ: $amount\nМолҳои интихобшуда: $count';
  }

  @override
  String get refundInstructionBanner =>
      'Молҳоро барои баргардонӣ интихоб кунед';

  @override
  String get refundSelectAll => 'Ҳамаро интихоб кардан';

  @override
  String get refundDeselectAll => 'Интихобро бекор кардан';

  @override
  String get refundReasonLabel => 'Сабаби баргардонӣ';

  @override
  String get refundReasonHint => 'Сабаби баргардониро нависед';

  @override
  String get refundTotalLabel => 'Маблағи баргардонӣ:';

  @override
  String get refundSubmitButton => 'Баргардониро анҷом додан';

  @override
  String get completed => 'Анҷом дода шуд';

  @override
  String get returned => 'Баргардонида шуд';

  @override
  String get partiallyReturned => 'Қисман баргардонида шуд';

  @override
  String get cancelled => 'Бекор карда шуд';

  @override
  String get noSales => 'Фурӯш нест';

  @override
  String get noSalesYet => 'Ҳоло фурӯш нест';

  @override
  String get emptySalesSubtitle =>
      'Дар касса фурӯши аввалро анҷом диҳед, он дар ин ҷо пайдо мешавад';

  @override
  String get emptySalesGoToCheckout => 'Гузаштан ба касса';

  @override
  String get stockIntake => 'Воридоти мол';

  @override
  String get stockIntakeSearchHint => 'Мол барои воридот ёфтан';

  @override
  String get stockIntakeEmptyState => 'Барои сабти воридот молро ёбед';

  @override
  String stockIntakeRemainingLine(String quantity, String unit) {
    return 'Бақия: $quantity $unit';
  }

  @override
  String stockIntakePriceLine(String price) {
    return 'Нарх: $price';
  }

  @override
  String get stockIntakeCostPerUnitLabel => 'Арзиши аслӣ (барои як воҳид)';

  @override
  String get stockIntakeTotalCostLabel => 'Арзиши умумӣ';

  @override
  String get stockMovement => 'Ҳаракати мол';

  @override
  String get purchase => 'Харид';

  @override
  String get sale => 'Фурӯш';

  @override
  String get returnType => 'Баргардонӣ';

  @override
  String get adjustment => 'Ислоҳ';

  @override
  String get writeOff => 'Ҳисобзадоӣ';

  @override
  String get intakeType => 'Воридот';

  @override
  String get movementSale => 'Фурӯхта шуд';

  @override
  String get movementReturn => 'Баргардонӣ аз харидор';

  @override
  String get movementTransfer => 'Кӯчонидан';

  @override
  String get supplier => 'Таъминкунанда';

  @override
  String get selectSupplier => 'Таъминкунандаро интихоб кунед';

  @override
  String get dashboard => 'Асосӣ';

  @override
  String get todayRevenue => 'Даромади имрӯза';

  @override
  String get todayProfit => 'Фоидаи имрӯза';

  @override
  String get totalProducts => 'Ҳамагӣ молҳо';

  @override
  String get monthlySales => 'Фурӯши моҳона';

  @override
  String get quickActions => 'Амалҳои тез';

  @override
  String get profit => 'Фоида';

  @override
  String get margin => 'Маржа';

  @override
  String get costOfGoods => 'Арзиши аслӣ';

  @override
  String get more => 'Бештар';

  @override
  String get moreSalesFinanceTitle => 'Фурӯш ва молия';

  @override
  String get moreStaffTitle => 'Кормандон';

  @override
  String get moreRolesAndPermissions => 'Вазифаҳо ва ҳуқуқҳо';

  @override
  String get moreCounterpartiesTitle => 'Шарикон';

  @override
  String get moreClients => 'Муштариён';

  @override
  String get moreStoreTitle => 'Магазин';

  @override
  String get moreMyStores => 'Магазинҳои ман';

  @override
  String get offline => 'Пайвасти интернет нест. Офлайн кор мекунем.';

  @override
  String get offlineBannerNoConnection => 'Интернет нест';

  @override
  String offlineBannerQueuedMessage(String count) {
    return 'Режими офлайн · $count дар навбат';
  }

  @override
  String get offlineBannerSyncing => 'Ҳамоҳангсозӣ...';

  @override
  String offlineBannerSyncErrorMessage(String count) {
    return 'Хатои ҳамоҳангсозӣ · $count фиристода нашуд';
  }

  @override
  String offlineBannerPendingMessage(String count) {
    return '$count амал ҳамоҳангсозиро интизор аст';
  }

  @override
  String get offlineBannerShowFailed => 'Дидан';

  @override
  String get offlineResetSyncStatusButton =>
      'Ҳолати ҳамоҳангсозиро аз нав танзим кардан';

  @override
  String get offlineResetSyncStatusTitle =>
      'Ҳолати ҳамоҳангсозӣ аз нав танзим шавад?';

  @override
  String get offlineResetSyncStatusBody =>
      'Қайди вақти ҳамоҳангсозии охирин дар ин дастгоҳ тоза мешавад. Маълумоти дохили телефон нест намешавад.';

  @override
  String get offlineResetSyncStatusConfirm => 'Аз нав танзим кардан';

  @override
  String get offlineSyncErrorPartialDetail => 'як қисми амалҳо ҳамоҳанг нашуд';

  @override
  String get offlineAllSynced => 'Ҳама чиз ҳамоҳанг шуд';

  @override
  String offlinePendingOpsCount(String count) {
    return '$count амал дар навбат';
  }

  @override
  String offlineLastSyncLabel(String date) {
    return 'Ҳамоҳангсозии охирин: $date';
  }

  @override
  String get offlineNeverSynced => 'Ҳамоҳангсозӣ ҳоло нашудааст';

  @override
  String get offlineSyncingButton => 'Ҳамоҳангсозӣ...';

  @override
  String get offlineSyncNowButton => 'Ҳозир ҳамоҳанг кардан';

  @override
  String get offlineAutoSyncLabel => 'Ҳамоҳангсозии худкор';

  @override
  String get offlineAutoSyncDescription =>
      'Ҳангоми пайваст шудан ба шабака ҳамоҳанг кардан';

  @override
  String get offlineInfoBody =>
      'Дар режими офлайн ҳамаи амалҳо дар телефон нигоҳ дошта мешаванд ва баъди пайдо шудани интернет худкор ҳамоҳанг мешаванд.';

  @override
  String get offlineDataSectionLabel => 'Маълумот';

  @override
  String offlineFailedOpsCount(String count) {
    return 'Фиристода нашуд: $count';
  }

  @override
  String get offlineFailedTitle => 'Сервер қабул накард';

  @override
  String get offlineFailedBody =>
      'Ин амалҳо танҳо дар ҳамин телефон ҳастанд. Сабабро ислоҳ кунед ва онҳоро аз нав фиристед.';

  @override
  String get offlineFailedRetryButton => 'Аз нав фиристодан';

  @override
  String get offlineFailedDiscardTitle => 'Амал нест карда шавад?';

  @override
  String offlineFailedDiscardBody(String operation) {
    return '«$operation» аз ин телефон нопадид мешавад, дар сервер бошад, он нест. Онро баргардондан мумкин намешавад.';
  }

  @override
  String offlineFailedReasonWhole(String product) {
    return '«$product» танҳо бутун фурӯхта мешавад';
  }

  @override
  String offlineFailedReasonStock(String product, String available) {
    return 'Моли «$product» намерасад, дар анбор $available';
  }

  @override
  String offlineFailedReasonStockGone(String product) {
    return 'Моли «$product» аллакай дар кассаи дигар фурӯхта шуд';
  }

  @override
  String get offlineOperationShift => 'Кушодани навбат';

  @override
  String get offlineOperationStock => 'Ҳаракати мол';

  @override
  String get offlineOperationDebtPayment => 'Пардохти қарз';

  @override
  String get offlineOperationSupplierPayment => 'Пардохт ба таъминкунанда';

  @override
  String get dashboardGreeting => 'Салом 👋';

  @override
  String get dashboardStoreFallback => 'Магазин';

  @override
  String get dashboardSelectStoreTitle => 'Магазинро интихоб кунед';

  @override
  String get dashboardOperationsTitle => 'Амалиётҳо';

  @override
  String get dashboardStockTitle => 'Бақия дар анбор';

  @override
  String dashboardStockSubtitle(String count, String word) {
    return '$count $word';
  }

  @override
  String dashboardStockSubtitleLow(String count, String word, String lowCount) {
    return '$count $word · $lowCount кам';
  }

  @override
  String get dashboardCustomerOwedTitle => 'Аз шумо қарздоранд';

  @override
  String get dashboardCustomerOwedSubtitle => 'Қарзи муштариён аз фурӯш';

  @override
  String get dashboardSupplierOwedTitle => 'Шумо қарздоред';

  @override
  String get dashboardSupplierOwedSubtitle => 'Қарз ба таъминкунандагон';

  @override
  String get dashboardInventorySubtitle => 'Бақияи воқеиро санҷидан';

  @override
  String get dashboardRecentSalesTitle => 'Фурӯшҳои охирин';

  @override
  String get dashboardAllSalesLink => 'Ҳамаи фурӯшҳо >';

  @override
  String get dashboardRevenueToday => 'Даромади имрӯз';

  @override
  String get dashboardRevenueWeek => 'Даромади ҳафта';

  @override
  String get dashboardRevenueMonth => 'Даромади моҳ';

  @override
  String get dashboardRevenuePeriod => 'Даромади давра';

  @override
  String dashboardSalesCountLabel(String count, String word) {
    return '$count $word';
  }

  @override
  String dashboardAvgCheckLabel(String value) {
    return 'Чеки миёна $value';
  }

  @override
  String dashboardSaleReceiptLabel(String receiptNo) {
    return 'Чек №$receiptNo';
  }

  @override
  String get inventoryTitle => 'Инвентаризатсия';

  @override
  String get inventoryCountIntro =>
      'Инвентаризатсияро оғоз кунед, то бақияи воқеии молҳоро бо интизорӣ муқоиса намоед.';

  @override
  String get inventoryCountStart => 'Оғози инвентаризатсия';

  @override
  String get inventoryCountingTitle => 'Ҳисобкунӣ';

  @override
  String get inventoryCountEditHint =>
      'Рақамро пахш кунед ва нависед, ки дар раф чанд дона аст. Молҳои бе қайд тағйир намеёбанд.';

  @override
  String get inventoryCountNothingCounted =>
      'Ақаллан як молро ҳисоб кунед: рақамро пахш кунед ва нависед, ки дар раф чанд дона аст.';

  @override
  String inventoryExpectedLine(String expected) {
    return 'Интизорӣ: $expected';
  }

  @override
  String get inventoryResultsTitle => 'Натиҷаҳо';

  @override
  String get inventoryExpectedColumn => 'Интизорӣ';

  @override
  String get inventoryActualColumn => 'Воқеӣ';

  @override
  String get inventoryCountCompleted => 'Инвентаризатсия анҷом ёфт';

  @override
  String get inventoryCountUpdated => 'Бақияи молҳо бомуваффақият нав шуд.';

  @override
  String get customers => 'Харидорон';

  @override
  String get suppliers => 'Таъминкунандагон';

  @override
  String get addCustomer => 'Харидор илова кардан';

  @override
  String get addSupplier => 'Таъминкунанда илова кардан';

  @override
  String get totalDebt => 'Қарзи умумӣ';

  @override
  String get totalSpent => 'Ҳамагӣ сарф шуд';

  @override
  String get customer => 'Харидор';

  @override
  String get selectCustomer => 'Муштариро интихоб кунед';

  @override
  String get newCustomer => 'Муштарии нав';

  @override
  String get editCustomer => 'Муштариро таҳрир кардан';

  @override
  String get customerAdded => 'Муштарӣ илова шуд';

  @override
  String get customerUpdated => 'Маълумоти муштарӣ нав шуд';

  @override
  String get customerFormBirthdayLabel => 'Зодрӯз';

  @override
  String get customerFormPhoneLabel => 'Телефон (+992)';

  @override
  String get customerFormPhoneCodeError =>
      '9 рақамро ворид кунед, масалан 92 700 11 22';

  @override
  String get customerListSearchHint => 'Ҷустуҷӯи муштарӣ';

  @override
  String get customerListFilterDebt => 'Қарздор';

  @override
  String get customerListFilterVip => 'VIP';

  @override
  String get customerListFilterNew => 'Нав';

  @override
  String get customerListEmptyTitle => 'Ҳоло муштарӣ нест';

  @override
  String get customerListEmptySubtitle =>
      'Муштарии аввалро илова кунед, то фурӯш ва қарзҳоро пайгирӣ намоед';

  @override
  String get customerListEmptyButton => 'Муштарӣ илова кардан';

  @override
  String get customerListFilterEmptyTitle => 'Аз рӯи ин филтр муштарӣ нест';

  @override
  String get customerListFilterEmptySubtitle =>
      'Филтри дигарро интихоб карда бинед';

  @override
  String get customerListResetFilterButton => 'Филтрро бекор кардан';

  @override
  String get customerListNameHint => 'Номи муштариро ворид кунед';

  @override
  String get customerListAddConfirm => 'Илова кардан';

  @override
  String customerListStatsLine(String count, String debt) {
    return 'Муштариён: $count  |  Қарз: $debt';
  }

  @override
  String get customerListNoDebt => 'Қарз надорад';

  @override
  String customerListPurchasesLine(String amount) {
    return 'Харидҳо: $amount';
  }

  @override
  String get customerDetailPageTitle => 'Муштарӣ';

  @override
  String get customerDetailSpentLabel => 'Сарф шуд';

  @override
  String get customerDetailLoyaltyHistoryTitle => 'Таърихи холҳо';

  @override
  String customerDetailPointsLine(String sign, String points) {
    return '$sign$points хол';
  }

  @override
  String customerDetailPointsExpiryLine(String date) {
    return 'то $date';
  }

  @override
  String get newSupplier => 'Таъминкунандаи нав';

  @override
  String get editSupplier => 'Таъминкунандаро таҳрир кардан';

  @override
  String get supplierAdded => 'Таъминкунанда илова шуд';

  @override
  String get supplierUpdated => 'Маълумоти таъминкунанда нав шуд';

  @override
  String get supplierListSearchHint => 'Ҷустуҷӯи таъминкунанда';

  @override
  String get supplierListEmptyTitle => 'Ҳоло таъминкунанда нест';

  @override
  String get supplierListEmptySubtitle =>
      'Таъминкунандаи аввалро илова кунед, то таъминот ва қарзҳоро пайгирӣ намоед';

  @override
  String get supplierListNameHint => 'Номи таъминкунандаро ворид кунед';

  @override
  String get supplierListAddConfirm => 'Илова кардан';

  @override
  String get address => 'Суроға';

  @override
  String get settings => 'Танзимот';

  @override
  String get profile => 'Профил';

  @override
  String get language => 'Забон';

  @override
  String get theme => 'Мавзӯъ';

  @override
  String get darkMode => 'Мавзӯи торик';

  @override
  String get notifications => 'Огоҳиномаҳо';

  @override
  String get about => 'Дар бораи барнома';

  @override
  String get notificationSettingsPageTitle => 'Танзимоти огоҳиномаҳо';

  @override
  String get notificationSettingsSubtitle =>
      'Интихоб кунед, ки кадом огоҳиномаҳоро гирифтан мехоҳед';

  @override
  String get notificationSettingsLowStockTitle => 'Бақияи кам';

  @override
  String get notificationSettingsLowStockSubtitle =>
      'Вақте ки мол дар анбор тамом мешавад';

  @override
  String get notificationSettingsNewSaleSubtitle =>
      'Вақте ки кассир фурӯшро анҷом медиҳад';

  @override
  String get notificationSettingsShiftClosedTitle => 'Пӯшидани навбат';

  @override
  String get notificationSettingsShiftClosedSubtitle =>
      'Вақте ки навбат пӯшида мешавад';

  @override
  String get notificationSettingsDeliveryTitle => 'Расонидан анҷом ёфт';

  @override
  String get notificationSettingsDeliverySubtitle =>
      'Вақте ки курйер фармоишро расонд';

  @override
  String get notificationSettingsDebtReminderTitle => 'Ёдоварии қарз';

  @override
  String get notificationSettingsDebtReminderSubtitle =>
      'Қарзҳои муҳлатгузаштаи муштариён (> 7 рӯз)';

  @override
  String get notificationSettingsStaleProductTitle => 'Моли хобида';

  @override
  String get notificationSettingsStaleProductSubtitle =>
      'Огоҳ кардан, агар мол N рӯз фурӯхта нашавад ва бақия ҳанӯз зиёд бошад';

  @override
  String get notificationSettingsDaysWithoutSaleLabel => 'Рӯзҳои бе фурӯш';

  @override
  String get notificationSettingsRemainingPercentLabel => 'Бақия, % аз партия';

  @override
  String debtReminderDueTomorrowBody(String customer, String amount) {
    return '$customer $amount TJS қарздор аст. Муҳлати пардохт фардо.';
  }

  @override
  String get debtReminderDueTodayTitle => 'Муҳлати пардохти қарз';

  @override
  String debtReminderDueTodayBody(String customer, String amount) {
    return '$customer $amount TJS қарздор аст. Муҳлати пардохт имрӯз!';
  }

  @override
  String get debtReminderOverdueTitle => 'Қарзи муҳлатгузашта';

  @override
  String debtReminderOverdueBody(String customer, String amount) {
    return '$customer: муҳлати қарзи $amount TJS гузашт';
  }

  @override
  String get lowStockAlertTitle => 'Мол дар анбор кам аст';

  @override
  String lowStockAlertBody(String product, String quantity) {
    return '$product: $quantity монд';
  }

  @override
  String get notificationsEmptyState => 'Огоҳинома нест';

  @override
  String get impersonationAccessGranted => 'Дастрасӣ дода шуд';

  @override
  String get impersonationRequestRejected => 'Дархост рад шуд';

  @override
  String get impersonationRequestFailedMessage =>
      'Дархост коркард нашуд, шояд он дигар фаъол набошад';

  @override
  String get impersonationBannerMessage =>
      'Шумо ҳамчун дастгирии Dukon ворид шудед';

  @override
  String get impersonationBannerEndSession => 'Анҷоми сессия';

  @override
  String get settingsLogoutTitle => 'Баромад';

  @override
  String get settingsLogoutConfirmBody =>
      'Шумо мутмаин ҳастед, ки баромадан мехоҳед?';

  @override
  String settingsPlanGateTitle(String plan) {
    return 'Дар тарифи $plan дастрас аст';
  }

  @override
  String get settingsPremiumGateBody =>
      'Пайвасти интернет-магазин дар тарифи PREMIUM дастрас аст. Ба PREMIUM гузаред, то бақия ва фармоишҳоро бо сомонаатон ҳамоҳанг кунед.';

  @override
  String get settingsPremiumGateLater => 'Дертар';

  @override
  String get settingsPremiumGateUpgrade => 'Гузаштан ба тарифҳо';

  @override
  String get settingsSectionIntegrations => 'Пайвастҳо';

  @override
  String get settingsTileStaff => 'Фурӯшандагон';

  @override
  String get settingsTileRoles => 'Вазифаҳо ва дастрасӣ';

  @override
  String get settingsTileReceiptTemplates => 'Қолабҳои чек';

  @override
  String get settingsTileTelegramBot => 'Боти Telegram';

  @override
  String get settingsTileKkm => 'ККМ / Фискализатсия';

  @override
  String get settingsTilePrinter => 'Принтери чек';

  @override
  String get settingsTileScanner => 'Сканер';

  @override
  String get settingsSectionApp => 'Барнома';

  @override
  String get settingsTileOfflineMode => 'Режими офлайн';

  @override
  String get settingsSynced => 'Ҳамоҳанг шуд';

  @override
  String settingsPendingSyncOps(String count) {
    return '$count дар навбат';
  }

  @override
  String get settingsSectionSubscription => 'Обуна';

  @override
  String get settingsPlanFallbackLabel => 'Тариф';

  @override
  String settingsPlanUntilDate(String plan, String date) {
    return '$plan то $date';
  }

  @override
  String get settingsChangePlan => 'Тарифро иваз кардан';

  @override
  String get settingsLogoutButton => 'Аз аккаунт баромадан';

  @override
  String get settingsDeleteAccountEntry => 'Аккаунтро нест кардан';

  @override
  String get deleteAccountTitle => 'Нест кардани аккаунт';

  @override
  String get deleteAccountWarning =>
      'Ин амалро баргардондан мумкин нест. Аккаунти шумо, магазинҳоятон ва ҳамаи маълумоти онҳо нест мешавад: молҳо, фурӯшҳо, муштариён, қарзҳо ва ҳисоботҳо.';

  @override
  String get deleteAccountPasswordLabel => 'Барои тасдиқ паролро ворид кунед';

  @override
  String get deleteAccountConfirmButton => 'Аккаунтро барои ҳамеша нест кардан';

  @override
  String get deleteAccountSuccess => 'Аккаунт нест карда шуд';

  @override
  String get deleteAccountStaffRemain =>
      'Дар магазин кормандон мондаанд. Онҳоро нест кунед ё магазинро супоред, баъд такрор кунед.';

  @override
  String get subscriptionFeatureSalesReport => 'Ҳисоботи фурӯш';

  @override
  String get subscriptionFeatureCurrencies => 'Асъорҳо';

  @override
  String get subscriptionFeatureAllReports => 'Ҳамаи ҳисоботҳо';

  @override
  String get subscriptionFeatureExportPdfExcel => 'Содирот ба PDF/Excel';

  @override
  String get subscriptionFeaturePrioritySupport => 'Дастгирии афзалиятнок';

  @override
  String subscriptionPriceLine(String amount) {
    return '$amount TJS/моҳ';
  }

  @override
  String subscriptionFeatureProductsLine(String count) {
    return '$count мол';
  }

  @override
  String subscriptionFeatureStaffLine(String count) {
    return '$count корманд';
  }

  @override
  String subscriptionFeatureDiscountsLine(String count) {
    return '$count тахфиф';
  }

  @override
  String get subscriptionFeatureUnlimited => 'Бе маҳдудият';

  @override
  String get subscriptionActiveStatus => 'Фаъол';

  @override
  String get subscriptionTrialStatus => 'Давраи санҷишӣ';

  @override
  String get subscriptionExpiredStatus => 'Муҳлаташ гузашт';

  @override
  String get subscriptionPastDueStatus => 'Пардохт дер мондааст';

  @override
  String get subscriptionUnknownStatus => 'Ҳолат номаълум аст';

  @override
  String subscriptionTrialDaysLeftLine(String days) {
    return 'Давраи санҷишӣ: $days рӯз монд';
  }

  @override
  String subscriptionExpiryUntilLine(String date) {
    return 'то $date';
  }

  @override
  String subscriptionAdminDiscountBadge(String percent) {
    return 'Тахфиф $percent%';
  }

  @override
  String get subscriptionPendingBannerText => 'Тасдиқи пардохт интизор аст';

  @override
  String get subscriptionCurrentPlanBadge => 'Тарифи ҷорӣ';

  @override
  String get subscriptionSelectPlanButton => 'Интихоб';

  @override
  String get subscriptionPaymentPendingStatus => 'Интизор';

  @override
  String get subscriptionPaymentConfirmedStatus => 'Тасдиқ шуд';

  @override
  String get subscriptionPaymentRejectedStatus => 'Рад шуд';

  @override
  String get subscriptionPaymentFailedStatus => 'Нагузашт';

  @override
  String get subscriptionPaymentRefundedStatus => 'Баргардонида шуд';

  @override
  String get subscriptionPaymentUnknownStatus => 'Ҳолат номаълум аст';

  @override
  String subscriptionPaymentDialogTitle(String plan) {
    return 'Пардохт — $plan';
  }

  @override
  String subscriptionPaymentAmountLine(String amount) {
    return 'Маблағ: $amount TJS';
  }

  @override
  String get subscriptionCardTransferMethod => 'Интиқол ба корт';

  @override
  String subscriptionPaymentMethodLine(String method) {
    return 'Усул: $method';
  }

  @override
  String subscriptionPaymentStatusLine(String status) {
    return 'Ҳолат: $status';
  }

  @override
  String subscriptionPaymentDateLine(String date) {
    return 'Сана: $date';
  }

  @override
  String subscriptionAdminNoteLine(String note) {
    return 'Эзоҳ: $note';
  }

  @override
  String get subscriptionReceiptLabel => 'Чек:';

  @override
  String get subscriptionReceiptImageUnavailable => 'Акс дастрас нест';

  @override
  String get subscriptionPlansSectionTitle => 'Тарифҳо';

  @override
  String get subscriptionCameraSource => 'Камера';

  @override
  String get subscriptionGallerySource => 'Галерея';

  @override
  String subscriptionPaymentSheetTitle(String plan) {
    return 'Пардохти тарифи «$plan»';
  }

  @override
  String get subscriptionTransferDetailsTitle => 'Маълумот барои интиқол';

  @override
  String get subscriptionRecipientLabel => 'Гиранда';

  @override
  String get subscriptionBankLabel => 'Бонк';

  @override
  String get subscriptionUploadReceiptButton =>
      'Ман интиқол додам — чекро бор кардан';

  @override
  String get reportsExportSheetTitle => 'Содироти ҳисобот';

  @override
  String get reportsExportPdf => 'PDF-ро боргирӣ кардан';

  @override
  String get reportsExportExcelLocal => 'Excel-ро боргирӣ кардан (аз телефон)';

  @override
  String get reportsExportExcelAllData =>
      'Excel-ро боргирӣ кардан (ҳамаи маълумот)';

  @override
  String reportsPdfPeriodLabel(String period) {
    return 'Давра: $period';
  }

  @override
  String reportsShareSubjectWithPeriod(String tabName, String period) {
    return 'Ҳисобот: $tabName ($period)';
  }

  @override
  String get reportsRevenueColumnLabel => 'Даромад';

  @override
  String get reportsMetricColumnLabel => 'Нишондиҳанда';

  @override
  String get reportsValueColumnLabel => 'Қимат';

  @override
  String get reportsNetProfitLabel => 'Фоидаи соф';

  @override
  String get reportsMarginPercentLabel => 'Маржа %';

  @override
  String get reportsDeadStockPdfLabel => 'Молҳои хобида';

  @override
  String reportsShareSubject(String tabName) {
    return 'Ҳисобот: $tabName';
  }

  @override
  String reportsExportTypeShareSubject(String type) {
    return 'Содирот: $type';
  }

  @override
  String get reportsExportTypeSheetTitle => 'Чиро содир кардан лозим?';

  @override
  String get reportsExcelTopProductsSectionHeader => '=== Молҳои беҳтарин ===';

  @override
  String get reportsExcelDeadStockSectionHeader => '=== Молҳои хобида ===';

  @override
  String get reportsStockValueLabel => 'Арзиши анбор';

  @override
  String get reportsPageTitle => 'Ҳисоботҳо';

  @override
  String get reportsChannelAll => 'Ҳамаи каналҳо';

  @override
  String get reportsChannelInStore => 'Дар магазин';

  @override
  String get reportsChannelOnline => 'Онлайн';

  @override
  String get reportsSalesDataSectionTitle => 'Маълумоти фурӯш';

  @override
  String get reportsAvgCheckColumnLabel => 'Чеки миёна';

  @override
  String get reportsTop5ByRevenueChartTitle => '5 моли беҳтарин аз рӯи даромад';

  @override
  String get reportsExpensesByCategoryChartTitle =>
      'Хароҷот аз рӯи категорияҳо';

  @override
  String get reportsDetailsSectionTitle => 'Тафсилот';

  @override
  String get reportsTopSalesSectionTitle => 'Фурӯши беҳтарин';

  @override
  String get reportsDeadStockSectionTitle => 'Молҳои хобида (30+ рӯз)';

  @override
  String get reportsSalesByCashierChartTitle => 'Фурӯш аз рӯи кассирон';

  @override
  String reportsSalesCountTooltip(String count, String word) {
    return '$count $word';
  }

  @override
  String get finances => 'Молия';

  @override
  String get financeDashboard => 'Дашборди молиявӣ';

  @override
  String get financeDashboardPeriodHalfYear => '6 моҳ';

  @override
  String get financeTotalIncome => 'Даромади умумӣ';

  @override
  String get financeTotalExpenses => 'Хароҷоти умумӣ';

  @override
  String get financeGrossProfit => 'Фоидаи умумӣ';

  @override
  String get financeNetProfit => 'Фоидаи соф';

  @override
  String get financeDashboardCurrencies => 'Асъорҳо';

  @override
  String get financeDashboardDelivery => 'Расонидан';

  @override
  String get financeDashboardReport => 'Ҳисобот';

  @override
  String get balance => 'Тавозун';

  @override
  String get currentBalance => 'Тавозуни ҷорӣ';

  @override
  String get dynamics => 'Динамика';

  @override
  String get transactions => 'Амалиётҳо';

  @override
  String get noTransactions => 'Амалиёт нест';

  @override
  String get income => 'Даромад';

  @override
  String get incomes => 'Даромадҳо';

  @override
  String get expenses => 'Хароҷот';

  @override
  String get expense => 'Хароҷот';

  @override
  String get salesCount => 'Шумораи фурӯш';

  @override
  String get salesCountAbbrev => 'Фурӯш';

  @override
  String get avgCheck => 'Чеки миёна';

  @override
  String get topProducts => 'Маҳсулоти беҳтарин';

  @override
  String get period => 'Давра';

  @override
  String get day => 'Рӯз';

  @override
  String get today => 'Имрӯз';

  @override
  String get yesterday => 'Дирӯз';

  @override
  String get week => 'Ҳафта';

  @override
  String get month => 'Моҳ';

  @override
  String get monthJanuary => 'Январ';

  @override
  String get monthFebruary => 'Феврал';

  @override
  String get monthMarch => 'Март';

  @override
  String get monthApril => 'Апрел';

  @override
  String get monthMay => 'Май';

  @override
  String get monthJune => 'Июн';

  @override
  String get monthJuly => 'Июл';

  @override
  String get monthAugust => 'Август';

  @override
  String get monthSeptember => 'Сентябр';

  @override
  String get monthOctober => 'Октябр';

  @override
  String get monthNovember => 'Ноябр';

  @override
  String get monthDecember => 'Декабр';

  @override
  String get year => 'Сол';

  @override
  String get addExpense => 'Илова кардани хароҷот';

  @override
  String get editExpense => 'Хароҷотро тағйир додан';

  @override
  String get expenseCategory => 'Категорияи хароҷот';

  @override
  String get rent => 'Иҷора';

  @override
  String get salary => 'Маош';

  @override
  String get utilities => 'Коммуналӣ';

  @override
  String get transport => 'Нақлиёт';

  @override
  String get marketing => 'Маркетинг';

  @override
  String get amount => 'Маблағ';

  @override
  String get amountRequired => 'Маблағро ворид кунед';

  @override
  String get amountTjs => 'Маблағ (TJS)';

  @override
  String get description => 'Тавсиф';

  @override
  String get notes => 'Қайдҳо';

  @override
  String get date => 'Сана';

  @override
  String get dateNotSelected => 'Интихоб нашудааст';

  @override
  String get debts => 'Қарзҳо';

  @override
  String get credits => 'Қарзҳо';

  @override
  String get weOwe => 'Мо қарздорем';

  @override
  String get theyOwe => 'Ба мо қарздоранд';

  @override
  String get customerDebts => 'Қарзҳои муштариён';

  @override
  String get customerDebtsSalesTitle => 'Фурӯшҳои қарзӣ';

  @override
  String get customerDebtsEmptyState => 'Фурӯши қарзӣ нест';

  @override
  String get supplierDebts => 'Қарзҳои мо ба таъминкунандагон';

  @override
  String get noDebts => 'Қарзи фаъол нест';

  @override
  String get overdueLabel => 'Муҳлат гузашт';

  @override
  String get acceptDebtPayment => 'Пардохтро қабул кардан';

  @override
  String get recordPayment => 'Сабт кардани пардохт';

  @override
  String get paymentAmount => 'Маблағи пардохт';

  @override
  String get paymentMethod => 'Усули пардохт';

  @override
  String get paymentAccepted => 'Пардохт қабул шуд';

  @override
  String get paymentRecorded => 'Пардохт сабт шуд';

  @override
  String get subscriptionRequestSent =>
      'Дархост фиристода шуд, тасдиқро интизор шавед';

  @override
  String get subscriptionRequestSentWithoutReceipt =>
      'Дархост фиристода шуд, вале чек бор нашуд. Ба хадамоти дастгирӣ муроҷиат кунед.';

  @override
  String get paymentQueuedOfflineMessage =>
      'Пардохт дар телефон нигоҳ дошта шуд, ҳангоми пайдо шудани интернет мефиристем';

  @override
  String paymentFormMaxAmountLine(String amount) {
    return 'Зиёдтарин: $amount TJS';
  }

  @override
  String get paymentHistory => 'Таърихи пардохтҳо';

  @override
  String get noPaymentRecords => 'Сабти пардохт нест';

  @override
  String get creditsEmptyState => 'Сабт нест';

  @override
  String get creditsTotalReceivableLabel => 'Қарзи умумӣ ба мо';

  @override
  String get creditsTotalPayableLabel => 'Қарзи умумӣ ба таъминкунандагон';

  @override
  String creditsPersonCountLabel(String count) {
    return '$count нафар';
  }

  @override
  String creditsLastPaymentLabel(String date) {
    return 'охирин $date';
  }

  @override
  String get creditsAcceptPayment => 'Пардохтро қабул кардан';

  @override
  String get creditsMakePayment => 'Пардохт кардан';

  @override
  String get cashPaymentPageTitle => 'Пардохти нақдӣ';

  @override
  String get cashPaymentAmountToPayLabel => 'Маблағи пардохт';

  @override
  String get cashPaymentReceivedFromCustomerLabel => 'Аз муштарӣ гирифта шуд';

  @override
  String get cashPaymentNoChangeButton => 'Бе бақия';

  @override
  String get cashPaymentInsufficientLabel => 'Кофӣ нест';

  @override
  String get cashPaymentCompleteButton => 'Анҷом додан ва чоп кардани чек';

  @override
  String get creditSaleTitle => 'Фурӯши қарзӣ';

  @override
  String creditSaleAmountLabel(String amount) {
    return '$amount TJS';
  }

  @override
  String get creditSaleCustomerRequiredLabel => 'Муштарӣ *';

  @override
  String get creditSaleDueDateLabel => 'Муҳлати пардохт';

  @override
  String get creditSaleNoteLabel => 'Эзоҳ';

  @override
  String get creditSaleNoteHint => 'Эзоҳ илова кунед (ихтиёрӣ)';

  @override
  String get creditSaleCreateCustomerButton => 'Муштарии нав сохтан';

  @override
  String get creditSaleConfirmButton => 'Ба қарз додан';

  @override
  String get creditSalePaidNowLabel => 'Ҳозир пардохт шуд *';

  @override
  String get creditSaleRemainingDebtLabel => 'Қарз мемонад';

  @override
  String get creditSaleCustomerListEmpty => 'Рӯйхати муштариён холӣ аст';

  @override
  String get zakat => 'Закот';

  @override
  String get zakatCalculator => 'Калкулятори закот';

  @override
  String get zakatCalculatorAssetsSection => 'ДОРОИҲОИ МАГАЗИН';

  @override
  String get zakatCalculatorStockValueLabel => 'Бақияи молҳо';

  @override
  String get zakatCalculatorAutoFromCatalog => 'Худкор аз феҳрист';

  @override
  String get zakatCalculatorAutoBadge => 'Худкор';

  @override
  String get zakatCalculatorSupplierDebtsLabel => 'Қарз ба таъминкунандагон';

  @override
  String get zakatCalculatorAutoFromSupplierModule => 'Худкор аз бахш';

  @override
  String get zakatCalculatorDeductionsSection => 'ТАРҲҲО';

  @override
  String get zakatCalculatorTaxableAmountLabel => 'Маблағи закотшаванда:';

  @override
  String get zakatCalculatorNisabLabel => 'Нисоб (85г тилло):';

  @override
  String get zakatCalculatorNisabExceededBadge => 'Зиёд аст';

  @override
  String zakatCalculatorZakatAmountLabel(String rate) {
    return 'МАБЛАҒИ ЗАКОТ ($rate%):';
  }

  @override
  String get zakatCalculatorMarkPaidButton => 'Ҳамчун пардохтшуда қайд кардан';

  @override
  String zakatCalculatorInfoBanner(String rate) {
    return 'Закот — $rate% аз моле, ки 1 соли қамарӣ нигоҳ дошта шудааст';
  }

  @override
  String zakatCalculatorShareText(String due, String nisab, String netAssets) {
    return 'Закот: $due TJS\nНисоб: $nisab TJS\nДороиҳои соф: $netAssets TJS';
  }

  @override
  String get zakatCalculatorShareButton => 'Ҳисобро мубодила кардан';

  @override
  String get zakatBreakdownTitle => 'Тақсимоти дороиҳо';

  @override
  String get zakatBreakdownStockLabel => 'Захираи молҳо';

  @override
  String get zakatBreakdownNisabLabel => 'Нисоб';

  @override
  String get zakatBreakdownDueLabel => 'Закот (2.5%)';

  @override
  String get zakatSettings => 'Танзимоти закот';

  @override
  String get zakatSettingsSaved => 'Танзимоти закот нигоҳ дошта шуд';

  @override
  String get zakatPaymentRecorded => 'Пардохти закот сабт шуд';

  @override
  String get zakatHistory => 'Таърихи пардохтҳо';

  @override
  String get zakatHistoryPageTitle => 'Таърихи закот';

  @override
  String get zakatHistoryEmptyTitle => 'Ҳисоби закот нест';

  @override
  String get zakatHistoryEmptySubtitle =>
      'Закотро дар калкулятор ҳисоб кунед, то таърих дар ин ҷо пайдо шавад';

  @override
  String get zakatHistoryTotalPaidLabel => 'Ҳамагӣ пардохт шуд:';

  @override
  String zakatHistoryPaymentsCountLine(String count) {
    return 'дар $count пардохт';
  }

  @override
  String get zakatHistoryPaymentTitle => 'Пардохти закот';

  @override
  String zakatHistoryPaidOnLine(String date) {
    return 'Пардохт шуд $date';
  }

  @override
  String zakatHistoryTaxableLine(String amount) {
    return 'Закотшаванда: $amount';
  }

  @override
  String get stockValue => 'Арзиши мол';

  @override
  String get receivables => 'Қарзи дебиторӣ';

  @override
  String get payables => 'Қарзи кредиторӣ';

  @override
  String get netAssets => 'Дороиҳои соф';

  @override
  String get nisabThreshold => 'Ҳадди нисоб';

  @override
  String get zakatDue => 'Маблағи закот';

  @override
  String get aboveNisab => 'Болои нисоб';

  @override
  String get belowNisab => 'Зери нисоб';

  @override
  String get belowNisabNotice =>
      'Дороиҳо аз нисоб камтаранд. Закот ҳатмӣ нест.';

  @override
  String get nisabNotConfiguredNotice =>
      'Нисоб муайян нашудааст, бинобар ин закот ҳисоб нашуд. Онро дар танзимот нависед.';

  @override
  String get recordZakatPayment => 'Сабт кардани пардохти закот';

  @override
  String get nisabAmount => 'Маблағи нисоб';

  @override
  String get zakatRate => 'Нархи закот';

  @override
  String get haulStartDate => 'Санаи оғози ҳавл';

  @override
  String get includeStock => 'Захираи мол дохил карда шавад';

  @override
  String get includeCash => 'Нақдинӣ дохил карда шавад';

  @override
  String get includeDebts => 'Қарзҳо дохил карда шавад';

  @override
  String get zakatSettingsMethodSection => 'УСУЛИ ҲИСОБ';

  @override
  String get zakatSettingsNisabStandardLabel => 'Меъёри нисоб';

  @override
  String get zakatSettingsNisabGoldOption => 'Аз рӯи тилло (85g)';

  @override
  String get zakatSettingsNisabSilverOption => 'Аз рӯи нуқра (595g)';

  @override
  String get zakatSettingsGoldPriceLabel => 'Нархи тилло (барои 1g)';

  @override
  String get requiredFieldError => 'Ҳатман пур кунед';

  @override
  String get requiredNumberError => 'Рақамро ворид кунед';

  @override
  String get cannotBeNegativeError => 'Манфӣ буда наметавонад';

  @override
  String get zakatSettingsCashOnHandLabel => 'Нақд дар касса';

  @override
  String get zakatSettingsCashHelperText =>
      'Ҳангоми ҳисоби закот ба дороиҳо дохил мешавад';

  @override
  String get zakatSettingsHaulSection => 'СОЛИ ҚАМАРӢ (ҲАВЛ)';

  @override
  String get zakatSettingsHaulStartDateLabel => 'Санаи оғози ҳавл';

  @override
  String get zakatSettingsReminderTitle => 'Ёдоварӣ';

  @override
  String get zakatSettingsReminderSubtitle => '30 рӯз пеш аз анҷоми ҳавл';

  @override
  String get zakatSettingsAutoDataSection => 'МАЪЛУМОТИ ХУДКОР';

  @override
  String get zakatSettingsStockValueToggleTitle => 'Бақияи молҳои магазин';

  @override
  String get zakatSettingsStockAutoSubtitle => 'Худкор аз феҳрист';

  @override
  String get zakatSettingsSupplierDebtsToggleTitle =>
      'Қарз ба таъминкунандагон (тарҳ)';

  @override
  String get zakatSettingsSupplierDebtsAutoSubtitle =>
      'Худкор аз бахши таъминкунандагон';

  @override
  String get savingEllipsis => 'Нигоҳдорӣ...';

  @override
  String get editProfile => 'Таҳрири профил';

  @override
  String get editProfileChangePhotoLabel => 'Аксро иваз кардан';

  @override
  String get editProfileLastNameLabel => 'Насаб';

  @override
  String get editProfileSecuritySectionLabel => 'Амният';

  @override
  String get editProfileSaveChangesButton => 'Тағйиротро нигоҳ доштан';

  @override
  String get recoveryEmailTitle => 'Почта барои барқарорсозӣ';

  @override
  String get recoveryEmailSubtitle =>
      'Агар паролро фаромӯш кунед, рамзро ба ҳамин суроға мефиристем.';

  @override
  String get recoveryEmailChangeAddress => 'Суроғаи дигарро нависед';

  @override
  String get recoveryEmailConfirmed => 'Почта тасдиқ шуд';

  @override
  String get recoveryEmailMissing => 'Нишон дода нашудааст';

  @override
  String recoveryEmailUnconfirmed(String email) {
    return '$email (тасдиқ нашудааст)';
  }

  @override
  String get changePassword => 'Иваз кардани парол';

  @override
  String get aboutApp => 'Дар бораи барнома';

  @override
  String get currentPassword => 'Пароли ҷорӣ';

  @override
  String get newPassword => 'Пароли нав';

  @override
  String get currentPasswordRequired => 'Пароли ҷориро ворид кунед';

  @override
  String get newPasswordRequired => 'Пароли навро ворид кунед';

  @override
  String get newPasswordMinLength => 'Ҳадди ақал 8 аломат';

  @override
  String get newPasswordTooCommon =>
      'Ин парол хеле маъмул аст. Пароли дигар созед';

  @override
  String get newPasswordSameAsCurrent => 'Пароли нав бо пароли ҷорӣ якхела аст';

  @override
  String get passwordChanged => 'Парол бомуваффақият иваз шуд';

  @override
  String get profileUpdated => 'Профил навсозӣ шуд';

  @override
  String get noExpenses => 'Ҳоло хароҷот нест';

  @override
  String get expenseAdded => 'Хароҷот илова шуд';

  @override
  String get expenseSavedOffline =>
      'Дар телефон нигоҳ дошта шуд. Ҳангоми пайдо шудани интернет мефиристем';

  @override
  String get expenseDeleted => 'Хароҷот нест шуд';

  @override
  String get expenseUpdated => 'Хароҷот нав шуд';

  @override
  String get expenseListForPeriod => 'Барои давра';

  @override
  String get expenseListEmptySubtitle =>
      'Хароҷоти аввалро илова кунед, то вазъи молиявиро бинед';

  @override
  String get expenseListDeleteTitle => 'Хароҷот нест карда шавад?';

  @override
  String get noPurchases => 'Харидорӣ нест';

  @override
  String get loyaltyPoints => 'Холҳо';

  @override
  String get viewDebts => 'Дидани қарзҳо';

  @override
  String get recentPurchases => 'Харидҳои охирин';

  @override
  String get call => 'Занг';

  @override
  String get sms => 'СМС';

  @override
  String get order => 'Фармоиш';

  @override
  String get ourDebt => 'Қарзи мо';

  @override
  String get suppliedProducts => 'Молҳои таъминшуда';

  @override
  String get noDeliveryData => 'Маълумот дар бораи таъминот нест';

  @override
  String get deliveryDetailTitle => 'Тафсилоти расонидан';

  @override
  String get deliveryDetailCustomerLabel => 'Муштарӣ';

  @override
  String get deliveryDetailAddressLabel => 'Суроға';

  @override
  String get deliveryDetailPickedUpButton => 'Гирифтам';

  @override
  String get deliveryDetailDeliveredButton => 'Расонида шуд';

  @override
  String get deliveryDetailStepCreated => 'Сохта шуд';

  @override
  String get deliveryDetailStepInTransit => 'Дар роҳ';

  @override
  String get deliveryDetailStepDelivered => 'Расонида шуд';

  @override
  String get deliveryListTitle => 'Расониданҳо';

  @override
  String get deliveryListTabNew => 'Нав';

  @override
  String get deliveryListTabDelivered => 'Расонидашуда';

  @override
  String get deliveryListEmptyState => 'Ҳоло расонидан нест';

  @override
  String get deliveryListStatusNew => 'Нав';

  @override
  String get createDeliveryTitle => 'Расонидани нав';

  @override
  String get createDeliveryAddressLabel => 'Суроғаи расонидан';

  @override
  String get createDeliveryAddressHint => 'Суроғаро ворид кунед';

  @override
  String get createDeliveryCourierLabel => 'Курйер';

  @override
  String get createDeliveryNotesLabel => 'Эзоҳ';

  @override
  String get createDeliveryNotesHint => 'Ихтиёрӣ';

  @override
  String get createDeliveryButton => 'Расониданро сохтан';

  @override
  String get loyaltySettingsTitle => 'Барномаи вафодорӣ';

  @override
  String get loyaltySettingsAnalytics => 'Таҳлил';

  @override
  String get loyaltySettingsActive => 'Фаъол';

  @override
  String get loyaltySettingsAccrualSection => 'Ҳисоби холҳо';

  @override
  String get loyaltySettingsAmountForPointsLabel => 'Барои ҳар __ TJS';

  @override
  String get loyaltySettingsPointsPerAmountLabel => '__ хол ҳисоб кардан';

  @override
  String get loyaltySettingsPointValueLabel => '1 хол = __ TJS';

  @override
  String get loyaltySettingsBonusSection => 'Бонусҳо';

  @override
  String get loyaltySettingsWelcomePointsLabel => 'Холҳои хушомадед';

  @override
  String get loyaltySettingsBirthdayDiscountLabel => 'Тахфиф дар зодрӯз, %';

  @override
  String get loyaltySettingsBirthdayDiscountHint =>
      'Агар лозим набошад, холӣ гузоред';

  @override
  String get loyaltySettingsPointsExpireDaysLabel => 'Муҳлати холҳо, рӯз';

  @override
  String get loyaltySettingsPointsExpireDaysHint =>
      'Холӣ гузоред — холҳо намесӯзанд';

  @override
  String get loyaltyAnalyticsTitle => 'Таҳлили холҳо';

  @override
  String get loyaltyAnalyticsEarnedLabel => 'Ҳисоб шуд';

  @override
  String get loyaltyAnalyticsRedeemedLabel => 'Истифода шуд';

  @override
  String get loyaltyAnalyticsExpiredLabel => 'Сӯхт';

  @override
  String get loyaltyAnalyticsSavingsLabel => 'Сарфа';

  @override
  String loyaltyAnalyticsPointsValue(String value) {
    return '$value хол';
  }

  @override
  String loyaltyAnalyticsSavingsValue(String value) {
    return '$value TJS';
  }

  @override
  String loyaltyAnalyticsActiveParticipantsLabel(String value) {
    return 'Иштирокчиёни фаъол: $value';
  }

  @override
  String get loyaltyAnalyticsTopCustomersTitle => 'Муштариёни беҳтарин';

  @override
  String get printerSettingsTitle => 'Танзимоти принтер';

  @override
  String get printerSettingsConnected => 'Пайваст аст';

  @override
  String get printerSettingsNotConnected => 'Пайваст нест';

  @override
  String get printerSettingsDisconnectButton => 'Ҷудо кардан';

  @override
  String get printerSettingsDefaultPrinterLabel => 'Принтери асосӣ';

  @override
  String get printerSettingsScanButton => 'Принтерҳоро ёфтан';

  @override
  String get printerSettingsScanningButton => 'Ҷустуҷӯ...';

  @override
  String get printerSettingsFoundDevicesTitle => 'Дастгоҳҳои ёфтшуда';

  @override
  String get printerSettingsNothingFound =>
      'Принтер ёфт нашуд. Принтер ва Bluetooth-и телефонро фаъол кунед ва аз нав кӯшиш намоед.';

  @override
  String get printerSettingsTestPrintButton => 'Чопи санҷишӣ';

  @override
  String get printerSettingsPrintingButton => 'Чоп шуда истодааст...';

  @override
  String get printerSettingsDefaultBadge => 'Асосӣ';

  @override
  String get printerSettingsConnectButton => 'Пайваст кардан';

  @override
  String get printerSettingsSetDefaultButton => 'Асосӣ кардан';

  @override
  String get kkmTicketHeaderLine => 'ККМ/Фискализатсия\n';

  @override
  String get kkmTestPrintTicketLine => 'Чопи санҷишӣ\n';

  @override
  String get kkmFiscalNoteBody =>
      'Фискализатсияи чекҳо тавассути ККМ-принтери пайвастшуда. Боварӣ ҳосил кунед, ки дастгоҳ дар идораи андоз ба қайд гирифта шудааст.';

  @override
  String get kkmBluetoothPrinterSectionLabel => 'Принтери Bluetooth';

  @override
  String get kkmAutoPrintLabel => 'Чопи худкор ҳангоми фурӯш';

  @override
  String get scannerPageTitle => 'Сканери штрихкодҳо';

  @override
  String get scannerCameraSectionLabel => 'Камера';

  @override
  String get scannerBackCameraLabel => 'Камераи ақиб';

  @override
  String get scannerBackCameraHint => 'Барои сканкунӣ тавсия мешавад';

  @override
  String get scannerFrontCameraLabel => 'Камераи пеш';

  @override
  String get scannerFrontCameraHint => 'Камераи рӯ ба рӯ';

  @override
  String get scannerBehaviorSectionLabel => 'Рафтор';

  @override
  String get scannerSoundLabel => 'Садо ҳангоми сканкунӣ';

  @override
  String get scannerVibrationLabel => 'Ларзиш ҳангоми сканкунӣ';

  @override
  String get scannerAutoAddToCartLabel => 'Худкор ба сабад илова кардан';

  @override
  String get scannerFormatsSectionLabel => 'Форматҳои штрихкод';

  @override
  String get scannerSaveSettingsButton => 'Танзимотро нигоҳ доштан';

  @override
  String get receiptTemplatePageTitle => 'Қолаби чек';

  @override
  String get receiptTemplateSaveButton => 'Қолабро нигоҳ доштан';

  @override
  String get receiptTemplatePreviewLabel => 'Пешнамоиш';

  @override
  String get receiptTemplateTextSectionLabel => 'Матн';

  @override
  String get receiptTemplateHeaderFieldLabel => 'Сарлавҳаи чек';

  @override
  String get receiptTemplateHeaderFieldHint => 'Номи магазин ё хушомадгӯӣ';

  @override
  String get receiptTemplateFooterFieldLabel => 'Поёни чек';

  @override
  String get receiptPreviewDefaultFooter => 'Ташаккур барои харид!';

  @override
  String get receiptTemplateFontSizeLabel => 'Андозаи ҳарф';

  @override
  String get receiptTemplateFontSizeSmall => 'Хурд';

  @override
  String get receiptTemplateFontSizeMedium => 'Миёна';

  @override
  String get receiptTemplateFontSizeLarge => 'Калон';

  @override
  String get receiptTemplatePaperWidthLabel => 'Бари коғаз';

  @override
  String get receiptTemplatePaperWidth58mm => '58 мм';

  @override
  String get receiptTemplatePaperWidth80mm => '80 мм';

  @override
  String get receiptTemplateShowOnReceiptLabel => 'Дар чек нишон додан';

  @override
  String get receiptTemplateDateTimeToggleLabel => 'Сана ва вақт';

  @override
  String get receiptPreviewDefaultHeader => 'Магазини шумо';

  @override
  String get receiptPreviewItemLine1 => 'Мол 1                   50.00 TJS';

  @override
  String get receiptPreviewItemLine2 => 'Мол 2                   30.00 TJS';

  @override
  String get receiptPreviewDiscountLine => 'Тахфиф                  -5.00 TJS';

  @override
  String get receiptPreviewTotalLine => 'ҲАМАГӢ                  75.00 TJS';

  @override
  String get receiptPreviewCashierLine => 'Кассир: Раҳимов А.';

  @override
  String get ecommerceSettingsTitle => 'Интернет-магазин';

  @override
  String get ecommerceSettingsInboundUrlLabel =>
      'URL барои фармоишҳои воридшаванда';

  @override
  String get ecommerceSettingsApiKeyLabel => 'Калиди API';

  @override
  String get ecommerceSettingsSaveToCreateKey =>
      'Барои сохтани калид танзимотро нигоҳ доред';

  @override
  String get ecommerceSettingsKeyLabel => 'Калид';

  @override
  String get ecommerceSettingsRegenerateKeyButton => 'Калидро аз нав сохтан';

  @override
  String get ecommerceSettingsRegenerateKeyTitle => 'Калид аз нав сохта шавад?';

  @override
  String get ecommerceSettingsRegenerateKeyBody =>
      'Калиди кӯҳна дарҳол аз кор мемонад. То вақте ки калиди навро дар сомона нанависед, фармоишҳо аз сомона намеоянд.';

  @override
  String get ecommerceSettingsOutboundUrlLabel => 'URL-и вебхуки сомонаи шумо';

  @override
  String get ecommerceSettingsIntegrationActiveLabel => 'Пайваст фаъол аст';

  @override
  String get ecommerceSettingsProductMappingButton => 'Мувофиқсозии молҳо';

  @override
  String get ecommerceSettingsKeyRegenerated => 'Калид аз нав сохта шуд';

  @override
  String ecommerceSettingsCopiedMessage(String label) {
    return '$label нусхабардорӣ шуд';
  }

  @override
  String get ecommerceMappingSearchHint => 'Ҷустуҷӯ аз рӯи номи мол';

  @override
  String get ecommerceMappingExternalIdHint => 'ID-и беруна';

  @override
  String get telegramLinkedCustomersLabel => 'Муштариёни пайвастшуда';

  @override
  String get telegramHowToConnectTitle =>
      'Чӣ тавр муштариёнро пайваст кардан мумкин';

  @override
  String telegramStep1Text(String username) {
    return 'Муштарӣ боти $username-ро дар Telegram меёбад';
  }

  @override
  String get telegramStep2Text =>
      '/start-ро пахш карда, рақами телефонашро менависад';

  @override
  String get telegramStep3Text =>
      'Бот рақамро дар рӯйхати муштариён месанҷад ва аккаунтро мепайвандад';

  @override
  String get telegramStep4Text =>
      'Муштарӣ дар бораи фурӯш ва қарзҳо огоҳинома мегирад';

  @override
  String get telegramSendingButton => 'Фиристода истодааст...';

  @override
  String get telegramTestMessageButton => 'Паёми санҷишӣ';

  @override
  String get languageSettingsPageTitle => 'Забони барнома';

  @override
  String get languageSettingsChooseLabel => 'Забонро интихоб кунед';

  @override
  String get languageSettingsRestartNotice =>
      'Барои татбиқи забон барномаро аз нав кушоед.';

  @override
  String get employees => 'Кормандон';

  @override
  String get unknownStaffLabel => 'Корманд';

  @override
  String get addEmployee => 'Корманд илова кардан';

  @override
  String get editEmployee => 'Кормандро таҳрир кардан';

  @override
  String get staffDeleteAction => 'Кормандро нест кардан';

  @override
  String get staffDeleteTitle => 'Корманд нест карда шавад?';

  @override
  String staffDeleteBody(String name) {
    return '$name дигар дар ин магазин кор карда наметавонад. Фурӯшҳо ва навбатҳои гузашта дар ҳисоботҳо мемонанд. Ӯро бо ҳамон рақами телефон аз нав илова кардан мумкин аст.';
  }

  @override
  String get employeeDetail => 'Профили корманд';

  @override
  String get staffFormNameLabel => 'Номи корманд';

  @override
  String get staffRoleWarehouseShort => 'Анбор';

  @override
  String get staffStatusLabel => 'Ҳолат';

  @override
  String get staffNotOnShiftStatusDetail => 'Навбат нест';

  @override
  String get staffStatsTabLabel => 'Омор';

  @override
  String get staffTodaySalesLabel => 'Фурӯши имрӯз';

  @override
  String get staffRegistrationDateLabel => 'Санаи бақайдгирӣ';

  @override
  String get staffListEmptyTitle => 'Ҳоло корманд нест';

  @override
  String get staffListEmptySubtitle =>
      'Барои ҳисоби навбатҳо ва маош корманд илова кунед';

  @override
  String staffListTodaySalesLine(String amount) {
    return 'Имрӯз: $amount';
  }

  @override
  String get staffCardTodayLabel => 'имрӯз';

  @override
  String staffInviteInstructions(String button, String phone) {
    return 'Корманд DukonPro-ро мекушояд, «$button»-ро пахш мекунад ва рақами худ $phone ва ин рамзро ворид мекунад.';
  }

  @override
  String staffInviteExpiry(String date) {
    return 'То $date амал мекунад';
  }

  @override
  String staffInviteShareText(
    String button,
    String phone,
    String code,
    String date,
  ) {
    return 'Шуморо ба DukonPro илова карданд. Барномаро кушоед, «$button»-ро пахш кунед ва ворид кунед:\nрақам $phone\nрамз $code\n\nРамз то $date амал мекунад.';
  }

  @override
  String get staffInvitePending => 'Корманд ҳоло ба барнома ворид нашудааст';

  @override
  String get staffInviteNewButton => 'Рамзи нави даъват';

  @override
  String get staffInviteUnavailable =>
      'Рамз дода нашуд: корманд аллакай ворид шудааст ё рамзро магазини дигар додааст.';

  @override
  String get role => 'Вазифа';

  @override
  String get admin => 'Администратор';

  @override
  String get adminRoleShort => 'Админ';

  @override
  String get cashier => 'Кассир';

  @override
  String get warehouse => 'Анборчӣ';

  @override
  String get owner => 'Соҳиб';

  @override
  String get allRoles => 'Ҳамаи вазифаҳо';

  @override
  String get commission => 'Комиссия';

  @override
  String get commissionPercent => 'Комиссия %';

  @override
  String get commissionPercentField => 'Комиссия (%)';

  @override
  String get baseSalary => 'Маоши доимӣ';

  @override
  String get baseSalaryTjs => 'Маоши доимӣ (TJS)';

  @override
  String get isOnShift => 'Дар навбат';

  @override
  String get notOnShift => 'Дар навбат нест';

  @override
  String get shifts => 'Навбатҳо';

  @override
  String get openShift => 'Навбатро кушодан';

  @override
  String get openShiftHeading => 'Оғози навбат';

  @override
  String get openShiftSubtitle =>
      'Маблағи нақди кассаро дар оғози навбат нависед';

  @override
  String get openShiftCashLabel => 'Маблағи нақд (TJS)';

  @override
  String get closeShift => 'Навбатро пӯшидан';

  @override
  String get currentShift => 'Навбати ҷорӣ';

  @override
  String get shiftHistory => 'Таърихи навбатҳо';

  @override
  String get openingCash => 'Кассаи аввала';

  @override
  String get closingCash => 'Кассаи охирӣ';

  @override
  String get expectedCash => 'Кассаи интизорӣ';

  @override
  String get cashDifference => 'Фарқ';

  @override
  String get noActiveShift => 'Навбати фаъол нест';

  @override
  String get shiftOpened => 'Навбат кушода шуд';

  @override
  String get shiftClosed => 'Навбат пӯшида шуд';

  @override
  String get enterOpeningCash => 'Маблағи кассаи аввалро ворид кунед';

  @override
  String get shiftsCloseCashPrompt => 'Маблағи нақди кассаро ворид кунед:';

  @override
  String get shiftsCashAmountLabel => 'Маблағи нақд';

  @override
  String get shiftsCashAmountNegative => 'Маблағ манфӣ буда наметавонад';

  @override
  String get shiftsWithdrawalsLabel => 'Аз касса гирифта шуд';

  @override
  String shiftsDurationFormat(String hours, String minutes) {
    return '$hoursс $minutesд';
  }

  @override
  String get shiftsEmptySubtitle => 'Барои қабули пардохтҳо навбатро кушоед';

  @override
  String get shiftsActiveStatus => 'Фаъол';

  @override
  String shiftsCashierLine(String name) {
    return 'Кассир: $name';
  }

  @override
  String get shiftsUnknownCashier => 'Нишон дода нашудааст';

  @override
  String shiftsOpenedLine(String time, String duration) {
    return 'Кушода шуд: $time  •  Вақти кор: $duration';
  }

  @override
  String shiftsSalesLine(String count, String amount) {
    return 'Фурӯш: $count  |  Маблағ: $amount';
  }

  @override
  String shiftsHistoryRowLine(
    String openedTime,
    String closedTime,
    String count,
    String word,
    String amount,
  ) {
    return '$openedTime–$closedTime  •  $count $word  •  $amount';
  }

  @override
  String get shiftsClosedStatus => 'Супорида шуд';

  @override
  String get shiftsOpenStatus => 'Кушода';

  @override
  String get shiftCardClosedStatus => 'Пӯшида';

  @override
  String shiftCardSalesCountLine(String count, String word) {
    return '$count $word';
  }

  @override
  String get zReport => 'Z-ҳисобот';

  @override
  String get salesBreakdown => 'Тақсимоти фурӯш';

  @override
  String get cashSales => 'Фурӯши нақдӣ';

  @override
  String get cardSales => 'Фурӯши бо корт';

  @override
  String get debtSales => 'Фурӯши қарзӣ';

  @override
  String get returns => 'Баргардонидаҳо';

  @override
  String get cashDrawer => 'Қуттии пул';

  @override
  String get withdrawals => 'Бароварданиҳо';

  @override
  String get topProductsSold => 'Молҳои беҳтарин фурӯхташуда';

  @override
  String get zReportHeaderTitle => 'Z-ҲИСОБОТ';

  @override
  String get zReportSalesCount => 'Шумораи фурӯш';

  @override
  String get zReportTotalSales => 'Ҳамагӣ фурӯш';

  @override
  String get zReportReturnsCount => 'Шумораи баргардонӣ';

  @override
  String get zReportReturnsAmount => 'Маблағи баргардонӣ';

  @override
  String get zReportOpeningAmount => 'Маблағи аввала';

  @override
  String get zReportCashSalesLabel => 'Фурӯш (нақд)';

  @override
  String get zReportCashReturnsLabel => 'Баргардонӣ (нақд)';

  @override
  String get zReportDebtCollectedLabel => 'Пардохти қарзҳо (нақд)';

  @override
  String get zReportExpectedAmount => 'Маблағи интизорӣ';

  @override
  String get zReportActualAmount => 'Маблағи воқеӣ';

  @override
  String get zReportPrintButton => 'Чопи Z-ҳисобот';

  @override
  String zReportPdfSalesReturnsLine(String sales, String returns) {
    return 'Фурӯш: $sales  Баргардонӣ: $returns';
  }

  @override
  String zReportPdfDebtLine(String debt) {
    return 'Қарз: $debt';
  }

  @override
  String zReportPdfTotalLine(String total) {
    return 'ҲАМАГӢ: $total TJS';
  }

  @override
  String get payroll => 'Маош';

  @override
  String get calculatePayroll => 'Маошро ҳисоб кардан';

  @override
  String get payrollPeriod => 'Давраи маош';

  @override
  String get bonus => 'Бонус';

  @override
  String get deduction => 'Кам кардан';

  @override
  String get addBonus => 'Бонус илова кардан';

  @override
  String get addDeduction => 'Камкунӣ илова кардан';

  @override
  String get pay => 'Пардохт кардан';

  @override
  String get payAll => 'Ба ҳама пардохт кардан';

  @override
  String get paid => 'Пардохт шуд';

  @override
  String get unpaid => 'Пардохт нашуд';

  @override
  String get shiftsWorked => 'Навбатҳои кор';

  @override
  String get totalSales => 'Фурӯши умумӣ';

  @override
  String get totalAmount => 'Маблағи умумӣ';

  @override
  String get adjustmentType => 'Навъ';

  @override
  String get adjustmentAmount => 'Маблағ';

  @override
  String get adjustmentDescription => 'Тавсиф';

  @override
  String get payrollCalculated => 'Маош ҳисоб шуд';

  @override
  String get payrollPaid => 'Маош пардохт шуд';

  @override
  String get allPayrollsPaid => 'Ҳамаи маошҳо пардохт шуд';

  @override
  String get payrollPayAllTitle => 'Ба ҳама пардохтан';

  @override
  String get payrollPayAllConfirmBody =>
      'Шумо мутмаин ҳастед, ки ба ҳамаи кормандон маош додан мехоҳед?';

  @override
  String get payrollPayAllConfirm => 'Пардохтан';

  @override
  String get payrollPayOneTitle => 'Маош пардохт шавад?';

  @override
  String payrollPayOneBody(String name, String amount) {
    return '$name — $amount TJS';
  }

  @override
  String get payrollStaffCardPayButton => 'Пардохтан';

  @override
  String get payrollDeleteAdjustmentTitle => 'Ислоҳ нест карда шавад?';

  @override
  String get payrollCalculateButton => 'Ҳисоб кардан';

  @override
  String get payrollCalculateEmptyTitle => 'Ҳисоби маош';

  @override
  String get payrollCalculateEmptySubtitle =>
      'Моҳро интихоб кунед ва барои ҳисоби маоши кормандон «Ҳисоб кардан»-ро пахш кунед';

  @override
  String get payrollNoDataTitle => 'Дар бораи маош маълумот нест';

  @override
  String get payrollNoDataSubtitle =>
      'Моҳро интихоб карда, «Ҳисоб кардан»-ро пахш кунед';

  @override
  String get payrollAddAdjustmentTooltip => 'Ислоҳ илова кардан';

  @override
  String get payrollNoStaffData => 'Дар бораи кормандон маълумот нест';

  @override
  String get payrollStatusCalculated => 'Ҳисоб шуд';

  @override
  String get payrollStatusPartiallyPaid => 'Қисман пардохт шуд';

  @override
  String get payrollPaidLabel => 'Пардохт шуд';

  @override
  String get payrollAdjustmentPageTitle => 'Ислоҳ';

  @override
  String get payrollAdjustmentInstructions =>
      'Навъ, маблағ ва тавсифи ислоҳро нависед';

  @override
  String get payrollAdjustmentTypeLabel => 'Навъи ислоҳ';

  @override
  String get payrollAdjustmentStaffRequiredError => 'Кормандро интихоб кунед';

  @override
  String get payrollAdjustmentEveryoneOption => 'Ба ҳамаи кормандон';

  @override
  String get payrollDeductionTypeLabel => 'Нигоҳдошт аз маош';

  @override
  String get payrollAdjustmentDescriptionRequiredError =>
      'Тавсифро ворид кунед';

  @override
  String get payrollAdjustmentSubmit => 'Илова кардан';

  @override
  String get permissions => 'Ҳуқуқҳои дастрасӣ';

  @override
  String get viewSales => 'Дидани фурӯш';

  @override
  String get createSales => 'Сохтани фурӯш';

  @override
  String get cancelSales => 'Бекор кардани фурӯш';

  @override
  String get viewProfit => 'Дидани фоида';

  @override
  String get changePrices => 'Иваз кардани нархҳо';

  @override
  String get manageProducts => 'Идоракунии молҳо';

  @override
  String get addExpenses => 'Илова кардани хароҷот';

  @override
  String get manageCustomers => 'Идоракунии муштариён';

  @override
  String get manageStaff => 'Идоракунии кормандон';

  @override
  String get viewReports => 'Дидани ҳисоботҳо';

  @override
  String get permissionManageStaffLabel => 'Идоракунии кормандон';

  @override
  String get permissionManageExpensesLabel => 'Идоракунии хароҷот';

  @override
  String get permissionManageCustomersLabel => 'Идоракунии харидорон';

  @override
  String get permissionManageSuppliersLabel => 'Идоракунии таъминкунандагон';

  @override
  String get permissionManageStockLabel => 'Идоракунии анбор';

  @override
  String get permissionManageDebtsLabel => 'Идоракунии қарзҳо';

  @override
  String get permissionManageSettingsLabel => 'Танзимоти магазин';

  @override
  String get permissionOpenCloseShiftLabel => 'Кушодан/пӯшидани навбат';

  @override
  String get permissionApplyDiscountsLabel => 'Додани тахфиф';

  @override
  String get permissionManagePayrollLabel => 'Идоракунии маош';

  @override
  String get employeeCreated => 'Корманд сохта шуд';

  @override
  String get employeeAdded => 'Корманд илова шуд';

  @override
  String get employeeUpdated => 'Корманд навсозӣ шуд';

  @override
  String get employeeDeactivated => 'Корманд ғайрифаъол шуд';

  @override
  String get permissionsUpdated => 'Ҳуқуқҳо навсозӣ шуд';

  @override
  String get noEmployees => 'Корманд нест';

  @override
  String get noShifts => 'Навбат нест';

  @override
  String get selectMonth => 'Моҳро интихоб кунед';

  @override
  String get duration => 'Давомнокӣ';

  @override
  String get navHome => 'Асосӣ';

  @override
  String get navProducts => 'Молҳо';

  @override
  String get navPOS => 'Касса';

  @override
  String get navFinance => 'Молия';

  @override
  String get navMore => 'Бештар';

  @override
  String get a11yShare => 'Мубодила';

  @override
  String get a11yRefresh => 'Навсозӣ';

  @override
  String get a11yFilter => 'Филтр';

  @override
  String get a11yFilters => 'Филтрҳо';

  @override
  String get a11yDeleteProduct => 'Молро нест кардан';

  @override
  String get a11yAddClient => 'Муштарӣ илова кардан';

  @override
  String get a11yCallClient => 'Ба муштарӣ занг задан';

  @override
  String get a11ySelectClient => 'Муштариро интихоб кунед';

  @override
  String get a11yEditStore => 'Мағозаро таҳрир кардан';

  @override
  String get a11yEditDiscount => 'Тахфифро таҳрир кардан';

  @override
  String get a11yDeleteDiscount => 'Тахфифро нест кардан';

  @override
  String get discountsPageTitle => 'Тахфифҳо';

  @override
  String get discountsEmptyState =>
      'Тахфиф нест. Барои сохтан + -ро пахш кунед.';

  @override
  String get discountsDeleteTitle => 'Тахфиф нест карда шавад?';

  @override
  String get discountsEditTitle => 'Тахфифро таҳрир кардан';

  @override
  String get discountsNewTitle => 'Тахфифи нав';

  @override
  String get discountsTypePercent => '% Фоиз';

  @override
  String get discountsTypeFixed => 'Маблағи муайян';

  @override
  String get discountsValuePercentLabel => 'Қимат (%)';

  @override
  String get discountsValueFixedLabel => 'Қимат (TJS)';

  @override
  String get discountsMinOrderLabel =>
      'Маблағи камтарини фармоиш (шарт, ихтиёрӣ)';

  @override
  String get discountsValueInvalidError => 'Аз 0 зиёд ва на бештар аз 100 %';

  @override
  String get discountsAmountInvalidError => 'Маблағи аз 0 зиёдро ворид кунед';

  @override
  String get a11yEditCategory => 'Гурӯҳро таҳрир кардан';

  @override
  String get a11yDeleteCategory => 'Гурӯҳро нест кардан';

  @override
  String get a11yOpenReports => 'Ҳисоботҳоро кушодан';

  @override
  String get a11yCalculationHistory => 'Таърихи ҳисобкуниҳо';

  @override
  String get a11yIncreaseQuantity => 'Зиёд кардани миқдор';

  @override
  String get a11yDecreaseQuantity => 'Кам кардани миқдор';

  @override
  String get a11yWithoutChange => 'Бе қайтимӣ';

  @override
  String get a11ySelectPeriod => 'Давраро интихоб кунед';

  @override
  String get a11yUploadPhoto => 'Аксро бор кардан';

  @override
  String get a11yOpenZReport => 'Ҳисоботи Z-ро кушодан';

  @override
  String get a11yMarkAsRead => 'Ҳамчун хондашуда қайд кардан';

  @override
  String get a11yEditProfile => 'Профилро таҳрир кардан';

  @override
  String a11yQuickAmount(String amount) {
    return 'Маблағи зуд $amount';
  }

  @override
  String a11ySelectCurrency(String code) {
    return 'Асъорро интихоб кунед $code';
  }

  @override
  String a11ySelectStore(String name) {
    return 'Мағозаро интихоб кунед $name';
  }

  @override
  String a11yChooseLanguage(String language) {
    return 'Забонро интихоб кунед $language';
  }

  @override
  String a11yOpenProduct(String name) {
    return 'Молро кушодан $name';
  }

  @override
  String a11yPaymentOf(String plan) {
    return 'Пардохт $plan';
  }

  @override
  String get snackRefundSuccess => 'Баргардонидан бомуваффақият анҷом шуд';

  @override
  String get snackSelectOrder => 'Фармоишро интихоб кунед';

  @override
  String get snackSelectCourier => 'Пешбарро интихоб кунед';

  @override
  String get snackAdjustmentAdded => 'Ислоҳ илова шуд';

  @override
  String get snackSyncStatusReset => 'Ҳолати ҳамоҳангсозӣ аз нав танзим шуд';

  @override
  String get snackScannerSettingsSaved => 'Танзимоти сканер нигоҳ дошта шуд';

  @override
  String get snackSettingsSaved => 'Танзимот нигоҳ дошта шуд';

  @override
  String get snackTelegramSendFailed =>
      'Фиристодан мумкин нашуд. Муштарӣ ба бот пайваст нест?';

  @override
  String get snackNoPhoneNumber => 'Рақами телефон нишон дода нашудааст';

  @override
  String get snackPrintError => 'Хатои чоп';

  @override
  String get snackSaveError => 'Хатои нигоҳдорӣ';

  @override
  String get snackLoadError => 'Хатои боркунӣ';

  @override
  String get snackPrinterNotConnected =>
      'Принтер пайваст нест. Дар Танзимот → Принтер танзим кунед.';

  @override
  String get snackIntakeSuccess => 'Қабул бомуваффақият анҷом шуд';

  @override
  String get snackCalculationCopied => 'Ҳисобкунӣ нусхабардорӣ шуд';

  @override
  String get snackSyncCompleted => 'Ҳамоҳангсозӣ иҷро шуд';

  @override
  String get snackShiftClosed => 'Навбат пӯшида шуд';

  @override
  String get snackShiftOpened => 'Навбат кушода шуд';

  @override
  String get snackTestPrintDone => 'Чопи санҷишӣ иҷро шуд';

  @override
  String get snackTestMessageSent => 'Паёми санҷишӣ фиристода шуд';

  @override
  String get snackReceiptPrinted => 'Чек чоп карда шуд';

  @override
  String get snackReceiptSentToTelegram => 'Чек ба Telegram фиристода шуд';

  @override
  String get snackTelegramBotDisabled =>
      'Боти магазин пайваст нест. Онро дар танзимот пайваст кунед';

  @override
  String get snackTelegramCustomerNotLinked =>
      'Харидор ба боти магазин пайваст нест';

  @override
  String snackContactAppMissing(String phone) {
    return 'Барнома кушода нашуд. Рақам: $phone';
  }

  @override
  String get snackTemplateSaved => 'Қолаб нигоҳ дошта шуд';

  @override
  String get snackLanguageSaved =>
      'Забон нигоҳ дошта шуд. Барои татбиқ барномаро аз нав оғоз кунед.';

  @override
  String snackCustomerSelectedForSale(String name) {
    return 'Муштарӣ $name барои фурӯш интихоб шуд';
  }

  @override
  String snackStoreSelected(String name) {
    return 'Мағозаи \"$name\" интихоб шуд';
  }

  @override
  String snackPrintErrorDetails(String error) {
    return 'Хатои чоп: $error';
  }

  @override
  String snackConnectionError(String error) {
    return 'Хатои пайвастшавӣ: $error';
  }

  @override
  String snackSyncError(String error) {
    return 'Хатои ҳамоҳангсозӣ: $error';
  }

  @override
  String snackGenericError(String error) {
    return 'Хатогӣ: $error';
  }

  @override
  String snackProductAddedToCart(String name) {
    return '$name ба сабад илова шуд';
  }

  @override
  String get snackActionGoToCheckout => 'Ба касса';

  @override
  String get investmentCreated => 'Маблағгузорӣ илова шуд';

  @override
  String get investmentUpdated => 'Маблағгузорӣ нав карда шуд';

  @override
  String get investmentDeleted => 'Маблағгузорӣ нест карда шуд';

  @override
  String get investmentAddPageTitle => 'Маблағгузорӣ илова кардан';

  @override
  String get investmentEditPageTitle => 'Маблағгузориро тағйир додан';

  @override
  String get investmentDeleteTitle => 'Маблағгузорӣ нест карда шавад?';

  @override
  String get investmentStatusLabel => 'Ҳолат';

  @override
  String get investmentInvestorNameRequiredError =>
      'Номи сармоягузорро ворид кунед';

  @override
  String get investmentStartDateLabel => 'Санаи оғоз';

  @override
  String get investmentEndDateLabel => 'Санаи анҷом (ихтиёрӣ)';

  @override
  String get investmentInvestorNameLabel => 'Номи сармоягузор *';

  @override
  String get investmentAmountLabel => 'Маблағ *';

  @override
  String get investmentReturnAmountLabel => 'Маблағи баргардонӣ';

  @override
  String get investmentInvestorPhoneLabel => 'Телефони сармоягузор';

  @override
  String get investments => 'Маблағгузориҳо';

  @override
  String get investmentEmptyState => 'Ҳоло маблағгузорӣ нест';

  @override
  String get investmentStatusActive => 'Фаъол';

  @override
  String get investmentStatusCompleted => 'Анҷом ёфт';

  @override
  String get investmentStatusCancelled => 'Бекор шуд';

  @override
  String get currenciesPageTitle => 'Қурби асъор';

  @override
  String get currenciesHistoryChartTitle => 'Динамика дар 30 рӯз';

  @override
  String get currenciesNoHistoryData => 'Барои 30 рӯз маълумот нест';

  @override
  String get currenciesConverterTitle => 'Конвертер';

  @override
  String get currenciesConvertedResultLabel => 'Натиҷа (бо TJS):';

  @override
  String get nbtBankLabel => 'БМТ — Бонки миллии Тоҷикистон';

  @override
  String get currencyUsd => 'Доллари ИМА';

  @override
  String get currencyRub => 'Рубли русӣ';

  @override
  String get currencyEur => 'Евро';

  @override
  String get currencyCny => 'Юани чинӣ';
}
