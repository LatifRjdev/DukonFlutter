// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Uzbek (`uz`).
class AppLocalizationsUz extends AppLocalizations {
  AppLocalizationsUz([String locale = 'uz']) : super(locale);

  @override
  String get appTitle => 'DukonPro';

  @override
  String get appTagline => 'Do\'kon boshqaruvi';

  @override
  String get save => 'Saqlash';

  @override
  String get cancel => 'Bekor qilish';

  @override
  String get delete => 'O\'chirish';

  @override
  String get actionCannotBeUndone => 'Bu amalni bekor qilib bo\'lmaydi.';

  @override
  String deleteConfirmBody(String name) {
    return '\"$name\" o\'chirilsinmi?';
  }

  @override
  String get edit => 'Tahrirlash';

  @override
  String get modify => 'O\'zgartirish';

  @override
  String get create => 'Yaratish';

  @override
  String get search => 'Qidirish';

  @override
  String get searchPlaceholder => 'Qidirish...';

  @override
  String get back => 'Orqaga';

  @override
  String get next => 'Keyingi';

  @override
  String get done => 'Tayyor';

  @override
  String get share => 'Ulashish';

  @override
  String get printLabel => 'Chop etish';

  @override
  String get close => 'Yopish';

  @override
  String get confirm => 'Tasdiqlash';

  @override
  String get allow => 'Ruxsat berish';

  @override
  String get decline => 'Rad etish';

  @override
  String get apply => 'Qo\'llash';

  @override
  String get retry => 'Qayta urinish';

  @override
  String get clear => 'Tozalash';

  @override
  String get restore => 'Tiklash';

  @override
  String get reset => 'Asliga qaytarish';

  @override
  String get loadMore => 'Yana yuklash';

  @override
  String get justNow => 'hozirgina';

  @override
  String minutesAgo(String minutes) {
    return '$minutes daq oldin';
  }

  @override
  String hoursAgo(String hours) {
    return '$hours soat oldin';
  }

  @override
  String daysAgo(String days) {
    return '$days kun oldin';
  }

  @override
  String daysAgoShort(String days) {
    return '$days k oldin';
  }

  @override
  String get loading => 'Yuklanmoqda...';

  @override
  String get processing => 'Ishlanmoqda...';

  @override
  String get error => 'Xatolik';

  @override
  String get errorSessionExpired => 'Seans tugadi. Qaytadan kiring.';

  @override
  String get errorBadRequest => 'Ma\'lumotlar noto\'g\'ri';

  @override
  String get errorForbidden => 'Huquqingiz yetarli emas';

  @override
  String get errorNotFound => 'Obyekt topilmadi';

  @override
  String get errorConflict => 'Ziddiyat: bunday yozuv allaqachon bor';

  @override
  String get errorBarcodeTaken => 'Bunday shtrix-kodli tovar allaqachon bor';

  @override
  String get errorSkuTaken => 'Bunday artikulli tovar allaqachon bor';

  @override
  String get errorQuantityNotWhole => 'Bu tovar faqat butun sotiladi';

  @override
  String get errorUnitNeedsWholeStock =>
      'Birlikni almashtirib bo\'lmaydi: qoldiq yoki minimum kasrli';

  @override
  String get errorFileTooLarge => 'Fayl juda katta: 5 MB gacha mumkin';

  @override
  String get errorTooManyRequests =>
      'Urinishlar juda ko\'p, keyinroq qayta urining';

  @override
  String get errorServer => 'Server xatosi, keyinroq qayta urining';

  @override
  String get errorCache => 'Ichki xotira xatosi';

  @override
  String get errorUnknown => 'Amalni bajarib bo\'lmadi';

  @override
  String get success => 'Muvaffaqiyatli';

  @override
  String get saved => 'Saqlandi';

  @override
  String get noCustomer => 'Mijozsiz';

  @override
  String get noData => 'Ma\'lumot yo\'q';

  @override
  String get noResults => 'Hech narsa topilmadi';

  @override
  String get emptyList => 'Ro\'yxat bo\'sh';

  @override
  String get noCustomers => 'Mijozlar yo\'q';

  @override
  String get product => 'Tovar';

  @override
  String get productNotFound => 'Tovar topilmadi';

  @override
  String get storeNotSelectedError => 'Do\'kon tanlanmagan';

  @override
  String get difference => 'Farq';

  @override
  String get all => 'Barchasi';

  @override
  String get login => 'Kirish';

  @override
  String get register => 'Ro\'yxatdan o\'tish';

  @override
  String get logout => 'Chiqish';

  @override
  String get phone => 'Telefon raqami';

  @override
  String get phoneLabel => 'Telefon';

  @override
  String get password => 'Parol';

  @override
  String get wrongPassword => 'Parol noto\'g\'ri';

  @override
  String get wrongCredentials => 'Telefon raqami yoki parol noto\'g\'ri';

  @override
  String get accountBlocked =>
      'Akkaunt bloklangan. Qo\'llab-quvvatlash xizmatiga murojaat qiling.';

  @override
  String get name => 'Ism';

  @override
  String get email => 'Elektron pochta';

  @override
  String get emailInvalid => 'Pochta manzilini tekshiring';

  @override
  String get forgotPassword => 'Parolni unutdingizmi?';

  @override
  String get forgotPasswordSubtitle =>
      'Akkauntingizga bog\'langan telefon raqamini kiriting. Biz tasdiqlash kodini yuboramiz.';

  @override
  String get forgotPasswordSendCodeButton => 'Kodni yuborish';

  @override
  String get forgotPasswordBackToLogin => 'Kirishga qaytish';

  @override
  String get forgotPasswordNoEmail =>
      'Akkauntga pochta ulanmagan, shuning uchun kodni yuborib bo\'lmaydi. Qo\'llab-quvvatlash xizmatiga murojaat qiling.';

  @override
  String get createPassword => 'Parol yarating';

  @override
  String get createPasswordSubtitle =>
      'Akkauntingiz uchun yangi parol yarating';

  @override
  String get createPasswordSaveButton => 'Parolni saqlash';

  @override
  String get enterOtp => 'Tasdiqlash kodini kiriting';

  @override
  String get otpSent => 'Kod raqamingizga yuborildi';

  @override
  String get wrongCode => 'Kod noto\'g\'ri yoki muddati tugagan';

  @override
  String get otpPageTitle => 'Tasdiqlash';

  @override
  String otpInstructions(String destination) {
    return 'Ushbu manzilga yuborilgan 6 xonali kodni kiriting:\n$destination';
  }

  @override
  String get otpResendButton => 'Kodni qayta yuborish';

  @override
  String otpResendCountdown(String seconds) {
    return 'Qayta yuborish $seconds soniyadan keyin';
  }

  @override
  String get phoneHint => '+992XXXXXXXXX';

  @override
  String get loginWelcome => 'Xush kelibsiz!';

  @override
  String get registerWelcome => 'Akkaunt yarating';

  @override
  String get confirmPassword => 'Parolni tasdiqlang';

  @override
  String get noAccount => 'Akkauntingiz yo\'qmi?';

  @override
  String get hasAccount => 'Akkauntingiz bormi?';

  @override
  String get registerTitle => 'Ro\'yxatdan o\'tish';

  @override
  String get registerSubtitle => 'Do\'konni boshqarish uchun akkaunt yarating';

  @override
  String get registerEmailLabel => 'Elektron pochta (ixtiyoriy)';

  @override
  String get registerEmailHelper => 'Parolni tiklashga yordam beradi';

  @override
  String get registerPhoneTaken =>
      'Bu raqam allaqachon ro\'yxatdan o\'tgan. Agar sizni do\'kon qo\'shgan bo\'lsa, taklif kodi bilan kiring.';

  @override
  String get registerPasswordSameAsContact =>
      'Parol telefon raqami yoki pochta bilan bir xil bo\'lmasligi kerak';

  @override
  String get inviteCode => 'Taklif kodi';

  @override
  String get acceptInviteTitle => 'Taklif kodi bilan kirish';

  @override
  String get acceptInviteSubtitle =>
      'Do\'kon sizni qo\'shgan raqamni va sizga berilgan kodni kiriting. Parolni o\'zingiz o\'ylab toping.';

  @override
  String get acceptInviteWrongCode =>
      'Kod noto\'g\'ri yoki endi amal qilmaydi. Do\'kondan yangisini so\'rang.';

  @override
  String get onboardingTitle1 => 'Do\'koningizni boshqaring';

  @override
  String get onboardingTitle2 => 'Tezkor savdo';

  @override
  String get onboardingTitle3 => 'Tovarlar hisobi';

  @override
  String get onboardingTitle4 => 'Tahlillar';

  @override
  String get onboardingDesc1 =>
      'Biznesingizni bitta ilovada to\'liq nazorat qiling';

  @override
  String get onboardingDesc2 =>
      'Qulay kassa yordamida savdoni soniyalarda amalga oshiring';

  @override
  String get onboardingDesc3 =>
      'Tovar qoldiqlarini, kirim va chiqimni kuzating';

  @override
  String get onboardingDesc4 =>
      'Daromad, foyda va savdo bo\'yicha batafsil hisobotlar';

  @override
  String get onboardingSalesDesc =>
      'Qulay kassada savdoni bir necha soniyada bajaring';

  @override
  String get onboardingInventoryDesc =>
      'Omborning to\'liq nazorati: kirim, chiqim va qoldiqlar real vaqtda';

  @override
  String get onboardingAnalyticsDesc =>
      'Daromad, foyda va savdo statistikasi bitta ekranda';

  @override
  String get onboardingOfflineTitle => 'Internetsiz ishlaydi';

  @override
  String get onboardingOfflineDesc =>
      'Internetsiz soting, ma\'lumotlar avtomatik sinxronlanadi';

  @override
  String get skip => 'O\'tkazib yuborish';

  @override
  String get getStarted => 'Boshlash';

  @override
  String get createStore => 'Do\'kon yaratish';

  @override
  String get storeName => 'Do\'kon nomi';

  @override
  String get createStoreNameRequiredError => 'Nomini kiriting';

  @override
  String get storeCategory => 'Do\'kon turi';

  @override
  String get storeAddress => 'Do\'kon manzili';

  @override
  String get createStoreAddressLabel => 'Manzil (ixtiyoriy)';

  @override
  String get createStorePhoneLabel => 'Do\'kon telefoni (ixtiyoriy)';

  @override
  String get grocery => 'Oziq-ovqat';

  @override
  String get clothing => 'Kiyim-kechak';

  @override
  String get electronics => 'Elektronika';

  @override
  String get hardware => 'Qurilish mollari';

  @override
  String get pharmacy => 'Dorixona';

  @override
  String get other => 'Boshqa';

  @override
  String get currency => 'Valyuta';

  @override
  String get myStoresEditTitle => 'Do\'konni tahrirlash';

  @override
  String get myStoresAddTitle => 'Do\'kon qo\'shish';

  @override
  String get myStoresNameLabel => 'Nomi *';

  @override
  String get myStoresCategoryLabel => 'Kategoriya *';

  @override
  String get myStoresEmptyState => 'Do\'konlar yo\'q';

  @override
  String get myStoresActiveStatus => 'Faol';

  @override
  String get myStoresDeleteAction => 'Do\'konni o\'chirish';

  @override
  String get myStoresDeleteTitle => 'Do\'kon o\'chirilsinmi?';

  @override
  String myStoresDeleteBody(String name) {
    return '«$name» do\'koni tovarlari, savdolari va hisobotlari bilan birga sizda va xodimlaringizda yo\'qoladi. Uni ilovada qaytarib bo\'lmaydi.';
  }

  @override
  String get products => 'Tovarlar';

  @override
  String get addProduct => 'Tovar qo\'shish';

  @override
  String get editProduct => 'Tovarni tahrirlash';

  @override
  String get newProductTitle => 'Yangi tovar';

  @override
  String get addProductStepBasic => 'Asosiy';

  @override
  String get addProductStepPrices => 'Narxlar';

  @override
  String get addProductStepStock => 'Ombor';

  @override
  String get addProductNameRequiredLabel => 'Tovar nomi *';

  @override
  String get addProductSkuLabel => 'Artikul (SKU)';

  @override
  String get addProductImageSizeHint => 'JPG, PNG, 5 MB gacha';

  @override
  String get addProductInitialQuantityLabel => 'Boshlang\'ich miqdor *';

  @override
  String get addProductQuantityRequiredError => 'Miqdorni kiriting';

  @override
  String get addProductMinStockLabel => 'Eng kam qoldiq';

  @override
  String get addProductPhotoSectionLabel => 'Tovar rasmi';

  @override
  String get addProductTapToUploadHint => 'Yuklash uchun bosing';

  @override
  String get addProductSavedSyncingMessage =>
      'Tovar saqlandi. Sinxronlash fonda davom etmoqda.';

  @override
  String get addProductSavedMessage => 'Tovar saqlandi';

  @override
  String get addProductSavedWithoutPhotoMessage =>
      'Tovar saqlandi, lekin rasmsiz: rasm faqat internet orqali yuklanadi. Uni keyinroq qo\'shing';

  @override
  String get addPhotoLabel => 'Rasm qo\'shish';

  @override
  String get productName => 'Tovar nomi';

  @override
  String get productCountOne => 'tovar';

  @override
  String get productCountFew => 'tovar';

  @override
  String get productCountMany => 'tovar';

  @override
  String get saleCountOne => 'savdo';

  @override
  String get saleCountFew => 'savdo';

  @override
  String get saleCountMany => 'savdo';

  @override
  String get itemName => 'Nomi';

  @override
  String get barcode => 'Shtrix-kod';

  @override
  String get barcodeScannerTitle => 'Shtrix-kod skaneri';

  @override
  String get barcodeScannerHint => 'Kamerani shtrix-kodga to\'g\'rilang';

  @override
  String get costPrice => 'Xarid narxi';

  @override
  String get sellPrice => 'Sotuv narxi';

  @override
  String get price => 'Narx';

  @override
  String get wholesalePrice => 'Ulgurji narx';

  @override
  String get costPriceRequiredLabel => 'Tannarx *';

  @override
  String get sellPriceRequiredLabel => 'Sotuv narxi *';

  @override
  String get costPriceRequiredError => 'Tannarxni kiriting';

  @override
  String get sellPriceRequiredError => 'Sotuv narxini kiriting';

  @override
  String get invalidFormatError => 'Format noto\'g\'ri';

  @override
  String get wholeNumberOnlyError => 'Faqat butun son';

  @override
  String quantityByPrice(String quantity, String price) {
    return '$quantity × $price';
  }

  @override
  String get quantityDecimalsError =>
      'Verguldan keyin ko\'pi bilan uchta raqam';

  @override
  String quantityMaxError(String value) {
    return 'Ko\'pi bilan $value';
  }

  @override
  String get enterName => 'Ismni kiriting';

  @override
  String get enterQuantityHint => 'Miqdorni kiriting';

  @override
  String get enterCostPriceHint => 'Tannarxni kiriting';

  @override
  String get phoneRequired => 'Telefon raqamini kiriting';

  @override
  String get passwordMinLength => 'Kamida 6 ta belgi';

  @override
  String get passwordsDoNotMatch => 'Parollar mos kelmadi';

  @override
  String get invalidAmount => 'Summa noto\'g\'ri';

  @override
  String get amountMustBePositive => 'Summa 0 dan katta bo\'lishi kerak';

  @override
  String amountExceedsMax(String maxAmount) {
    return 'Summa $maxAmount dan oshmasligi kerak';
  }

  @override
  String get invalidValue => 'Qiymat noto\'g\'ri';

  @override
  String get percentRangeError => '0 dan 100 gacha';

  @override
  String get percentRangeErrorFrom1 => '1 dan 100 gacha';

  @override
  String get quantity => 'Miqdor';

  @override
  String get quantityShort => 'Miqdor';

  @override
  String get category => 'Kategoriya';

  @override
  String get categories => 'Kategoriyalar';

  @override
  String get categoriesEditTitle => 'Kategoriyani tahrirlash';

  @override
  String get categoriesNewTitle => 'Yangi kategoriya';

  @override
  String get categoriesDeleteTitle => 'Kategoriya o\'chirilsinmi?';

  @override
  String get categoriesEmptyTitle => 'Kategoriyalar yo\'q';

  @override
  String get categoriesEmptySubtitle =>
      'Tovarlaringiz uchun birinchi kategoriyani yarating';

  @override
  String get categoriesEmptyButton => 'Kategoriya yaratish';

  @override
  String get allCategories => 'Barcha kategoriyalar';

  @override
  String get uncategorized => 'Kategoriyasiz';

  @override
  String get unit => 'O\'lchov birligi';

  @override
  String get pcs => 'dona';

  @override
  String get kg => 'kg';

  @override
  String get liter => 'l';

  @override
  String get meter => 'm';

  @override
  String get pack => 'qad';

  @override
  String get box => 'quti';

  @override
  String get unitPiece => 'Dona';

  @override
  String get unitKilogram => 'Kilogramm';

  @override
  String get unitLiter => 'Litr';

  @override
  String get unitMeter => 'Metr';

  @override
  String get unitBox => 'Quti';

  @override
  String get unitPack => 'Qadoq';

  @override
  String get inStock => 'Mavjud';

  @override
  String get outOfStock => 'Mavjud emas';

  @override
  String get lowStock => 'Omborda kam';

  @override
  String get importProducts => 'Tovarlarni import qilish';

  @override
  String get importProductsSubtitle =>
      'Tovarlar ro\'yxatini Excel (.xlsx) faylidan yuklang.\nTo\'g\'ri format uchun shablonni yuklab oling.';

  @override
  String get importProductsSelectFile => 'Faylni tanlash';

  @override
  String get importProductsDownloadTemplate => 'Shablonni yuklab olish';

  @override
  String importProductsFoundCount(String count) {
    return '$count ta tovar topildi';
  }

  @override
  String importProductsErrorsBadge(String count) {
    return '$count ta xato';
  }

  @override
  String importProductsRowError(String row, String message) {
    return '$row-qator: $message';
  }

  @override
  String importProductsConfirmButton(String count) {
    return '$count ta tovarni import qilish';
  }

  @override
  String get importProductsCompleted => 'Import yakunlandi';

  @override
  String importProductsCreatedCount(String count) {
    return 'Yaratildi: $count';
  }

  @override
  String importProductsSkippedCount(String count) {
    return 'O\'tkazib yuborildi: $count';
  }

  @override
  String importProductsErrorsSummary(String count) {
    return 'Xatolar: $count';
  }

  @override
  String importProductsMoreErrorsCount(String count) {
    return '...va yana $count ta';
  }

  @override
  String get importProductsNotExcelError =>
      'Faylni ochib bo\'lmadi. Jadvalni Excel (.xlsx) formatida saqlang va qayta yuklang';

  @override
  String get importProductsEmptyError =>
      'Faylda tovar yo\'q. Shablonni to\'ldiring va qayta yuklang';

  @override
  String get importProductsTooMuchError =>
      'Faylda ma\'lumot juda ko\'p. Faqat tovarlar ro\'yxatini qoldiring, 1000 qatorgacha';

  @override
  String get importProductsTooComplexError =>
      'Jadval bezagi murakkab bo\'lgani uchun o\'qilmadi. Tovarlarni shablonimizga ko\'chiring va uni yuklang';

  @override
  String get importProductsTemplateSaved =>
      'Shablon yuklab olindi, lekin telefonda jadval dasturi yo\'q. Faylni Excel bor joyga yuboring';

  @override
  String get scanBarcode => 'Shtrix-kodni skanerlash';

  @override
  String get step1BasicInfo => 'Asosiy ma\'lumot';

  @override
  String get step2PriceStock => 'Narx va qoldiq';

  @override
  String get step3Additional => 'Qo\'shimcha';

  @override
  String get sku => 'Artikul';

  @override
  String get noProducts => 'Tovarlar yo\'q';

  @override
  String get noProductsFound => 'Tovarlar topilmadi';

  @override
  String get emptyProductsTitle => 'Birinchi tovaringizni qo\'shing';

  @override
  String get emptyProductsSubtitle =>
      'Savdo va omborni boshqarish uchun do\'koningizga tovar qo\'shishni boshlang';

  @override
  String get importFromExcel => 'Excel\'dan import';

  @override
  String get productSearchHint => 'Tovar qidirish';

  @override
  String get productFilterLowStock => 'Tugayapti';

  @override
  String get productFilterAttention => 'E\'tibor talab qiladi';

  @override
  String get productsEmptyFilteredTitle => 'Filtr bo\'yicha tovar yo\'q';

  @override
  String get productsEmptyAddSubtitle => 'Katalogga birinchi tovarni qo\'shing';

  @override
  String get productsEmptyFilteredSubtitle =>
      'Filtr yoki qidiruv so\'zini o\'zgartirib ko\'ring';

  @override
  String productSkuLine(String sku) {
    return 'Art: $sku';
  }

  @override
  String productStockQuantityLine(String value) {
    return 'Omborda: $value';
  }

  @override
  String get productStatusActive => 'Faol';

  @override
  String get productStatusInactive => 'Faol emas';

  @override
  String get productDetailUnitLabel => 'Birlik';

  @override
  String productDetailCurrentStockLine(String qty, String unit) {
    return 'Joriy qoldiq: $qty $unit';
  }

  @override
  String productDetailMinStockLine(String qty, String unit) {
    return 'Eng kam: $qty $unit';
  }

  @override
  String get productDetailBarcodeLabel => 'Shtrix-kod';

  @override
  String get productDetailStockAvailabilityTitle => 'Omborda mavjudligi';

  @override
  String get productDetailInfoSectionTitle => 'Ma\'lumot';

  @override
  String get productDetailSellButton => 'Sotish';

  @override
  String get productDetailDeleteConfirmTitle => 'Tovar o\'chirilsinmi?';

  @override
  String get productDetailMovementHistoryLoadError =>
      'Harakatlar tarixini yuklab bo\'lmadi';

  @override
  String get productDetailMovementHistoryTitle => 'Harakatlar tarixi';

  @override
  String get productDetailNoMovements => 'Harakatlar yo\'q';

  @override
  String get productDetailBatchNoDataMessage =>
      'Oxirgi xarid haqida ma\'lumot yo\'q. Partiya o\'zini qanday qoplayotganini ko\'rish uchun kirimni rasmiylashtiring.';

  @override
  String get productDetailBatchPayabilityTitle =>
      'Partiyaning o\'zini qoplashi';

  @override
  String get productDetailBatchCostLabel => 'Partiya tannarxi';

  @override
  String get productDetailBatchRevenueLabel => 'Partiyadan tushum';

  @override
  String get productDetailBatchProfitEarnedLabel => 'Olingan foyda';

  @override
  String get productDetailBatchTimeToPaybackLabel =>
      'Partiya o\'zini qoplashigacha';

  @override
  String get productDetailBatchPaidOffLabel => 'Partiya o\'zini qopladi';

  @override
  String get productDetailStockRemainingLabel => 'Qoldiq';

  @override
  String productDetailStockRemainingValue(String qty, String value) {
    return '$qty, $value';
  }

  @override
  String productDetailBatchPaybackPercentLine(String percent) {
    return '$percent% qoplandi';
  }

  @override
  String get pos => 'Kassa';

  @override
  String get checkout => 'Savdoni rasmiylashtirish';

  @override
  String get cart => 'Savat';

  @override
  String get emptyCart => 'Savat bo\'sh';

  @override
  String get subtotal => 'Oraliq jami';

  @override
  String get discount => 'Chegirma';

  @override
  String get total => 'Jami';

  @override
  String get totalCaps => 'JAMI';

  @override
  String totalTjsLine(String amount) {
    return 'Jami: $amount TJS';
  }

  @override
  String get cash => 'Naqd';

  @override
  String get card => 'Karta';

  @override
  String get cardPaymentConfirmTitle => 'Karta bilan to\'lanadimi?';

  @override
  String cardPaymentConfirmMessage(String total) {
    return 'To\'lov summasi: $total';
  }

  @override
  String get debt => 'Qarzga';

  @override
  String get mixed => 'Aralash to\'lov';

  @override
  String get paymentMixedShort => 'Aralash';

  @override
  String get posCheckoutSearchHint => 'Nomi bo\'yicha qidirish';

  @override
  String get posCheckoutEmptyCartSubtitle =>
      'Tovarni qidiruv orqali toping yoki yuqoridagi ro\'yxatdan tanlang';

  @override
  String posCheckoutCartHeader(String count, String word) {
    return 'Savat ($count $word)';
  }

  @override
  String posCheckoutCta(String total) {
    return 'Savdoni rasmiylashtirish — $total';
  }

  @override
  String posCheckoutBirthdayDiscountLabel(String percent) {
    return 'Tug\'ilgan kun (-$percent%)';
  }

  @override
  String posCheckoutPointsRedeemPreview(String points, String value) {
    return '$points ball = -$value TJS';
  }

  @override
  String posCheckoutPointsAvailableInline(String points) {
    return '$points ball mavjud';
  }

  @override
  String get posCheckoutRedeemPointsTitle => 'Ballarni ishlatish';

  @override
  String posCheckoutPointsAvailableLabel(String points) {
    return 'Mavjud: $points ball';
  }

  @override
  String posCheckoutDiscountPreview(String amount) {
    return 'Chegirma: -$amount TJS';
  }

  @override
  String get posCheckoutDiscountTooBig =>
      'Chegirma chek summasidan katta bo\'lishi mumkin emas';

  @override
  String get posCheckoutFreeSaleTitle => 'Bepul berilsinmi?';

  @override
  String get posCheckoutFreeSaleBody =>
      'Chegirma chek summasiga teng: xaridor hech narsa to\'lamaydi.';

  @override
  String get posCheckoutDiscountPercentHint => 'Foiz';

  @override
  String get posCheckoutDiscountAmountHint => 'Summa';

  @override
  String posCheckoutStoreDiscountLine(String name, String value) {
    return '$name: $value';
  }

  @override
  String get posCheckoutStoreDiscountsFailed =>
      'Do\'kon chegirmalari yuklanmadi';

  @override
  String get transfer => 'O\'tkazma';

  @override
  String get paidAmount => 'To\'langan';

  @override
  String get change => 'Qaytim';

  @override
  String get debtAmount => 'Qarz miqdori';

  @override
  String get addToCart => 'Savatga';

  @override
  String get removeFromCart => 'Savatdan olib tashlash';

  @override
  String get clearCart => 'Savatni tozalash';

  @override
  String get cartMaxStockReached => 'Omborda boshqa yo\'q';

  @override
  String get cartRestoreDialogTitle => 'Savat tiklansinmi?';

  @override
  String cartRestoreDialogMessage(String time, String count) {
    return 'Saqlangan savat topildi ($time, $count ta tovar).';
  }

  @override
  String get saleSuccess => 'Savdo rasmiylashtirildi';

  @override
  String get saleSuccessTitle => 'Savdo rasmiylashtirildi!';

  @override
  String saleSuccessChangeLine(String amount) {
    return 'Qaytim: $amount';
  }

  @override
  String get saleSuccessSendToTelegramButton => 'Telegram\'ga yuborish';

  @override
  String saleSuccessReceiptShareTextWhatsapp(String receiptNo, String total) {
    return 'Chek №$receiptNo\nJami: $total TJS';
  }

  @override
  String saleSuccessReceiptShareTextSms(String receiptNo, String total) {
    return 'Chek №$receiptNo, Jami: $total TJS';
  }

  @override
  String get receiptNo => 'Chek №';

  @override
  String get receiptQtyAbbrev => 'Miq.';

  @override
  String get receiptQtyAbbrevShort => 'Miq';

  @override
  String receiptPointsEarnedLine(String points) {
    return 'Berilgan ballar: +$points';
  }

  @override
  String receiptPointsBalanceLine(String points) {
    return 'Balansingiz: $points ball';
  }

  @override
  String get printReceipt => 'Chekni chop etish';

  @override
  String get printReceiptButton => 'Chekni chop etish';

  @override
  String get shareReceipt => 'Chekni yuborish';

  @override
  String get newSale => 'Yangi savdo';

  @override
  String get payment => 'To\'lov';

  @override
  String get receipt => 'Chek';

  @override
  String get sales => 'Savdolar';

  @override
  String get salesHistory => 'Savdo tarixi';

  @override
  String get salesFilterSheetTitle => 'Filtrlar';

  @override
  String get salesFilterReset => 'Asliga qaytarish';

  @override
  String get salesFilterCustomDates => 'Sanalarni tanlash';

  @override
  String get salesFilterPaymentTypeSectionLabel => 'To\'lov turi';

  @override
  String get debtLabel => 'Qarz';

  @override
  String get salesFilterStatusSectionLabel => 'Holat';

  @override
  String get salesFilterStatusCompleted => 'Bajarildi';

  @override
  String get salesFilterStatusCancelled => 'Bekor qilindi';

  @override
  String get salesHistoryCustomDateChip => 'Tanlash';

  @override
  String get salesHistoryEmptySubtitle =>
      'Savdo tarixi birinchi amaliyotdan keyin shu yerda paydo bo\'ladi';

  @override
  String salesHistoryStatsLine(String count, String word, String amount) {
    return '$count ta $word  |  $amount';
  }

  @override
  String salesHistorySkippedRowsLine(String count, String word) {
    return '$count $word o\'tkazib yuborildi';
  }

  @override
  String salesHistorySaleSummaryLine(
    String customer,
    String itemsCount,
    String word,
  ) {
    return '$customer  •  $itemsCount ta $word';
  }

  @override
  String get recordsCountOne => 'yozuv';

  @override
  String get recordsCountFew => 'yozuv';

  @override
  String get recordsCountMany => 'yozuv';

  @override
  String get todaySales => 'Bugungi savdolar';

  @override
  String get transactionDetail => 'Amaliyot tafsilotlari';

  @override
  String get transactionDetailRefundedLabel => 'Qaytarildi';

  @override
  String get transactionDetailStatusReturned => 'Qaytarilgan';

  @override
  String get transactionDetailInfoSectionTitle => 'Ma\'lumot';

  @override
  String get transactionDetailNoItemsData => 'Tovarlar haqida ma\'lumot yo\'q';

  @override
  String get transactionDetailStatusPaid => 'To\'langan';

  @override
  String transactionDetailReceiptTitle(String receiptNo) {
    return 'Chek $receiptNo';
  }

  @override
  String get transactionDetailRetailCustomerFallback => 'Chakana';

  @override
  String get refund => 'Qaytarish';

  @override
  String get refundConfirmTitle => 'Qaytarish tasdiqlansinmi?';

  @override
  String refundConfirmBody(String amount, String count) {
    return 'Qaytarish summasi: $amount\nTanlangan tovarlar: $count';
  }

  @override
  String get refundInstructionBanner => 'Qaytariladigan tovarlarni tanlang';

  @override
  String get refundSelectAll => 'Barchasini tanlash';

  @override
  String get refundDeselectAll => 'Tanlovni bekor qilish';

  @override
  String get refundReasonLabel => 'Qaytarish sababi';

  @override
  String get refundReasonHint => 'Qaytarish sababini yozing';

  @override
  String get refundTotalLabel => 'Qaytarish summasi:';

  @override
  String get refundSubmitButton => 'Qaytarishni rasmiylashtirish';

  @override
  String get completed => 'Yakunlangan';

  @override
  String get returned => 'Qaytarilgan';

  @override
  String get partiallyReturned => 'Qisman qaytarilgan';

  @override
  String get cancelled => 'Bekor qilingan';

  @override
  String get noSales => 'Savdolar yo\'q';

  @override
  String get noSalesYet => 'Hozircha savdolar yo\'q';

  @override
  String get emptySalesSubtitle =>
      'Kassada birinchi savdoni bajaring, u shu yerda paydo bo\'ladi';

  @override
  String get emptySalesGoToCheckout => 'Kassaga o\'tish';

  @override
  String get stockIntake => 'Tovar kirimi';

  @override
  String get stockIntakeSearchHint => 'Kirim uchun tovar topish';

  @override
  String get stockIntakeEmptyState =>
      'Kirimni rasmiylashtirish uchun tovarni toping';

  @override
  String stockIntakeRemainingLine(String quantity, String unit) {
    return 'Qoldiq: $quantity $unit';
  }

  @override
  String stockIntakePriceLine(String price) {
    return 'Narx: $price';
  }

  @override
  String get stockIntakeCostPerUnitLabel => 'Tannarx (bir birlik uchun)';

  @override
  String get stockIntakeTotalCostLabel => 'Umumiy qiymat';

  @override
  String get stockMovement => 'Tovar harakati';

  @override
  String get purchase => 'Xarid';

  @override
  String get sale => 'Savdo';

  @override
  String get returnType => 'Qaytarish';

  @override
  String get adjustment => 'Tuzatish';

  @override
  String get writeOff => 'Hisobdan chiqarish';

  @override
  String get intakeType => 'Kirim';

  @override
  String get movementSale => 'Sotildi';

  @override
  String get movementReturn => 'Xaridordan qaytarish';

  @override
  String get movementTransfer => 'Ko\'chirish';

  @override
  String get supplier => 'Yetkazib beruvchi';

  @override
  String get selectSupplier => 'Yetkazib beruvchini tanlang';

  @override
  String get dashboard => 'Bosh sahifa';

  @override
  String get todayRevenue => 'Bugungi daromad';

  @override
  String get todayProfit => 'Bugungi foyda';

  @override
  String get totalProducts => 'Jami tovarlar';

  @override
  String get monthlySales => 'Oylik savdolar';

  @override
  String get quickActions => 'Tezkor amallar';

  @override
  String get profit => 'Foyda';

  @override
  String get margin => 'Marja';

  @override
  String get costOfGoods => 'Tannarx';

  @override
  String get more => 'Ko\'proq';

  @override
  String get moreSalesFinanceTitle => 'Savdo va moliya';

  @override
  String get moreStaffTitle => 'Xodimlar';

  @override
  String get moreRolesAndPermissions => 'Lavozimlar va huquqlar';

  @override
  String get moreCounterpartiesTitle => 'Hamkorlar';

  @override
  String get moreClients => 'Mijozlar';

  @override
  String get moreStoreTitle => 'Do\'kon';

  @override
  String get moreMyStores => 'Mening do\'konlarim';

  @override
  String get offline => 'Internet aloqasi yo\'q. Oflayn rejimda ishlaymiz.';

  @override
  String get offlineBannerNoConnection => 'Internet aloqasi yo\'q';

  @override
  String offlineBannerQueuedMessage(String count) {
    return 'Oflayn rejim · navbatda $count ta';
  }

  @override
  String get offlineBannerSyncing => 'Sinxronlanmoqda...';

  @override
  String offlineBannerSyncErrorMessage(String count) {
    return 'Sinxronlash xatosi · $count ta yuborilmadi';
  }

  @override
  String offlineBannerPendingMessage(String count) {
    return '$count ta amal sinxronlashni kutmoqda';
  }

  @override
  String get offlineBannerShowFailed => 'Ko\'rish';

  @override
  String get offlineResetSyncStatusButton => 'Sinxronlash holatini tozalash';

  @override
  String get offlineResetSyncStatusTitle => 'Sinxronlash holati tozalansinmi?';

  @override
  String get offlineResetSyncStatusBody =>
      'Ushbu qurilmadagi oxirgi sinxronlash vaqti belgisi tozalanadi. Telefondagi ma\'lumotlar o\'chirilmaydi.';

  @override
  String get offlineResetSyncStatusConfirm => 'Asliga qaytarish';

  @override
  String get offlineSyncErrorPartialDetail =>
      'amallarning bir qismi sinxronlanmadi';

  @override
  String get offlineAllSynced => 'Hammasi sinxronlandi';

  @override
  String offlinePendingOpsCount(String count) {
    return 'Navbatda $count ta amal';
  }

  @override
  String offlineLastSyncLabel(String date) {
    return 'Oxirgi sinxronlash: $date';
  }

  @override
  String get offlineNeverSynced => 'Sinxronlash hali bajarilmagan';

  @override
  String get offlineSyncingButton => 'Sinxronlanmoqda...';

  @override
  String get offlineSyncNowButton => 'Hozir sinxronlash';

  @override
  String get offlineAutoSyncLabel => 'Avtomatik sinxronlash';

  @override
  String get offlineAutoSyncDescription => 'Tarmoqqa ulanganda sinxronlash';

  @override
  String get offlineInfoBody =>
      'Oflayn rejimda barcha amallar telefonda saqlanadi va internet tiklanganda avtomatik sinxronlanadi.';

  @override
  String get offlineDataSectionLabel => 'Ma\'lumotlar';

  @override
  String offlineFailedOpsCount(String count) {
    return 'Yuborilmadi: $count';
  }

  @override
  String get offlineFailedTitle => 'Server qabul qilmadi';

  @override
  String get offlineFailedBody =>
      'Bu amallar faqat shu telefonda bor. Sababini tuzating va ularni qayta yuboring.';

  @override
  String get offlineFailedRetryButton => 'Qayta yuborish';

  @override
  String get offlineFailedDiscardTitle => 'Amal o\'chirilsinmi?';

  @override
  String offlineFailedDiscardBody(String operation) {
    return '«$operation» bu telefondan yo\'qoladi, serverda esa u yo\'q. Uni qaytarib bo\'lmaydi.';
  }

  @override
  String offlineFailedReasonWhole(String product) {
    return '«$product» faqat butun sotiladi';
  }

  @override
  String offlineFailedReasonStock(String product, String available) {
    return '«$product» tovari yetishmaydi, omborda $available';
  }

  @override
  String offlineFailedReasonStockGone(String product) {
    return '«$product» tovari boshqa kassada sotib bo\'lingan';
  }

  @override
  String get offlineOperationShift => 'Smenani ochish';

  @override
  String get offlineOperationStock => 'Tovar harakati';

  @override
  String get offlineOperationDebtPayment => 'Qarz to\'lovi';

  @override
  String get offlineOperationSupplierPayment => 'Yetkazib beruvchiga to\'lov';

  @override
  String get dashboardGreeting => 'Salom 👋';

  @override
  String get dashboardStoreFallback => 'Do\'kon';

  @override
  String get dashboardSelectStoreTitle => 'Do\'konni tanlang';

  @override
  String get dashboardOperationsTitle => 'Amaliyotlar';

  @override
  String get dashboardStockTitle => 'Ombordagi qoldiqlar';

  @override
  String dashboardStockSubtitle(String count, String word) {
    return '$count ta $word';
  }

  @override
  String dashboardStockSubtitleLow(String count, String word, String lowCount) {
    return '$count ta $word · $lowCount tasi kam';
  }

  @override
  String get dashboardCustomerOwedTitle => 'Sizga qarzdorlar';

  @override
  String get dashboardCustomerOwedSubtitle =>
      'Mijozlarning savdo bo\'yicha qarzlari';

  @override
  String get dashboardSupplierOwedTitle => 'Siz qarzdorsiz';

  @override
  String get dashboardSupplierOwedSubtitle => 'Yetkazib beruvchilarga qarz';

  @override
  String get dashboardInventorySubtitle => 'Haqiqiy qoldiqlarni tekshirish';

  @override
  String get dashboardRecentSalesTitle => 'Oxirgi savdolar';

  @override
  String get dashboardAllSalesLink => 'Barcha savdolar >';

  @override
  String get dashboardRevenueToday => 'Bugungi tushum';

  @override
  String get dashboardRevenueWeek => 'Haftalik tushum';

  @override
  String get dashboardRevenueMonth => 'Oylik tushum';

  @override
  String get dashboardRevenuePeriod => 'Davr tushumi';

  @override
  String dashboardSalesCountLabel(String count, String word) {
    return '$count ta $word';
  }

  @override
  String dashboardAvgCheckLabel(String value) {
    return 'O\'rtacha chek $value';
  }

  @override
  String dashboardSaleReceiptLabel(String receiptNo) {
    return 'Chek №$receiptNo';
  }

  @override
  String get inventoryTitle => 'Inventarizatsiya';

  @override
  String get inventoryCountIntro =>
      'Tovarlarning haqiqiy qoldig\'ini kutilgani bilan solishtirish uchun inventarizatsiyani boshlang.';

  @override
  String get inventoryCountStart => 'Inventarizatsiyani boshlash';

  @override
  String get inventoryCountingTitle => 'Sanash';

  @override
  String get inventoryCountEditHint =>
      'Raqamni bosing va javonda nechtaligini kiriting. Belgilanmagan tovarlar o\'zgarmaydi.';

  @override
  String get inventoryCountNothingCounted =>
      'Kamida bitta tovarni sanang: raqamni bosing va javonda nechtaligini kiriting.';

  @override
  String inventoryExpectedLine(String expected) {
    return 'Kutilgan: $expected';
  }

  @override
  String get inventoryResultsTitle => 'Natijalar';

  @override
  String get inventoryExpectedColumn => 'Kutilgan';

  @override
  String get inventoryActualColumn => 'Haqiqiy';

  @override
  String get inventoryCountCompleted => 'Inventarizatsiya yakunlandi';

  @override
  String get inventoryCountUpdated =>
      'Tovar qoldiqlari muvaffaqiyatli yangilandi.';

  @override
  String get customers => 'Xaridorlar';

  @override
  String get suppliers => 'Yetkazib beruvchilar';

  @override
  String get addCustomer => 'Xaridor qo\'shish';

  @override
  String get addSupplier => 'Yetkazib beruvchi qo\'shish';

  @override
  String get totalDebt => 'Umumiy qarz';

  @override
  String get totalSpent => 'Jami sarflangan';

  @override
  String get customer => 'Xaridor';

  @override
  String get selectCustomer => 'Mijozni tanlang';

  @override
  String get newCustomer => 'Yangi mijoz';

  @override
  String get editCustomer => 'Mijozni tahrirlash';

  @override
  String get customerAdded => 'Mijoz qo\'shildi';

  @override
  String get customerUpdated => 'Mijoz yangilandi';

  @override
  String get customerFormBirthdayLabel => 'Tug\'ilgan kun';

  @override
  String get customerFormPhoneLabel => 'Telefon (+992)';

  @override
  String get customerFormPhoneCodeError =>
      'Raqamning 9 ta raqamini kiriting, masalan 92 700 11 22';

  @override
  String get customerListSearchHint => 'Mijoz qidirish';

  @override
  String get customerListFilterDebt => 'Qarzdor';

  @override
  String get customerListFilterVip => 'VIP';

  @override
  String get customerListFilterNew => 'Yangi';

  @override
  String get customerListEmptyTitle => 'Hozircha mijozlar yo\'q';

  @override
  String get customerListEmptySubtitle =>
      'Savdo va qarzlarni kuzatish uchun birinchi mijozni qo\'shing';

  @override
  String get customerListEmptyButton => 'Mijoz qo\'shish';

  @override
  String get customerListFilterEmptyTitle => 'Bu filtr bo\'yicha mijoz yo\'q';

  @override
  String get customerListFilterEmptySubtitle =>
      'Boshqa filtrni tanlab ko\'ring';

  @override
  String get customerListResetFilterButton => 'Filtrni tozalash';

  @override
  String get customerListNameHint => 'Mijoz ismini kiriting';

  @override
  String get customerListAddConfirm => 'Qo\'shish';

  @override
  String customerListStatsLine(String count, String debt) {
    return 'Mijozlar: $count  |  Qarz: $debt';
  }

  @override
  String get customerListNoDebt => 'Qarzi yo\'q';

  @override
  String customerListPurchasesLine(String amount) {
    return 'Xaridlar: $amount';
  }

  @override
  String get customerDetailPageTitle => 'Mijoz';

  @override
  String get customerDetailSpentLabel => 'Sarflangan';

  @override
  String get customerDetailLoyaltyHistoryTitle => 'Ballar tarixi';

  @override
  String customerDetailPointsLine(String sign, String points) {
    return '$sign$points ball';
  }

  @override
  String customerDetailPointsExpiryLine(String date) {
    return '$date gacha';
  }

  @override
  String get newSupplier => 'Yangi yetkazib beruvchi';

  @override
  String get editSupplier => 'Yetkazib beruvchini tahrirlash';

  @override
  String get supplierAdded => 'Yetkazib beruvchi qo\'shildi';

  @override
  String get supplierUpdated => 'Yetkazib beruvchi yangilandi';

  @override
  String get supplierListSearchHint => 'Yetkazib beruvchi qidirish';

  @override
  String get supplierListEmptyTitle => 'Hozircha yetkazib beruvchilar yo\'q';

  @override
  String get supplierListEmptySubtitle =>
      'Ta\'minot va qarzlarni kuzatish uchun birinchi yetkazib beruvchini qo\'shing';

  @override
  String get supplierListNameHint => 'Yetkazib beruvchi nomini kiriting';

  @override
  String get supplierListAddConfirm => 'Qo\'shish';

  @override
  String get address => 'Manzil';

  @override
  String get settings => 'Sozlamalar';

  @override
  String get profile => 'Profil';

  @override
  String get language => 'Til';

  @override
  String get theme => 'Mavzu';

  @override
  String get darkMode => 'Qorong\'u rejim';

  @override
  String get notifications => 'Bildirishnomalar';

  @override
  String get about => 'Ilova haqida';

  @override
  String get notificationSettingsPageTitle => 'Bildirishnoma sozlamalari';

  @override
  String get notificationSettingsSubtitle =>
      'Qaysi bildirishnomalarni olishni tanlang';

  @override
  String get notificationSettingsLowStockTitle => 'Kam qoldiq';

  @override
  String get notificationSettingsLowStockSubtitle =>
      'Omborda tovar tugayotganda';

  @override
  String get notificationSettingsNewSaleSubtitle =>
      'Kassir savdoni rasmiylashtirganda';

  @override
  String get notificationSettingsShiftClosedTitle => 'Smena yopilishi';

  @override
  String get notificationSettingsShiftClosedSubtitle => 'Smena yopilganda';

  @override
  String get notificationSettingsDeliveryTitle => 'Yetkazib berildi';

  @override
  String get notificationSettingsDeliverySubtitle =>
      'Kuryer buyurtmani yetkazganda';

  @override
  String get notificationSettingsDebtReminderTitle => 'Qarz eslatmasi';

  @override
  String get notificationSettingsDebtReminderSubtitle =>
      'Mijozlarning muddati o\'tgan qarzlari (> 7 kun)';

  @override
  String get notificationSettingsStaleProductTitle => 'Sotilmay yotgan tovar';

  @override
  String get notificationSettingsStaleProductSubtitle =>
      'Tovar N kun sotilmasa va qoldiq hali ko\'p bo\'lsa, xabar berish';

  @override
  String get notificationSettingsDaysWithoutSaleLabel => 'Savdosiz kunlar';

  @override
  String get notificationSettingsRemainingPercentLabel =>
      'Qoldiq, partiyadan %';

  @override
  String debtReminderDueTomorrowBody(String customer, String amount) {
    return '$customer $amount TJS qarzdor. To\'lov muddati ertaga.';
  }

  @override
  String get debtReminderDueTodayTitle => 'Qarz to\'lash muddati';

  @override
  String debtReminderDueTodayBody(String customer, String amount) {
    return '$customer $amount TJS qarzdor. To\'lov muddati bugun!';
  }

  @override
  String get debtReminderOverdueTitle => 'Muddati o\'tgan qarz';

  @override
  String debtReminderOverdueBody(String customer, String amount) {
    return '$customer: $amount TJS qarz muddati o\'tgan';
  }

  @override
  String get lowStockAlertTitle => 'Omborda tovar kam';

  @override
  String lowStockAlertBody(String product, String quantity) {
    return '$product: $quantity qoldi';
  }

  @override
  String get notificationsEmptyState => 'Bildirishnomalar yo\'q';

  @override
  String get impersonationAccessGranted => 'Ruxsat berildi';

  @override
  String get impersonationRequestRejected => 'So\'rov rad etildi';

  @override
  String get impersonationRequestFailedMessage =>
      'So\'rovni bajarib bo\'lmadi, ehtimol u endi faol emas';

  @override
  String get impersonationBannerMessage =>
      'Siz Dukon yordam xizmati sifatida kirdingiz';

  @override
  String get impersonationBannerEndSession => 'Seansni tugatish';

  @override
  String get settingsLogoutTitle => 'Chiqish';

  @override
  String get settingsLogoutConfirmBody => 'Haqiqatan ham chiqmoqchimisiz?';

  @override
  String settingsPlanGateTitle(String plan) {
    return '$plan tarifida mavjud';
  }

  @override
  String get settingsPremiumGateBody =>
      'Internet-do\'kon bilan integratsiya PREMIUM tarifida mavjud. Qoldiq va buyurtmalarni saytingiz bilan sinxronlash uchun PREMIUM tarifiga o\'ting.';

  @override
  String get settingsPremiumGateLater => 'Keyinroq';

  @override
  String get settingsPremiumGateUpgrade => 'Tariflarga o\'tish';

  @override
  String get settingsSectionIntegrations => 'Integratsiyalar';

  @override
  String get settingsTileStaff => 'Sotuvchilar';

  @override
  String get settingsTileRoles => 'Lavozimlar va ruxsatlar';

  @override
  String get settingsTileReceiptTemplates => 'Chek shablonlari';

  @override
  String get settingsTileTelegramBot => 'Telegram-bot';

  @override
  String get settingsTileKkm => 'KKM / Fiskalizatsiya';

  @override
  String get settingsTilePrinter => 'Chek printeri';

  @override
  String get settingsTileScanner => 'Skaner';

  @override
  String get settingsSectionApp => 'Ilova';

  @override
  String get settingsTileOfflineMode => 'Oflayn rejim';

  @override
  String get settingsSynced => 'Sinxronlangan';

  @override
  String settingsPendingSyncOps(String count) {
    return 'Navbatda $count ta';
  }

  @override
  String get settingsSectionSubscription => 'Obuna';

  @override
  String get settingsPlanFallbackLabel => 'Tarif';

  @override
  String settingsPlanUntilDate(String plan, String date) {
    return '$plan, $date gacha';
  }

  @override
  String get settingsChangePlan => 'Tarifni o\'zgartirish';

  @override
  String get settingsLogoutButton => 'Akkauntdan chiqish';

  @override
  String get settingsDeleteAccountEntry => 'Akkauntni o\'chirish';

  @override
  String get deleteAccountTitle => 'Akkauntni o\'chirish';

  @override
  String get deleteAccountWarning =>
      'Bu amalni ortga qaytarib bo\'lmaydi. Akkauntingiz, do\'konlaringiz va ulardagi barcha ma\'lumotlar o\'chiriladi: tovarlar, savdolar, mijozlar, qarzlar va hisobotlar.';

  @override
  String get deleteAccountPasswordLabel => 'Tasdiqlash uchun parolni kiriting';

  @override
  String get deleteAccountConfirmButton => 'Akkauntni butunlay o\'chirish';

  @override
  String get deleteAccountSuccess => 'Akkaunt o\'chirildi';

  @override
  String get deleteAccountStaffRemain =>
      'Do\'konda xodimlar qolgan. Ularni o\'chiring yoki do\'konni topshiring, keyin qayta urining.';

  @override
  String get subscriptionFeatureSalesReport => 'Savdo hisoboti';

  @override
  String get subscriptionFeatureCurrencies => 'Valyutalar';

  @override
  String get subscriptionFeatureAllReports => 'Barcha hisobotlar';

  @override
  String get subscriptionFeatureExportPdfExcel => 'PDF/Excel\'ga eksport';

  @override
  String get subscriptionFeaturePrioritySupport => 'Ustuvor yordam';

  @override
  String subscriptionPriceLine(String amount) {
    return '$amount TJS/oy';
  }

  @override
  String subscriptionFeatureProductsLine(String count) {
    return '$count ta tovar';
  }

  @override
  String subscriptionFeatureStaffLine(String count) {
    return '$count ta xodim';
  }

  @override
  String subscriptionFeatureDiscountsLine(String count) {
    return '$count ta chegirma';
  }

  @override
  String get subscriptionFeatureUnlimited => 'Cheklovsiz';

  @override
  String get subscriptionActiveStatus => 'Faol';

  @override
  String get subscriptionTrialStatus => 'Sinov davri';

  @override
  String get subscriptionExpiredStatus => 'Tugagan';

  @override
  String get subscriptionPastDueStatus => 'To\'lov kechikkan';

  @override
  String get subscriptionUnknownStatus => 'Holat noma\'lum';

  @override
  String subscriptionTrialDaysLeftLine(String days) {
    return 'Sinov davri: $days kun qoldi';
  }

  @override
  String subscriptionExpiryUntilLine(String date) {
    return '$date gacha';
  }

  @override
  String subscriptionAdminDiscountBadge(String percent) {
    return 'Chegirma $percent%';
  }

  @override
  String get subscriptionPendingBannerText => 'To\'lov tasdig\'i kutilmoqda';

  @override
  String get subscriptionCurrentPlanBadge => 'Joriy tarif';

  @override
  String get subscriptionSelectPlanButton => 'Tanlash';

  @override
  String get subscriptionPaymentPendingStatus => 'Kutilmoqda';

  @override
  String get subscriptionPaymentConfirmedStatus => 'Tasdiqlandi';

  @override
  String get subscriptionPaymentRejectedStatus => 'Rad etildi';

  @override
  String get subscriptionPaymentFailedStatus => 'O\'tmadi';

  @override
  String get subscriptionPaymentRefundedStatus => 'Qaytarildi';

  @override
  String get subscriptionPaymentUnknownStatus => 'Holat noma\'lum';

  @override
  String subscriptionPaymentDialogTitle(String plan) {
    return 'To\'lov — $plan';
  }

  @override
  String subscriptionPaymentAmountLine(String amount) {
    return 'Summa: $amount TJS';
  }

  @override
  String get subscriptionCardTransferMethod => 'Kartaga o\'tkazma';

  @override
  String subscriptionPaymentMethodLine(String method) {
    return 'Usul: $method';
  }

  @override
  String subscriptionPaymentStatusLine(String status) {
    return 'Holat: $status';
  }

  @override
  String subscriptionPaymentDateLine(String date) {
    return 'Sana: $date';
  }

  @override
  String subscriptionAdminNoteLine(String note) {
    return 'Izoh: $note';
  }

  @override
  String get subscriptionReceiptLabel => 'Chek:';

  @override
  String get subscriptionReceiptImageUnavailable => 'Rasm mavjud emas';

  @override
  String get subscriptionPlansSectionTitle => 'Tariflar';

  @override
  String get subscriptionCameraSource => 'Kamera';

  @override
  String get subscriptionGallerySource => 'Galereya';

  @override
  String subscriptionPaymentSheetTitle(String plan) {
    return '«$plan» tarifi uchun to\'lov';
  }

  @override
  String get subscriptionTransferDetailsTitle => 'O\'tkazma rekvizitlari';

  @override
  String get subscriptionRecipientLabel => 'Qabul qiluvchi';

  @override
  String get subscriptionBankLabel => 'Bank';

  @override
  String get subscriptionUploadReceiptButton =>
      'Men o\'tkazdim — chekni yuklash';

  @override
  String get reportsExportSheetTitle => 'Hisobotni eksport qilish';

  @override
  String get reportsExportPdf => 'PDF yuklab olish';

  @override
  String get reportsExportExcelLocal => 'Excel yuklab olish (telefondagi)';

  @override
  String get reportsExportExcelAllData =>
      'Excel yuklab olish (barcha ma\'lumotlar)';

  @override
  String reportsPdfPeriodLabel(String period) {
    return 'Davr: $period';
  }

  @override
  String reportsShareSubjectWithPeriod(String tabName, String period) {
    return 'Hisobot: $tabName ($period)';
  }

  @override
  String get reportsRevenueColumnLabel => 'Tushum';

  @override
  String get reportsMetricColumnLabel => 'Ko\'rsatkich';

  @override
  String get reportsValueColumnLabel => 'Qiymat';

  @override
  String get reportsNetProfitLabel => 'Sof foyda';

  @override
  String get reportsMarginPercentLabel => 'Marja %';

  @override
  String get reportsDeadStockPdfLabel => 'Sotilmay yotgan tovarlar';

  @override
  String reportsShareSubject(String tabName) {
    return 'Hisobot: $tabName';
  }

  @override
  String reportsExportTypeShareSubject(String type) {
    return 'Eksport: $type';
  }

  @override
  String get reportsExportTypeSheetTitle => 'Nimani eksport qilish kerak?';

  @override
  String get reportsExcelTopProductsSectionHeader =>
      '=== Eng yaxshi tovarlar ===';

  @override
  String get reportsExcelDeadStockSectionHeader =>
      '=== Sotilmay yotgan tovarlar ===';

  @override
  String get reportsStockValueLabel => 'Ombor qiymati';

  @override
  String get reportsPageTitle => 'Hisobotlar';

  @override
  String get reportsChannelAll => 'Barcha kanallar';

  @override
  String get reportsChannelInStore => 'Do\'konda';

  @override
  String get reportsChannelOnline => 'Onlayn';

  @override
  String get reportsSalesDataSectionTitle => 'Savdo ma\'lumotlari';

  @override
  String get reportsAvgCheckColumnLabel => 'O\'rt. chek';

  @override
  String get reportsTop5ByRevenueChartTitle =>
      'Tushum bo\'yicha eng yaxshi 5 ta tovar';

  @override
  String get reportsExpensesByCategoryChartTitle =>
      'Kategoriyalar bo\'yicha xarajatlar';

  @override
  String get reportsDetailsSectionTitle => 'Tafsilotlar';

  @override
  String get reportsTopSalesSectionTitle => 'Eng ko\'p sotilganlar';

  @override
  String get reportsDeadStockSectionTitle =>
      'Sotilmay yotgan tovarlar (30+ kun)';

  @override
  String get reportsSalesByCashierChartTitle => 'Kassirlar bo\'yicha savdo';

  @override
  String reportsSalesCountTooltip(String count, String word) {
    return '$count ta $word';
  }

  @override
  String get finances => 'Moliya';

  @override
  String get financeDashboard => 'Moliyaviy boshqaruv paneli';

  @override
  String get financeDashboardPeriodHalfYear => '6 oy';

  @override
  String get financeTotalIncome => 'Umumiy daromad';

  @override
  String get financeTotalExpenses => 'Umumiy xarajatlar';

  @override
  String get financeGrossProfit => 'Yalpi foyda';

  @override
  String get financeNetProfit => 'Sof foyda';

  @override
  String get financeDashboardCurrencies => 'Valyutalar';

  @override
  String get financeDashboardDelivery => 'Yetkazib berish';

  @override
  String get financeDashboardReport => 'Hisobot';

  @override
  String get balance => 'Balans';

  @override
  String get currentBalance => 'Joriy balans';

  @override
  String get dynamics => 'Dinamika';

  @override
  String get transactions => 'Amaliyotlar';

  @override
  String get noTransactions => 'Amaliyotlar yo\'q';

  @override
  String get income => 'Daromad';

  @override
  String get incomes => 'Daromadlar';

  @override
  String get expenses => 'Xarajatlar';

  @override
  String get expense => 'Chiqim';

  @override
  String get salesCount => 'Sotuvlar soni';

  @override
  String get salesCountAbbrev => 'Savdolar';

  @override
  String get avgCheck => 'O\'rtacha chek';

  @override
  String get topProducts => 'Eng yaxshi mahsulotlar';

  @override
  String get period => 'Davr';

  @override
  String get day => 'Kun';

  @override
  String get today => 'Bugun';

  @override
  String get yesterday => 'Kecha';

  @override
  String get week => 'Hafta';

  @override
  String get month => 'Oy';

  @override
  String get monthJanuary => 'Yanvar';

  @override
  String get monthFebruary => 'Fevral';

  @override
  String get monthMarch => 'Mart';

  @override
  String get monthApril => 'Aprel';

  @override
  String get monthMay => 'May';

  @override
  String get monthJune => 'Iyun';

  @override
  String get monthJuly => 'Iyul';

  @override
  String get monthAugust => 'Avgust';

  @override
  String get monthSeptember => 'Sentabr';

  @override
  String get monthOctober => 'Oktabr';

  @override
  String get monthNovember => 'Noyabr';

  @override
  String get monthDecember => 'Dekabr';

  @override
  String get year => 'Yil';

  @override
  String get addExpense => 'Xarajat qo\'shish';

  @override
  String get editExpense => 'Xarajatni o\'zgartirish';

  @override
  String get expenseCategory => 'Xarajat kategoriyasi';

  @override
  String get rent => 'Ijara';

  @override
  String get salary => 'Maosh';

  @override
  String get utilities => 'Kommunal';

  @override
  String get transport => 'Transport';

  @override
  String get marketing => 'Marketing';

  @override
  String get amount => 'Summa';

  @override
  String get amountRequired => 'Summani kiriting';

  @override
  String get amountTjs => 'Summa (TJS)';

  @override
  String get description => 'Tavsif';

  @override
  String get notes => 'Qaydlar';

  @override
  String get date => 'Sana';

  @override
  String get dateNotSelected => 'Tanlanmagan';

  @override
  String get debts => 'Qarzlar';

  @override
  String get credits => 'Kreditlar';

  @override
  String get weOwe => 'Biz qarzdormiz';

  @override
  String get theyOwe => 'Bizga qarzdorlar';

  @override
  String get customerDebts => 'Mijozlar qarzlari';

  @override
  String get customerDebtsSalesTitle => 'Qarzga qilingan savdolar';

  @override
  String get customerDebtsEmptyState => 'Qarzga qilingan savdolar yo\'q';

  @override
  String get supplierDebts => 'Yetkazib beruvchilarga qarzlarimiz';

  @override
  String get noDebts => 'Faol qarzlar yo\'q';

  @override
  String get overdueLabel => 'Muddati o\'tgan';

  @override
  String get acceptDebtPayment => 'To\'lovni qabul qilish';

  @override
  String get recordPayment => 'To\'lovni qayd qilish';

  @override
  String get paymentAmount => 'To\'lov summasi';

  @override
  String get paymentMethod => 'To\'lov usuli';

  @override
  String get paymentAccepted => 'To\'lov qabul qilindi';

  @override
  String get paymentRecorded => 'To\'lov qayd qilindi';

  @override
  String get subscriptionRequestSent =>
      'Ariza yuborildi, tasdiqlanishini kuting';

  @override
  String get subscriptionRequestSentWithoutReceipt =>
      'Ariza yuborildi, lekin chek yuklanmadi. Yordam xizmatiga murojaat qiling.';

  @override
  String get paymentQueuedOfflineMessage =>
      'To\'lov telefonda saqlandi, internet paydo bo\'lganda yuboramiz';

  @override
  String paymentFormMaxAmountLine(String amount) {
    return 'Ko\'pi bilan: $amount TJS';
  }

  @override
  String get paymentHistory => 'To\'lovlar tarixi';

  @override
  String get noPaymentRecords => 'To\'lov yozuvlari yo\'q';

  @override
  String get creditsEmptyState => 'Yozuvlar yo\'q';

  @override
  String get creditsTotalReceivableLabel => 'Bizga umumiy qarz';

  @override
  String get creditsTotalPayableLabel => 'Yetkazib beruvchilarga umumiy qarz';

  @override
  String creditsPersonCountLabel(String count) {
    return '$count kishi';
  }

  @override
  String creditsLastPaymentLabel(String date) {
    return 'oxirgisi $date';
  }

  @override
  String get creditsAcceptPayment => 'To\'lovni qabul qilish';

  @override
  String get creditsMakePayment => 'To\'lov kiritish';

  @override
  String get cashPaymentPageTitle => 'Naqd to\'lov';

  @override
  String get cashPaymentAmountToPayLabel => 'To\'lanadigan summa';

  @override
  String get cashPaymentReceivedFromCustomerLabel => 'Mijozdan olindi';

  @override
  String get cashPaymentNoChangeButton => 'Qaytimsiz';

  @override
  String get cashPaymentInsufficientLabel => 'Yetarli emas';

  @override
  String get cashPaymentCompleteButton => 'Yakunlash va chekni chop etish';

  @override
  String get creditSaleTitle => 'Qarzga savdo';

  @override
  String creditSaleAmountLabel(String amount) {
    return '$amount TJS';
  }

  @override
  String get creditSaleCustomerRequiredLabel => 'Mijoz *';

  @override
  String get creditSaleDueDateLabel => 'To\'lov muddati';

  @override
  String get creditSaleNoteLabel => 'Izoh';

  @override
  String get creditSaleNoteHint => 'Izoh qo\'shing (ixtiyoriy)';

  @override
  String get creditSaleCreateCustomerButton => 'Yangi mijoz yaratish';

  @override
  String get creditSaleConfirmButton => 'Qarzga rasmiylashtirish';

  @override
  String get creditSalePaidNowLabel => 'Hozir to\'landi *';

  @override
  String get creditSaleRemainingDebtLabel => 'Qarzga qoladi';

  @override
  String get creditSaleCustomerListEmpty => 'Mijozlar ro\'yxati bo\'sh';

  @override
  String get zakat => 'Zakot';

  @override
  String get zakatCalculator => 'Zakot kalkulyatori';

  @override
  String get zakatCalculatorAssetsSection => 'DO\'KON AKTIVLARI';

  @override
  String get zakatCalculatorStockValueLabel => 'Tovar qoldiqlari';

  @override
  String get zakatCalculatorAutoFromCatalog => 'Katalogdan avtomatik';

  @override
  String get zakatCalculatorAutoBadge => 'Avto';

  @override
  String get zakatCalculatorSupplierDebtsLabel => 'Yetkazib beruvchilarga qarz';

  @override
  String get zakatCalculatorAutoFromSupplierModule => 'Moduldan avtomatik';

  @override
  String get zakatCalculatorDeductionsSection => 'CHEGIRMALAR';

  @override
  String get zakatCalculatorTaxableAmountLabel => 'Zakot olinadigan summa:';

  @override
  String get zakatCalculatorNisabLabel => 'Nisob (85g oltin):';

  @override
  String get zakatCalculatorNisabExceededBadge => 'Oshgan';

  @override
  String zakatCalculatorZakatAmountLabel(String rate) {
    return 'ZAKOT SUMMASI ($rate%):';
  }

  @override
  String get zakatCalculatorMarkPaidButton => 'To\'langan deb belgilash';

  @override
  String zakatCalculatorInfoBanner(String rate) {
    return 'Zakot — 1 qamariy yil saqlangan mol-mulkning $rate%';
  }

  @override
  String zakatCalculatorShareText(String due, String nisab, String netAssets) {
    return 'Zakot: $due TJS\nNisob: $nisab TJS\nSof aktivlar: $netAssets TJS';
  }

  @override
  String get zakatCalculatorShareButton => 'Hisob-kitobni ulashish';

  @override
  String get zakatBreakdownTitle => 'Aktivlar taqsimoti';

  @override
  String get zakatBreakdownStockLabel => 'Tovar zaxiralari';

  @override
  String get zakatBreakdownNisabLabel => 'Nisob';

  @override
  String get zakatBreakdownDueLabel => 'Zakot (2.5%)';

  @override
  String get zakatSettings => 'Zakot sozlamalari';

  @override
  String get zakatSettingsSaved => 'Zakot sozlamalari saqlandi';

  @override
  String get zakatPaymentRecorded => 'Zakot to\'lovi qayd qilindi';

  @override
  String get zakatHistory => 'To\'lovlar tarixi';

  @override
  String get zakatHistoryPageTitle => 'Zakot tarixi';

  @override
  String get zakatHistoryEmptyTitle => 'Zakot hisob-kitoblari yo\'q';

  @override
  String get zakatHistoryEmptySubtitle =>
      'Tarix shu yerda paydo bo\'lishi uchun zakotni kalkulyatorda hisoblang';

  @override
  String get zakatHistoryTotalPaidLabel => 'Jami to\'langan:';

  @override
  String zakatHistoryPaymentsCountLine(String count) {
    return '$count ta to\'lovda';
  }

  @override
  String get zakatHistoryPaymentTitle => 'Zakot to\'lovi';

  @override
  String zakatHistoryPaidOnLine(String date) {
    return 'To\'langan: $date';
  }

  @override
  String zakatHistoryTaxableLine(String amount) {
    return 'Zakot olinadigan: $amount';
  }

  @override
  String get stockValue => 'Tovarlar qiymati';

  @override
  String get receivables => 'Debitorlik qarzi';

  @override
  String get payables => 'Kreditorlik qarzi';

  @override
  String get netAssets => 'Sof aktivlar';

  @override
  String get nisabThreshold => 'Nisob chegarasi';

  @override
  String get zakatDue => 'Zakot summasi';

  @override
  String get aboveNisab => 'Nisob ustida';

  @override
  String get belowNisab => 'Nisob ostida';

  @override
  String get belowNisabNotice => 'Aktivlar nisobdan kam. Zakot majburiy emas.';

  @override
  String get nisabNotConfiguredNotice =>
      'Nisob kiritilmagan, shuning uchun zakot hisoblanmadi. Uni sozlamalarda ko\'rsating.';

  @override
  String get recordZakatPayment => 'Zakot to\'lovini qayd qilish';

  @override
  String get nisabAmount => 'Nisob summasi';

  @override
  String get zakatRate => 'Zakot stavkasi';

  @override
  String get haulStartDate => 'Havl boshlanish sanasi';

  @override
  String get includeStock => 'Tovar zahiralarini kiritish';

  @override
  String get includeCash => 'Naqd pulni kiritish';

  @override
  String get includeDebts => 'Qarzlarni kiritish';

  @override
  String get zakatSettingsMethodSection => 'HISOBLASH USULI';

  @override
  String get zakatSettingsNisabStandardLabel => 'Nisob standarti';

  @override
  String get zakatSettingsNisabGoldOption => 'Oltin bo\'yicha (85g)';

  @override
  String get zakatSettingsNisabSilverOption => 'Kumush bo\'yicha (595g)';

  @override
  String get zakatSettingsGoldPriceLabel => 'Oltin narxi (1g uchun)';

  @override
  String get requiredFieldError => 'To\'ldirish shart';

  @override
  String get requiredNumberError => 'Son kiriting';

  @override
  String get cannotBeNegativeError => 'Manfiy bo\'lishi mumkin emas';

  @override
  String get zakatSettingsCashOnHandLabel => 'Kassadagi naqd pul';

  @override
  String get zakatSettingsCashHelperText =>
      'Zakot hisoblanganda aktivlarga qo\'shiladi';

  @override
  String get zakatSettingsHaulSection => 'QAMARIY YIL (HAVL)';

  @override
  String get zakatSettingsHaulStartDateLabel => 'Havl boshlanish sanasi';

  @override
  String get zakatSettingsReminderTitle => 'Eslatma';

  @override
  String get zakatSettingsReminderSubtitle => 'Havl tugashidan 30 kun oldin';

  @override
  String get zakatSettingsAutoDataSection => 'AVTOMATIK MA\'LUMOTLAR';

  @override
  String get zakatSettingsStockValueToggleTitle => 'Do\'kon tovar qoldiqlari';

  @override
  String get zakatSettingsStockAutoSubtitle => 'Katalogdan avtomatik';

  @override
  String get zakatSettingsSupplierDebtsToggleTitle =>
      'Yetkazib beruvchilarga qarz (ayiriladi)';

  @override
  String get zakatSettingsSupplierDebtsAutoSubtitle =>
      'Yetkazib beruvchilar bo\'limidan avtomatik';

  @override
  String get savingEllipsis => 'Saqlanmoqda...';

  @override
  String get editProfile => 'Profilni tahrirlash';

  @override
  String get editProfileChangePhotoLabel => 'Rasmni o\'zgartirish';

  @override
  String get editProfileLastNameLabel => 'Familiya';

  @override
  String get editProfileSecuritySectionLabel => 'Xavfsizlik';

  @override
  String get editProfileSaveChangesButton => 'O\'zgarishlarni saqlash';

  @override
  String get recoveryEmailTitle => 'Tiklash uchun pochta';

  @override
  String get recoveryEmailSubtitle =>
      'Parolni unutsangiz, kodni shu manzilga yuboramiz.';

  @override
  String get recoveryEmailChangeAddress => 'Boshqa manzil kiritish';

  @override
  String get recoveryEmailConfirmed => 'Pochta tasdiqlandi';

  @override
  String get recoveryEmailMissing => 'Ko\'rsatilmagan';

  @override
  String recoveryEmailUnconfirmed(String email) {
    return '$email (tasdiqlanmagan)';
  }

  @override
  String get changePassword => 'Parolni o\'zgartirish';

  @override
  String get aboutApp => 'Ilova haqida';

  @override
  String get currentPassword => 'Joriy parol';

  @override
  String get newPassword => 'Yangi parol';

  @override
  String get currentPasswordRequired => 'Joriy parolni kiriting';

  @override
  String get newPasswordRequired => 'Yangi parolni kiriting';

  @override
  String get newPasswordMinLength => 'Kamida 8 ta belgi';

  @override
  String get newPasswordTooCommon =>
      'Bu parol juda mashhur. Boshqasini o\'ylab toping';

  @override
  String get newPasswordSameAsCurrent =>
      'Yangi parol joriy parol bilan bir xil';

  @override
  String get passwordChanged => 'Parol muvaffaqiyatli o\'zgartirildi';

  @override
  String get profileUpdated => 'Profil yangilandi';

  @override
  String get noExpenses => 'Hozircha xarajatlar yo\'q';

  @override
  String get expenseAdded => 'Xarajat qo\'shildi';

  @override
  String get expenseSavedOffline =>
      'Telefonda saqlandi. Internet paydo bo\'lganda yuboramiz';

  @override
  String get expenseDeleted => 'Xarajat o\'chirildi';

  @override
  String get expenseUpdated => 'Xarajat yangilandi';

  @override
  String get expenseListForPeriod => 'Davr uchun';

  @override
  String get expenseListEmptySubtitle =>
      'Moliyaviy holatni ko\'rish uchun birinchi xarajatni qo\'shing';

  @override
  String get expenseListDeleteTitle => 'Xarajat o\'chirilsinmi?';

  @override
  String get noPurchases => 'Xaridlar yo\'q';

  @override
  String get loyaltyPoints => 'Ballar';

  @override
  String get viewDebts => 'Qarzlarni ko\'rish';

  @override
  String get recentPurchases => 'Oxirgi xaridlar';

  @override
  String get call => 'Qo\'ng\'iroq';

  @override
  String get sms => 'SMS';

  @override
  String get order => 'Buyurtma';

  @override
  String get ourDebt => 'Bizning qarzimiz';

  @override
  String get suppliedProducts => 'Yetkazib berilgan mahsulotlar';

  @override
  String get noDeliveryData => 'Yetkazib berish haqida ma\'lumot yo\'q';

  @override
  String get deliveryDetailTitle => 'Yetkazib berish tafsilotlari';

  @override
  String get deliveryDetailCustomerLabel => 'Mijoz';

  @override
  String get deliveryDetailAddressLabel => 'Manzil';

  @override
  String get deliveryDetailPickedUpButton => 'Oldim';

  @override
  String get deliveryDetailDeliveredButton => 'Yetkazildi';

  @override
  String get deliveryDetailStepCreated => 'Yaratildi';

  @override
  String get deliveryDetailStepInTransit => 'Yo\'lda';

  @override
  String get deliveryDetailStepDelivered => 'Yetkazildi';

  @override
  String get deliveryListTitle => 'Yetkazib berishlar';

  @override
  String get deliveryListTabNew => 'Yangi';

  @override
  String get deliveryListTabDelivered => 'Yetkazilganlar';

  @override
  String get deliveryListEmptyState => 'Hozircha yetkazib berishlar yo\'q';

  @override
  String get deliveryListStatusNew => 'Yangi';

  @override
  String get createDeliveryTitle => 'Yangi yetkazib berish';

  @override
  String get createDeliveryAddressLabel => 'Yetkazib berish manzili';

  @override
  String get createDeliveryAddressHint => 'Manzilni kiriting';

  @override
  String get createDeliveryCourierLabel => 'Kuryer';

  @override
  String get createDeliveryNotesLabel => 'Izohlar';

  @override
  String get createDeliveryNotesHint => 'Ixtiyoriy';

  @override
  String get createDeliveryButton => 'Yetkazib berishni yaratish';

  @override
  String get loyaltySettingsTitle => 'Sodiqlik dasturi';

  @override
  String get loyaltySettingsAnalytics => 'Tahlillar';

  @override
  String get loyaltySettingsActive => 'Faol';

  @override
  String get loyaltySettingsAccrualSection => 'Ballarni hisoblash';

  @override
  String get loyaltySettingsAmountForPointsLabel => 'Har __ TJS uchun';

  @override
  String get loyaltySettingsPointsPerAmountLabel => '__ ball berish';

  @override
  String get loyaltySettingsPointValueLabel => '1 ball = __ TJS';

  @override
  String get loyaltySettingsBonusSection => 'Bonuslar';

  @override
  String get loyaltySettingsWelcomePointsLabel => 'Xush kelibsiz ballari';

  @override
  String get loyaltySettingsBirthdayDiscountLabel =>
      'Tug\'ilgan kun chegirmasi, %';

  @override
  String get loyaltySettingsBirthdayDiscountHint =>
      'Kerak bo\'lmasa, bo\'sh qoldiring';

  @override
  String get loyaltySettingsPointsExpireDaysLabel =>
      'Ballarning amal qilish muddati, kun';

  @override
  String get loyaltySettingsPointsExpireDaysHint =>
      'Bo\'sh qoldiring — ballar kuymaydi';

  @override
  String get loyaltyAnalyticsTitle => 'Ballar tahlili';

  @override
  String get loyaltyAnalyticsEarnedLabel => 'Berilgan';

  @override
  String get loyaltyAnalyticsRedeemedLabel => 'Ishlatilgan';

  @override
  String get loyaltyAnalyticsExpiredLabel => 'Kuygan';

  @override
  String get loyaltyAnalyticsSavingsLabel => 'Tejalgan';

  @override
  String loyaltyAnalyticsPointsValue(String value) {
    return '$value ball';
  }

  @override
  String loyaltyAnalyticsSavingsValue(String value) {
    return '$value TJS';
  }

  @override
  String loyaltyAnalyticsActiveParticipantsLabel(String value) {
    return 'Faol ishtirokchilar: $value';
  }

  @override
  String get loyaltyAnalyticsTopCustomersTitle => 'Eng yaxshi mijozlar';

  @override
  String get printerSettingsTitle => 'Printer sozlamalari';

  @override
  String get printerSettingsConnected => 'Ulangan';

  @override
  String get printerSettingsNotConnected => 'Ulanmagan';

  @override
  String get printerSettingsDisconnectButton => 'Uzish';

  @override
  String get printerSettingsDefaultPrinterLabel => 'Asosiy printer';

  @override
  String get printerSettingsScanButton => 'Printerlarni topish';

  @override
  String get printerSettingsScanningButton => 'Qidirish...';

  @override
  String get printerSettingsFoundDevicesTitle => 'Topilgan qurilmalar';

  @override
  String get printerSettingsNothingFound =>
      'Printerlar topilmadi. Printer va telefondagi Bluetooth\'ni yoqing va qayta urining.';

  @override
  String get printerSettingsTestPrintButton => 'Sinov chop etish';

  @override
  String get printerSettingsPrintingButton => 'Chop etilmoqda...';

  @override
  String get printerSettingsDefaultBadge => 'Asosiy';

  @override
  String get printerSettingsConnectButton => 'Ulash';

  @override
  String get printerSettingsSetDefaultButton => 'Asosiy qilish';

  @override
  String get kkmTicketHeaderLine => 'KKM/Fiskalizatsiya\n';

  @override
  String get kkmTestPrintTicketLine => 'Sinov chop etish\n';

  @override
  String get kkmFiscalNoteBody =>
      'Cheklarni ulangan KKM-printer orqali fiskalizatsiya qilish. Qurilma soliq idorasida ro\'yxatdan o\'tganiga ishonch hosil qiling.';

  @override
  String get kkmBluetoothPrinterSectionLabel => 'Bluetooth printer';

  @override
  String get kkmAutoPrintLabel => 'Savdoda avtomatik chop etish';

  @override
  String get scannerPageTitle => 'Shtrix-kodlar skaneri';

  @override
  String get scannerCameraSectionLabel => 'Kamera';

  @override
  String get scannerBackCameraLabel => 'Orqa kamera';

  @override
  String get scannerBackCameraHint => 'Skanerlash uchun tavsiya etiladi';

  @override
  String get scannerFrontCameraLabel => 'Old kamera';

  @override
  String get scannerFrontCameraHint => 'Old tomondagi kamera';

  @override
  String get scannerBehaviorSectionLabel => 'Ishlash tartibi';

  @override
  String get scannerSoundLabel => 'Skanerlashda ovoz';

  @override
  String get scannerVibrationLabel => 'Skanerlashda tebranish';

  @override
  String get scannerAutoAddToCartLabel => 'Savatga avtomatik qo\'shish';

  @override
  String get scannerFormatsSectionLabel => 'Shtrix-kod formatlari';

  @override
  String get scannerSaveSettingsButton => 'Sozlamalarni saqlash';

  @override
  String get receiptTemplatePageTitle => 'Chek shabloni';

  @override
  String get receiptTemplateSaveButton => 'Shablonni saqlash';

  @override
  String get receiptTemplatePreviewLabel => 'Oldindan ko\'rish';

  @override
  String get receiptTemplateTextSectionLabel => 'Matn';

  @override
  String get receiptTemplateHeaderFieldLabel => 'Chek sarlavhasi';

  @override
  String get receiptTemplateHeaderFieldHint => 'Do\'kon nomi yoki salomlashuv';

  @override
  String get receiptTemplateFooterFieldLabel => 'Chek pastki qismi';

  @override
  String get receiptPreviewDefaultFooter => 'Xaridingiz uchun rahmat!';

  @override
  String get receiptTemplateFontSizeLabel => 'Shrift o\'lchami';

  @override
  String get receiptTemplateFontSizeSmall => 'Kich.';

  @override
  String get receiptTemplateFontSizeMedium => 'O\'rta';

  @override
  String get receiptTemplateFontSizeLarge => 'Katta';

  @override
  String get receiptTemplatePaperWidthLabel => 'Qog\'oz kengligi';

  @override
  String get receiptTemplatePaperWidth58mm => '58 mm';

  @override
  String get receiptTemplatePaperWidth80mm => '80 mm';

  @override
  String get receiptTemplateShowOnReceiptLabel => 'Chekda ko\'rsatish';

  @override
  String get receiptTemplateDateTimeToggleLabel => 'Sana va vaqt';

  @override
  String get receiptPreviewDefaultHeader => 'Sizning do\'koningiz';

  @override
  String get receiptPreviewItemLine1 => 'Tovar 1                 50.00 TJS';

  @override
  String get receiptPreviewItemLine2 => 'Tovar 2                 30.00 TJS';

  @override
  String get receiptPreviewDiscountLine => 'Chegirma                -5.00 TJS';

  @override
  String get receiptPreviewTotalLine => 'JAMI                    75.00 TJS';

  @override
  String get receiptPreviewCashierLine => 'Kassir: Karimov A.';

  @override
  String get ecommerceSettingsTitle => 'Internet-do\'kon';

  @override
  String get ecommerceSettingsInboundUrlLabel =>
      'Kiruvchi buyurtmalar uchun URL';

  @override
  String get ecommerceSettingsApiKeyLabel => 'API kaliti';

  @override
  String get ecommerceSettingsSaveToCreateKey =>
      'Kalit yaratish uchun sozlamalarni saqlang';

  @override
  String get ecommerceSettingsKeyLabel => 'Kalit';

  @override
  String get ecommerceSettingsRegenerateKeyButton => 'Kalitni qayta yaratish';

  @override
  String get ecommerceSettingsRegenerateKeyTitle => 'Kalit qayta yaratilsinmi?';

  @override
  String get ecommerceSettingsRegenerateKeyBody =>
      'Eski kalit darhol ishlamay qoladi. Yangisini saytga kiritmaguningizcha, saytdan buyurtmalar kelmaydi.';

  @override
  String get ecommerceSettingsOutboundUrlLabel =>
      'Saytingiz vebxuki URL manzili';

  @override
  String get ecommerceSettingsIntegrationActiveLabel => 'Integratsiya faol';

  @override
  String get ecommerceSettingsProductMappingButton =>
      'Tovarlarni moslashtirish';

  @override
  String get ecommerceSettingsKeyRegenerated => 'Kalit qayta yaratildi';

  @override
  String ecommerceSettingsCopiedMessage(String label) {
    return '$label nusxalandi';
  }

  @override
  String get ecommerceMappingSearchHint => 'Tovar nomi bo\'yicha qidirish';

  @override
  String get ecommerceMappingExternalIdHint => 'Tashqi ID';

  @override
  String get telegramLinkedCustomersLabel => 'Ulangan mijozlar';

  @override
  String get telegramHowToConnectTitle => 'Mijozlarni qanday ulash mumkin';

  @override
  String telegramStep1Text(String username) {
    return 'Mijoz Telegram\'da $username botini topadi';
  }

  @override
  String get telegramStep2Text =>
      '/start tugmasini bosib, telefon raqamini kiritadi';

  @override
  String get telegramStep3Text =>
      'Bot raqamni mijozlar bazasida tekshiradi va akkauntni bog\'laydi';

  @override
  String get telegramStep4Text =>
      'Mijoz savdo va qarzlar haqida bildirishnomalar oladi';

  @override
  String get telegramSendingButton => 'Yuborilmoqda...';

  @override
  String get telegramTestMessageButton => 'Sinov xabari';

  @override
  String get languageSettingsPageTitle => 'Ilova tili';

  @override
  String get languageSettingsChooseLabel => 'Tilni tanlang';

  @override
  String get languageSettingsRestartNotice =>
      'Til qo\'llanishi uchun ilovani qayta ishga tushiring.';

  @override
  String get employees => 'Xodimlar';

  @override
  String get unknownStaffLabel => 'Xodim';

  @override
  String get addEmployee => 'Xodim qo\'shish';

  @override
  String get editEmployee => 'Xodimni tahrirlash';

  @override
  String get staffDeleteAction => 'Xodimni o\'chirish';

  @override
  String get staffDeleteTitle => 'Xodim o\'chirilsinmi?';

  @override
  String staffDeleteBody(String name) {
    return '$name endi bu do\'konda ishlay olmaydi. Oldingi savdo va smenalar hisobotlarda qoladi. Uni xuddi shu telefon raqami bilan qayta qo\'shish mumkin.';
  }

  @override
  String get employeeDetail => 'Xodim profili';

  @override
  String get staffFormNameLabel => 'Xodim ismi';

  @override
  String get staffRoleWarehouseShort => 'Ombor';

  @override
  String get staffStatusLabel => 'Holat';

  @override
  String get staffNotOnShiftStatusDetail => 'Smena yo\'q';

  @override
  String get staffStatsTabLabel => 'Statistika';

  @override
  String get staffTodaySalesLabel => 'Bugungi savdolar';

  @override
  String get staffRegistrationDateLabel => 'Ro\'yxatdan o\'tgan sana';

  @override
  String get staffListEmptyTitle => 'Hozircha xodimlar yo\'q';

  @override
  String get staffListEmptySubtitle =>
      'Smena va maoshlarni hisoblash uchun xodimlarni qo\'shing';

  @override
  String staffListTodaySalesLine(String amount) {
    return 'Bugun: $amount';
  }

  @override
  String get staffCardTodayLabel => 'bugun';

  @override
  String staffInviteInstructions(String button, String phone) {
    return 'Xodim DukonPro ilovasini ochadi, «$button» tugmasini bosadi hamda o\'z raqami $phone va shu kodni kiritadi.';
  }

  @override
  String staffInviteExpiry(String date) {
    return '$date gacha amal qiladi';
  }

  @override
  String staffInviteShareText(
    String button,
    String phone,
    String code,
    String date,
  ) {
    return 'Sizni DukonPro\'ga qo\'shishdi. Ilovani oching, «$button» tugmasini bosing va kiriting:\nraqam $phone\nkod $code\n\nKod $date gacha amal qiladi.';
  }

  @override
  String get staffInvitePending => 'Xodim hali ilovaga kirmagan';

  @override
  String get staffInviteNewButton => 'Yangi taklif kodi';

  @override
  String get staffInviteUnavailable =>
      'Kod berilmadi: xodim allaqachon kirgan yoki kodni boshqa do\'kon bergan.';

  @override
  String get role => 'Lavozim';

  @override
  String get admin => 'Administrator';

  @override
  String get adminRoleShort => 'Admin';

  @override
  String get cashier => 'Kassir';

  @override
  String get warehouse => 'Omborchi';

  @override
  String get owner => 'Egasi';

  @override
  String get allRoles => 'Barcha lavozimlar';

  @override
  String get commission => 'Komissiya';

  @override
  String get commissionPercent => 'Komissiya %';

  @override
  String get commissionPercentField => 'Komissiya (%)';

  @override
  String get baseSalary => 'Oylik maosh';

  @override
  String get baseSalaryTjs => 'Oylik maosh (TJS)';

  @override
  String get isOnShift => 'Smenada';

  @override
  String get notOnShift => 'Smenada emas';

  @override
  String get shifts => 'Smenalar';

  @override
  String get openShift => 'Smenani ochish';

  @override
  String get openShiftHeading => 'Smena boshlanishi';

  @override
  String get openShiftSubtitle =>
      'Smena boshida kassadagi naqd pul summasini kiriting';

  @override
  String get openShiftCashLabel => 'Naqd pul summasi (TJS)';

  @override
  String get closeShift => 'Smenani yopish';

  @override
  String get currentShift => 'Joriy smena';

  @override
  String get shiftHistory => 'Smenalar tarixi';

  @override
  String get openingCash => 'Boshlang\'ich kassa';

  @override
  String get closingCash => 'Yakuniy kassa';

  @override
  String get expectedCash => 'Kutilgan kassa';

  @override
  String get cashDifference => 'Farq';

  @override
  String get noActiveShift => 'Faol smena yo\'q';

  @override
  String get shiftOpened => 'Smena ochildi';

  @override
  String get shiftClosed => 'Smena yopildi';

  @override
  String get enterOpeningCash => 'Boshlang\'ich kassa summasini kiriting';

  @override
  String get shiftsCloseCashPrompt => 'Kassadagi naqd pul summasini kiriting:';

  @override
  String get shiftsCashAmountLabel => 'Naqd pul summasi';

  @override
  String get shiftsCashAmountNegative => 'Summa manfiy bo\'lishi mumkin emas';

  @override
  String get shiftsWithdrawalsLabel => 'Kassadan olindi';

  @override
  String shiftsDurationFormat(String hours, String minutes) {
    return '${hours}s ${minutes}d';
  }

  @override
  String get shiftsEmptySubtitle =>
      'To\'lovlarni qabul qilish uchun smenani oching';

  @override
  String get shiftsActiveStatus => 'Faol';

  @override
  String shiftsCashierLine(String name) {
    return 'Kassir: $name';
  }

  @override
  String get shiftsUnknownCashier => 'Ko\'rsatilmagan';

  @override
  String shiftsOpenedLine(String time, String duration) {
    return 'Ochilgan: $time  •  Ish vaqti: $duration';
  }

  @override
  String shiftsSalesLine(String count, String amount) {
    return 'Savdolar: $count  |  Summa: $amount';
  }

  @override
  String shiftsHistoryRowLine(
    String openedTime,
    String closedTime,
    String count,
    String word,
    String amount,
  ) {
    return '$openedTime–$closedTime  •  $count ta $word  •  $amount';
  }

  @override
  String get shiftsClosedStatus => 'Topshirildi';

  @override
  String get shiftsOpenStatus => 'Ochiq';

  @override
  String get shiftCardClosedStatus => 'Yopilgan';

  @override
  String shiftCardSalesCountLine(String count, String word) {
    return '$count ta $word';
  }

  @override
  String get zReport => 'Z-hisobot';

  @override
  String get salesBreakdown => 'Savdo taqsimoti';

  @override
  String get cashSales => 'Naqd savdolar';

  @override
  String get cardSales => 'Karta savdolari';

  @override
  String get debtSales => 'Qarzga savdolar';

  @override
  String get returns => 'Qaytarishlar';

  @override
  String get cashDrawer => 'Kassa qutisi';

  @override
  String get withdrawals => 'Chiqarishlar';

  @override
  String get topProductsSold => 'Eng ko\'p sotilgan tovarlar';

  @override
  String get zReportHeaderTitle => 'Z-HISOBOT';

  @override
  String get zReportSalesCount => 'Savdolar soni';

  @override
  String get zReportTotalSales => 'Jami savdolar';

  @override
  String get zReportReturnsCount => 'Qaytarishlar soni';

  @override
  String get zReportReturnsAmount => 'Qaytarishlar summasi';

  @override
  String get zReportOpeningAmount => 'Boshlang\'ich summa';

  @override
  String get zReportCashSalesLabel => 'Savdolar (naqd)';

  @override
  String get zReportCashReturnsLabel => 'Qaytarishlar (naqd)';

  @override
  String get zReportDebtCollectedLabel => 'Qarzlar to\'lovi (naqd)';

  @override
  String get zReportExpectedAmount => 'Kutilgan summa';

  @override
  String get zReportActualAmount => 'Haqiqiy summa';

  @override
  String get zReportPrintButton => 'Z-hisobotni chop etish';

  @override
  String zReportPdfSalesReturnsLine(String sales, String returns) {
    return 'Savdolar: $sales  Qaytarishlar: $returns';
  }

  @override
  String zReportPdfDebtLine(String debt) {
    return 'Qarz: $debt';
  }

  @override
  String zReportPdfTotalLine(String total) {
    return 'JAMI: $total TJS';
  }

  @override
  String get payroll => 'Maosh';

  @override
  String get calculatePayroll => 'Maoshni hisoblash';

  @override
  String get payrollPeriod => 'Maosh davri';

  @override
  String get bonus => 'Bonus';

  @override
  String get deduction => 'Ushlanma';

  @override
  String get addBonus => 'Bonus qo\'shish';

  @override
  String get addDeduction => 'Ushlanma qo\'shish';

  @override
  String get pay => 'To\'lash';

  @override
  String get payAll => 'Hammaga to\'lash';

  @override
  String get paid => 'To\'langan';

  @override
  String get unpaid => 'To\'lanmagan';

  @override
  String get shiftsWorked => 'Ishlangan smenalar';

  @override
  String get totalSales => 'Umumiy savdolar';

  @override
  String get totalAmount => 'Umumiy summa';

  @override
  String get adjustmentType => 'Turi';

  @override
  String get adjustmentAmount => 'Summa';

  @override
  String get adjustmentDescription => 'Tavsif';

  @override
  String get payrollCalculated => 'Maosh hisoblandi';

  @override
  String get payrollPaid => 'Maosh to\'landi';

  @override
  String get allPayrollsPaid => 'Barcha maoshlar to\'landi';

  @override
  String get payrollPayAllTitle => 'Hammaga to\'lash';

  @override
  String get payrollPayAllConfirmBody =>
      'Barcha xodimlarga maosh to\'lansinmi?';

  @override
  String get payrollPayAllConfirm => 'To\'lash';

  @override
  String get payrollPayOneTitle => 'Maosh to\'lansinmi?';

  @override
  String payrollPayOneBody(String name, String amount) {
    return '$name — $amount TJS';
  }

  @override
  String get payrollStaffCardPayButton => 'To\'lash';

  @override
  String get payrollDeleteAdjustmentTitle => 'Tuzatish o\'chirilsinmi?';

  @override
  String get payrollCalculateButton => 'Hisoblash';

  @override
  String get payrollCalculateEmptyTitle => 'Maosh hisob-kitobi';

  @override
  String get payrollCalculateEmptySubtitle =>
      'Xodimlar maoshini hisoblash uchun oyni tanlang va \"Hisoblash\" tugmasini bosing';

  @override
  String get payrollNoDataTitle => 'Maosh haqida ma\'lumot yo\'q';

  @override
  String get payrollNoDataSubtitle =>
      'Oyni tanlang va \"Hisoblash\" tugmasini bosing';

  @override
  String get payrollAddAdjustmentTooltip => 'Tuzatish qo\'shish';

  @override
  String get payrollNoStaffData => 'Xodimlar haqida ma\'lumot yo\'q';

  @override
  String get payrollStatusCalculated => 'Hisoblangan';

  @override
  String get payrollStatusPartiallyPaid => 'Qisman to\'langan';

  @override
  String get payrollPaidLabel => 'To\'langan';

  @override
  String get payrollAdjustmentPageTitle => 'Tuzatish';

  @override
  String get payrollAdjustmentInstructions =>
      'Tuzatish turi, summasi va tavsifini kiriting';

  @override
  String get payrollAdjustmentTypeLabel => 'Tuzatish turi';

  @override
  String get payrollAdjustmentStaffRequiredError => 'Xodimni tanlang';

  @override
  String get payrollAdjustmentEveryoneOption => 'Barcha xodimlarga';

  @override
  String get payrollDeductionTypeLabel => 'Ushlanma';

  @override
  String get payrollAdjustmentDescriptionRequiredError => 'Tavsifni kiriting';

  @override
  String get payrollAdjustmentSubmit => 'Qo\'shish';

  @override
  String get permissions => 'Ruxsatlar';

  @override
  String get viewSales => 'Savdolarni ko\'rish';

  @override
  String get createSales => 'Savdo yaratish';

  @override
  String get cancelSales => 'Savdoni bekor qilish';

  @override
  String get viewProfit => 'Foydani ko\'rish';

  @override
  String get changePrices => 'Narxlarni o\'zgartirish';

  @override
  String get manageProducts => 'Tovarlarni boshqarish';

  @override
  String get addExpenses => 'Xarajat qo\'shish';

  @override
  String get manageCustomers => 'Mijozlarni boshqarish';

  @override
  String get manageStaff => 'Xodimlarni boshqarish';

  @override
  String get viewReports => 'Hisobotlarni ko\'rish';

  @override
  String get permissionManageStaffLabel => 'Xodimlarni boshqarish';

  @override
  String get permissionManageExpensesLabel => 'Xarajatlarni boshqarish';

  @override
  String get permissionManageCustomersLabel => 'Xaridorlarni boshqarish';

  @override
  String get permissionManageSuppliersLabel =>
      'Yetkazib beruvchilarni boshqarish';

  @override
  String get permissionManageStockLabel => 'Omborni boshqarish';

  @override
  String get permissionManageDebtsLabel => 'Qarzlarni boshqarish';

  @override
  String get permissionManageSettingsLabel => 'Do\'kon sozlamalari';

  @override
  String get permissionOpenCloseShiftLabel => 'Smenani ochish/yopish';

  @override
  String get permissionApplyDiscountsLabel => 'Chegirma qo\'llash';

  @override
  String get permissionManagePayrollLabel => 'Maoshlarni boshqarish';

  @override
  String get employeeCreated => 'Xodim yaratildi';

  @override
  String get employeeAdded => 'Xodim qo\'shildi';

  @override
  String get employeeUpdated => 'Xodim yangilandi';

  @override
  String get employeeDeactivated => 'Xodim faolsizlantirildi';

  @override
  String get permissionsUpdated => 'Ruxsatlar yangilandi';

  @override
  String get noEmployees => 'Xodimlar yo\'q';

  @override
  String get noShifts => 'Smenalar yo\'q';

  @override
  String get selectMonth => 'Oyni tanlang';

  @override
  String get duration => 'Davomiylik';

  @override
  String get navHome => 'Asosiy';

  @override
  String get navProducts => 'Mahsulotlar';

  @override
  String get navPOS => 'Kassa';

  @override
  String get navFinance => 'Moliya';

  @override
  String get navMore => 'Ko\'proq';

  @override
  String get a11yShare => 'Ulashish';

  @override
  String get a11yRefresh => 'Yangilash';

  @override
  String get a11yFilter => 'Filtr';

  @override
  String get a11yFilters => 'Filtrlar';

  @override
  String get a11yDeleteProduct => 'Mahsulotni o\'chirish';

  @override
  String get a11yAddClient => 'Mijoz qo\'shish';

  @override
  String get a11yCallClient => 'Mijozga qo\'ng\'iroq qilish';

  @override
  String get a11ySelectClient => 'Mijozni tanlash';

  @override
  String get a11yEditStore => 'Do\'konni tahrirlash';

  @override
  String get a11yEditDiscount => 'Chegirmani tahrirlash';

  @override
  String get a11yDeleteDiscount => 'Chegirmani o\'chirish';

  @override
  String get discountsPageTitle => 'Chegirmalar';

  @override
  String get discountsEmptyState =>
      'Chegirmalar yo\'q. Yaratish uchun + tugmasini bosing.';

  @override
  String get discountsDeleteTitle => 'Chegirma o\'chirilsinmi?';

  @override
  String get discountsEditTitle => 'Chegirmani tahrirlash';

  @override
  String get discountsNewTitle => 'Yangi chegirma';

  @override
  String get discountsTypePercent => '% Foiz';

  @override
  String get discountsTypeFixed => 'Belgilangan summa';

  @override
  String get discountsValuePercentLabel => 'Qiymat (%)';

  @override
  String get discountsValueFixedLabel => 'Qiymat (TJS)';

  @override
  String get discountsMinOrderLabel =>
      'Buyurtmaning eng kam summasi (shart, ixtiyoriy)';

  @override
  String get discountsValueInvalidError => '0 dan katta va 100 % dan oshmasin';

  @override
  String get discountsAmountInvalidError => '0 dan katta summa kiriting';

  @override
  String get a11yEditCategory => 'Kategoriyani tahrirlash';

  @override
  String get a11yDeleteCategory => 'Kategoriyani o\'chirish';

  @override
  String get a11yOpenReports => 'Hisobotlarni ochish';

  @override
  String get a11yCalculationHistory => 'Hisob-kitoblar tarixi';

  @override
  String get a11yIncreaseQuantity => 'Miqdorni oshirish';

  @override
  String get a11yDecreaseQuantity => 'Miqdorni kamaytirish';

  @override
  String get a11yWithoutChange => 'Qaytarimsiz';

  @override
  String get a11ySelectPeriod => 'Davrni tanlang';

  @override
  String get a11yUploadPhoto => 'Rasm yuklash';

  @override
  String get a11yOpenZReport => 'Z-hisobotni ochish';

  @override
  String get a11yMarkAsRead => 'O\'qilgan deb belgilash';

  @override
  String get a11yEditProfile => 'Profilni tahrirlash';

  @override
  String a11yQuickAmount(String amount) {
    return 'Tezkor summa $amount';
  }

  @override
  String a11ySelectCurrency(String code) {
    return 'Valyutani tanlang $code';
  }

  @override
  String a11ySelectStore(String name) {
    return 'Do\'konni tanlang $name';
  }

  @override
  String a11yChooseLanguage(String language) {
    return 'Tilni tanlang $language';
  }

  @override
  String a11yOpenProduct(String name) {
    return 'Mahsulotni ochish $name';
  }

  @override
  String a11yPaymentOf(String plan) {
    return 'To\'lov $plan';
  }

  @override
  String get snackRefundSuccess => 'Qaytarish muvaffaqiyatli rasmiylashtirildi';

  @override
  String get snackSelectOrder => 'Buyurtmani tanlang';

  @override
  String get snackSelectCourier => 'Kuryerni tanlang';

  @override
  String get snackAdjustmentAdded => 'Tuzatish qo\'shildi';

  @override
  String get snackSyncStatusReset => 'Sinxronlash holati tozalandi';

  @override
  String get snackScannerSettingsSaved => 'Skaner sozlamalari saqlandi';

  @override
  String get snackSettingsSaved => 'Sozlamalar saqlandi';

  @override
  String get snackTelegramSendFailed =>
      'Yuborib bo\'lmadi. Mijoz botga bog\'lanmagan?';

  @override
  String get snackNoPhoneNumber => 'Telefon raqami ko\'rsatilmagan';

  @override
  String get snackPrintError => 'Chop etish xatosi';

  @override
  String get snackSaveError => 'Saqlash xatosi';

  @override
  String get snackLoadError => 'Yuklash xatosi';

  @override
  String get snackPrinterNotConnected =>
      'Printer ulanmagan. Sozlamalar → Printer bo\'limida sozlang.';

  @override
  String get snackIntakeSuccess => 'Kirim muvaffaqiyatli rasmiylashtirildi';

  @override
  String get snackCalculationCopied => 'Hisob-kitob nusxalandi';

  @override
  String get snackSyncCompleted => 'Sinxronizatsiya bajarildi';

  @override
  String get snackShiftClosed => 'Smena yopildi';

  @override
  String get snackShiftOpened => 'Smena ochildi';

  @override
  String get snackTestPrintDone => 'Sinov chop etildi';

  @override
  String get snackTestMessageSent => 'Sinov xabari yuborildi';

  @override
  String get snackReceiptPrinted => 'Chek chop etildi';

  @override
  String get snackReceiptSentToTelegram => 'Chek Telegram\'ga yuborildi';

  @override
  String get snackTelegramBotDisabled =>
      'Do\'kon boti ulanmagan. Uni sozlamalarda ulang';

  @override
  String get snackTelegramCustomerNotLinked =>
      'Xaridor do\'kon botiga ulanmagan';

  @override
  String snackContactAppMissing(String phone) {
    return 'Ilovani ochib bo\'lmadi. Raqam: $phone';
  }

  @override
  String get snackTemplateSaved => 'Shablon saqlandi';

  @override
  String get snackLanguageSaved =>
      'Til saqlandi. Qo\'llash uchun ilovani qayta ishga tushiring.';

  @override
  String snackCustomerSelectedForSale(String name) {
    return 'Mijoz $name sotish uchun tanlandi';
  }

  @override
  String snackStoreSelected(String name) {
    return 'Do\'kon \"$name\" tanlandi';
  }

  @override
  String snackPrintErrorDetails(String error) {
    return 'Chop etish xatosi: $error';
  }

  @override
  String snackConnectionError(String error) {
    return 'Ulanish xatosi: $error';
  }

  @override
  String snackSyncError(String error) {
    return 'Sinxronizatsiya xatosi: $error';
  }

  @override
  String snackGenericError(String error) {
    return 'Xatolik: $error';
  }

  @override
  String snackProductAddedToCart(String name) {
    return '$name savatga qo\'shildi';
  }

  @override
  String get snackActionGoToCheckout => 'Kassaga';

  @override
  String get investmentCreated => 'Investitsiya qoʻshildi';

  @override
  String get investmentUpdated => 'Investitsiya yangilandi';

  @override
  String get investmentDeleted => 'Investitsiya oʻchirildi';

  @override
  String get investmentAddPageTitle => 'Investitsiya qo\'shish';

  @override
  String get investmentEditPageTitle => 'Investitsiyani o\'zgartirish';

  @override
  String get investmentDeleteTitle => 'Investitsiya o\'chirilsinmi?';

  @override
  String get investmentStatusLabel => 'Holat';

  @override
  String get investmentInvestorNameRequiredError => 'Investor ismini kiriting';

  @override
  String get investmentStartDateLabel => 'Boshlanish sanasi';

  @override
  String get investmentEndDateLabel => 'Tugash sanasi (ixtiyoriy)';

  @override
  String get investmentInvestorNameLabel => 'Investor ismi *';

  @override
  String get investmentAmountLabel => 'Summa *';

  @override
  String get investmentReturnAmountLabel => 'Qaytarish summasi';

  @override
  String get investmentInvestorPhoneLabel => 'Investor telefoni';

  @override
  String get investments => 'Investitsiyalar';

  @override
  String get investmentEmptyState => 'Hozircha investitsiyalar yo\'q';

  @override
  String get investmentStatusActive => 'Faol';

  @override
  String get investmentStatusCompleted => 'Yakunlangan';

  @override
  String get investmentStatusCancelled => 'Bekor qilingan';

  @override
  String get currenciesPageTitle => 'Valyuta kurslari';

  @override
  String get currenciesHistoryChartTitle => '30 kunlik dinamika';

  @override
  String get currenciesNoHistoryData => '30 kunlik ma\'lumot yo\'q';

  @override
  String get currenciesConverterTitle => 'Konverter';

  @override
  String get currenciesConvertedResultLabel => 'Natija (TJS da):';

  @override
  String get nbtBankLabel => 'TMB — Tojikiston Milliy banki';

  @override
  String get currencyUsd => 'AQSH dollari';

  @override
  String get currencyRub => 'Rossiya rubli';

  @override
  String get currencyEur => 'Yevro';

  @override
  String get currencyCny => 'Xitoy yuani';
}
