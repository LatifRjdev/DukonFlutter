// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get appTitle => 'DukonPro';

  @override
  String get appTagline => 'Управление магазином';

  @override
  String get save => 'Сохранить';

  @override
  String get cancel => 'Отмена';

  @override
  String get delete => 'Удалить';

  @override
  String get actionCannotBeUndone => 'Это действие нельзя отменить.';

  @override
  String deleteConfirmBody(String name) {
    return 'Вы уверены, что хотите удалить \"$name\"?';
  }

  @override
  String get edit => 'Редактировать';

  @override
  String get modify => 'Изменить';

  @override
  String get create => 'Создать';

  @override
  String get search => 'Поиск';

  @override
  String get searchPlaceholder => 'Поиск...';

  @override
  String get back => 'Назад';

  @override
  String get next => 'Далее';

  @override
  String get done => 'Готово';

  @override
  String get share => 'Поделиться';

  @override
  String get printLabel => 'Печать';

  @override
  String get close => 'Закрыть';

  @override
  String get confirm => 'Подтвердить';

  @override
  String get allow => 'Разрешить';

  @override
  String get decline => 'Отклонить';

  @override
  String get apply => 'Применить';

  @override
  String get retry => 'Повторить';

  @override
  String get clear => 'Очистить';

  @override
  String get restore => 'Восстановить';

  @override
  String get reset => 'Сбросить';

  @override
  String get loadMore => 'Загрузить ещё';

  @override
  String get justNow => 'только что';

  @override
  String minutesAgo(String minutes) {
    return '$minutes мин назад';
  }

  @override
  String hoursAgo(String hours) {
    return '$hours ч назад';
  }

  @override
  String daysAgo(String days) {
    return '$days дн назад';
  }

  @override
  String daysAgoShort(String days) {
    return '$days д назад';
  }

  @override
  String get loading => 'Загрузка...';

  @override
  String get processing => 'Обработка...';

  @override
  String get error => 'Ошибка';

  @override
  String get errorSessionExpired => 'Сессия истекла. Войдите снова.';

  @override
  String get errorBadRequest => 'Некорректные данные';

  @override
  String get errorForbidden => 'Недостаточно прав';

  @override
  String get errorNotFound => 'Объект не найден';

  @override
  String get errorConflict => 'Конфликт — объект уже существует';

  @override
  String get errorBarcodeTaken => 'Товар с таким штрихкодом уже есть';

  @override
  String get errorSkuTaken => 'Товар с таким артикулом уже есть';

  @override
  String get errorQuantityNotWhole => 'Этот товар продаётся только целыми';

  @override
  String get errorUnitNeedsWholeStock =>
      'Единицу не сменить: остаток или минимум дробный';

  @override
  String get errorFileTooLarge => 'Файл слишком большой: можно до 5 МБ';

  @override
  String get errorTooManyRequests => 'Слишком много попыток — попробуйте позже';

  @override
  String get errorServer => 'Ошибка сервера — попробуйте позже';

  @override
  String get errorCache => 'Ошибка локального хранилища';

  @override
  String get errorUnknown => 'Не удалось выполнить операцию';

  @override
  String get success => 'Успешно';

  @override
  String get saved => 'Сохранено';

  @override
  String get noCustomer => 'Без клиента';

  @override
  String get noData => 'Нет данных';

  @override
  String get noResults => 'Ничего не найдено';

  @override
  String get emptyList => 'Список пуст';

  @override
  String get noCustomers => 'Нет клиентов';

  @override
  String get product => 'Товар';

  @override
  String get productNotFound => 'Товар не найден';

  @override
  String get storeNotSelectedError => 'Магазин не выбран';

  @override
  String get difference => 'Разница';

  @override
  String get all => 'Все';

  @override
  String get login => 'Войти';

  @override
  String get register => 'Зарегистрироваться';

  @override
  String get logout => 'Выйти';

  @override
  String get phone => 'Номер телефона';

  @override
  String get phoneLabel => 'Телефон';

  @override
  String get password => 'Пароль';

  @override
  String get wrongPassword => 'Неверный пароль';

  @override
  String get wrongCredentials => 'Неверный номер телефона или пароль';

  @override
  String get accountBlocked => 'Аккаунт заблокирован. Обратитесь в поддержку.';

  @override
  String get name => 'Имя';

  @override
  String get email => 'Электронная почта';

  @override
  String get emailInvalid => 'Проверьте адрес почты';

  @override
  String get forgotPassword => 'Забыли пароль?';

  @override
  String get forgotPasswordSubtitle =>
      'Введите номер телефона, привязанный к вашему аккаунту. Мы отправим код подтверждения.';

  @override
  String get forgotPasswordSendCodeButton => 'Отправить код';

  @override
  String get forgotPasswordBackToLogin => 'Вернуться к входу';

  @override
  String get forgotPasswordNoEmail =>
      'К аккаунту не привязана почта, поэтому код отправить некуда. Обратитесь в поддержку.';

  @override
  String get createPassword => 'Создайте пароль';

  @override
  String get createPasswordSubtitle =>
      'Создайте новый пароль для вашего аккаунта';

  @override
  String get createPasswordSaveButton => 'Сохранить пароль';

  @override
  String get enterOtp => 'Введите код подтверждения';

  @override
  String get otpSent => 'Код отправлен на ваш номер';

  @override
  String get wrongCode => 'Неверный код, или срок его действия истёк';

  @override
  String get otpPageTitle => 'Подтверждение';

  @override
  String otpInstructions(String destination) {
    return 'Введите 6-значный код, отправленный на\n$destination';
  }

  @override
  String get otpResendButton => 'Отправить код повторно';

  @override
  String otpResendCountdown(String seconds) {
    return 'Повторная отправка через $seconds сек.';
  }

  @override
  String get phoneHint => '+992XXXXXXXXX';

  @override
  String get loginWelcome => 'Добро пожаловать!';

  @override
  String get registerWelcome => 'Создайте аккаунт';

  @override
  String get confirmPassword => 'Подтвердите пароль';

  @override
  String get noAccount => 'Нет аккаунта?';

  @override
  String get hasAccount => 'Уже есть аккаунт?';

  @override
  String get registerTitle => 'Регистрация';

  @override
  String get registerSubtitle => 'Создайте аккаунт для управления магазином';

  @override
  String get registerEmailLabel => 'Электронная почта (необязательно)';

  @override
  String get registerEmailHelper => 'Поможет восстановить пароль';

  @override
  String get registerPhoneTaken =>
      'Этот номер уже зарегистрирован. Если вас добавил магазин, войдите по коду приглашения.';

  @override
  String get registerPasswordSameAsContact =>
      'Пароль не должен совпадать с телефоном или почтой';

  @override
  String get inviteCode => 'Код приглашения';

  @override
  String get acceptInviteTitle => 'Войти по коду приглашения';

  @override
  String get acceptInviteSubtitle =>
      'Введите номер, на который вас добавил магазин, и код, который вам там дали. Пароль придумайте сами.';

  @override
  String get acceptInviteWrongCode =>
      'Код неверный или больше не действует. Попросите в магазине новый.';

  @override
  String get onboardingTitle1 => 'Управляйте магазином';

  @override
  String get onboardingTitle2 => 'Быстрые продажи';

  @override
  String get onboardingTitle3 => 'Учёт товаров';

  @override
  String get onboardingTitle4 => 'Аналитика';

  @override
  String get onboardingDesc1 =>
      'Полный контроль над вашим бизнесом в одном приложении';

  @override
  String get onboardingDesc2 =>
      'Оформляйте продажи за секунды с удобной кассой';

  @override
  String get onboardingDesc3 => 'Отслеживайте остатки, приход и расход товаров';

  @override
  String get onboardingDesc4 =>
      'Подробные отчёты о выручке, прибыли и продажах';

  @override
  String get onboardingSalesDesc =>
      'Проводите продажи за секунды через удобный POS-интерфейс';

  @override
  String get onboardingInventoryDesc =>
      'Полный контроль склада: приход, расход, остатки в реальном времени';

  @override
  String get onboardingAnalyticsDesc =>
      'Выручка, прибыль и статистика продаж на одном экране';

  @override
  String get onboardingOfflineTitle => 'Работает офлайн';

  @override
  String get onboardingOfflineDesc =>
      'Продавайте без интернета — данные синхронизируются автоматически';

  @override
  String get skip => 'Пропустить';

  @override
  String get getStarted => 'Начать';

  @override
  String get createStore => 'Создать магазин';

  @override
  String get storeName => 'Название магазина';

  @override
  String get createStoreNameRequiredError => 'Введите название';

  @override
  String get storeCategory => 'Тип магазина';

  @override
  String get storeAddress => 'Адрес магазина';

  @override
  String get createStoreAddressLabel => 'Адрес (необязательно)';

  @override
  String get createStorePhoneLabel => 'Телефон магазина (необязательно)';

  @override
  String get grocery => 'Продукты';

  @override
  String get clothing => 'Одежда';

  @override
  String get electronics => 'Электроника';

  @override
  String get hardware => 'Стройматериалы';

  @override
  String get pharmacy => 'Аптека';

  @override
  String get other => 'Другое';

  @override
  String get currency => 'Валюта';

  @override
  String get myStoresEditTitle => 'Редактировать магазин';

  @override
  String get myStoresAddTitle => 'Добавить магазин';

  @override
  String get myStoresNameLabel => 'Название *';

  @override
  String get myStoresCategoryLabel => 'Категория *';

  @override
  String get myStoresEmptyState => 'Нет магазинов';

  @override
  String get myStoresActiveStatus => 'Активный';

  @override
  String get myStoresDeleteAction => 'Удалить магазин';

  @override
  String get myStoresDeleteTitle => 'Удалить магазин?';

  @override
  String myStoresDeleteBody(String name) {
    return 'Магазин «$name» пропадёт у вас и у сотрудников вместе с товарами, продажами и отчётами. Вернуть его в приложении нельзя.';
  }

  @override
  String get products => 'Товары';

  @override
  String get addProduct => 'Добавить товар';

  @override
  String get editProduct => 'Редактировать товар';

  @override
  String get newProductTitle => 'Новый товар';

  @override
  String get addProductStepBasic => 'Основное';

  @override
  String get addProductStepPrices => 'Цены';

  @override
  String get addProductStepStock => 'Склад';

  @override
  String get addProductNameRequiredLabel => 'Название товара *';

  @override
  String get addProductSkuLabel => 'Артикул (SKU)';

  @override
  String get addProductImageSizeHint => 'JPG, PNG до 5MB';

  @override
  String get addProductInitialQuantityLabel => 'Начальное количество *';

  @override
  String get addProductQuantityRequiredError => 'Введите количество';

  @override
  String get addProductMinStockLabel => 'Минимальный остаток';

  @override
  String get addProductPhotoSectionLabel => 'Фото товара';

  @override
  String get addProductTapToUploadHint => 'Нажмите для загрузки';

  @override
  String get addProductSavedSyncingMessage =>
      'Товар сохранён. Синхронизация в фоне.';

  @override
  String get addProductSavedMessage => 'Товар сохранён';

  @override
  String get addProductSavedWithoutPhotoMessage =>
      'Товар сохранён, но без фото: оно загружается только через интернет. Добавьте его позже';

  @override
  String get addPhotoLabel => 'Добавить фото';

  @override
  String get productName => 'Название товара';

  @override
  String get productCountOne => 'товар';

  @override
  String get productCountFew => 'товара';

  @override
  String get productCountMany => 'товаров';

  @override
  String get saleCountOne => 'продажа';

  @override
  String get saleCountFew => 'продажи';

  @override
  String get saleCountMany => 'продаж';

  @override
  String get itemName => 'Название';

  @override
  String get barcode => 'Штрихкод';

  @override
  String get barcodeScannerTitle => 'Сканер штрихкода';

  @override
  String get barcodeScannerHint => 'Наведите камеру на штрихкод';

  @override
  String get costPrice => 'Цена закупки';

  @override
  String get sellPrice => 'Цена продажи';

  @override
  String get price => 'Цена';

  @override
  String get wholesalePrice => 'Оптовая цена';

  @override
  String get costPriceRequiredLabel => 'Себестоимость *';

  @override
  String get sellPriceRequiredLabel => 'Цена продажи *';

  @override
  String get costPriceRequiredError => 'Введите себестоимость';

  @override
  String get sellPriceRequiredError => 'Введите цену продажи';

  @override
  String get invalidFormatError => 'Неверный формат';

  @override
  String get wholeNumberOnlyError => 'Только целое число';

  @override
  String quantityByPrice(String quantity, String price) {
    return '$quantity × $price';
  }

  @override
  String get quantityDecimalsError => 'Не больше трёх знаков после запятой';

  @override
  String quantityMaxError(String value) {
    return 'Не больше $value';
  }

  @override
  String get enterName => 'Введите имя';

  @override
  String get enterQuantityHint => 'Введите количество';

  @override
  String get enterCostPriceHint => 'Введите себестоимость';

  @override
  String get phoneRequired => 'Введите номер телефона';

  @override
  String get passwordMinLength => 'Минимум 6 символов';

  @override
  String get passwordsDoNotMatch => 'Пароли не совпадают';

  @override
  String get invalidAmount => 'Некорректная сумма';

  @override
  String get amountMustBePositive => 'Сумма должна быть больше 0';

  @override
  String amountExceedsMax(String maxAmount) {
    return 'Сумма не может превышать $maxAmount';
  }

  @override
  String get invalidValue => 'Некорректное значение';

  @override
  String get percentRangeError => 'От 0 до 100';

  @override
  String get percentRangeErrorFrom1 => 'От 1 до 100';

  @override
  String get quantity => 'Количество';

  @override
  String get quantityShort => 'Кол-во';

  @override
  String get category => 'Категория';

  @override
  String get categories => 'Категории';

  @override
  String get categoriesEditTitle => 'Редактировать категорию';

  @override
  String get categoriesNewTitle => 'Новая категория';

  @override
  String get categoriesDeleteTitle => 'Удалить категорию?';

  @override
  String get categoriesEmptyTitle => 'Нет категорий';

  @override
  String get categoriesEmptySubtitle =>
      'Создайте первую категорию для ваших товаров';

  @override
  String get categoriesEmptyButton => 'Создать категорию';

  @override
  String get allCategories => 'Все категории';

  @override
  String get uncategorized => 'Без категории';

  @override
  String get unit => 'Единица измерения';

  @override
  String get pcs => 'шт';

  @override
  String get kg => 'кг';

  @override
  String get liter => 'л';

  @override
  String get meter => 'м';

  @override
  String get pack => 'уп';

  @override
  String get box => 'кор';

  @override
  String get unitPiece => 'Штука';

  @override
  String get unitKilogram => 'Килограмм';

  @override
  String get unitLiter => 'Литр';

  @override
  String get unitMeter => 'Метр';

  @override
  String get unitBox => 'Коробка';

  @override
  String get unitPack => 'Упаковка';

  @override
  String get inStock => 'В наличии';

  @override
  String get outOfStock => 'Нет в наличии';

  @override
  String get lowStock => 'Мало на складе';

  @override
  String get importProducts => 'Импорт товаров';

  @override
  String get importProductsSubtitle =>
      'Загрузите список товаров из файла Excel (.xlsx).\nСкачайте шаблон для правильного формата.';

  @override
  String get importProductsSelectFile => 'Выбрать файл';

  @override
  String get importProductsDownloadTemplate => 'Скачать шаблон';

  @override
  String importProductsFoundCount(String count) {
    return '$count товаров найдено';
  }

  @override
  String importProductsErrorsBadge(String count) {
    return '$count ошибок';
  }

  @override
  String importProductsRowError(String row, String message) {
    return 'Строка $row: $message';
  }

  @override
  String importProductsConfirmButton(String count) {
    return 'Импортировать $count товаров';
  }

  @override
  String get importProductsCompleted => 'Импорт завершён';

  @override
  String importProductsCreatedCount(String count) {
    return 'Создано: $count';
  }

  @override
  String importProductsSkippedCount(String count) {
    return 'Пропущено: $count';
  }

  @override
  String importProductsErrorsSummary(String count) {
    return 'Ошибки: $count';
  }

  @override
  String importProductsMoreErrorsCount(String count) {
    return '...и ещё $count';
  }

  @override
  String get importProductsNotExcelError =>
      'Не удалось открыть файл. Сохраните таблицу в формате Excel (.xlsx) и загрузите её снова';

  @override
  String get importProductsEmptyError =>
      'В файле нет товаров. Заполните шаблон и загрузите его снова';

  @override
  String get importProductsTooMuchError =>
      'В файле слишком много данных. Оставьте только список товаров, до 1000 строк';

  @override
  String get importProductsTooComplexError =>
      'Таблицу не удалось прочитать из-за сложного оформления. Скопируйте товары в наш шаблон и загрузите его';

  @override
  String get importProductsTemplateSaved =>
      'Шаблон скачан, но на телефоне нет программы для таблиц. Перешлите файл туда, где есть Excel';

  @override
  String get scanBarcode => 'Сканировать штрихкод';

  @override
  String get step1BasicInfo => 'Основная информация';

  @override
  String get step2PriceStock => 'Цена и остатки';

  @override
  String get step3Additional => 'Дополнительно';

  @override
  String get sku => 'Артикул';

  @override
  String get noProducts => 'Нет товаров';

  @override
  String get noProductsFound => 'Товары не найдены';

  @override
  String get emptyProductsTitle => 'Добавьте свой первый товар';

  @override
  String get emptyProductsSubtitle =>
      'Начните добавлять товары в ваш магазин, чтобы управлять продажами и складом';

  @override
  String get importFromExcel => 'Импорт из Excel';

  @override
  String get productSearchHint => 'Поиск товара';

  @override
  String get productFilterLowStock => 'Заканчивается';

  @override
  String get productFilterAttention => 'Требует внимания';

  @override
  String get productsEmptyFilteredTitle => 'Нет товаров по фильтру';

  @override
  String get productsEmptyAddSubtitle => 'Добавьте первый товар в каталог';

  @override
  String get productsEmptyFilteredSubtitle =>
      'Попробуйте изменить фильтр или поисковый запрос';

  @override
  String productSkuLine(String sku) {
    return 'Арт: $sku';
  }

  @override
  String productStockQuantityLine(String value) {
    return 'На складе: $value';
  }

  @override
  String get productStatusActive => 'Активен';

  @override
  String get productStatusInactive => 'Неактивен';

  @override
  String get productDetailUnitLabel => 'Единица';

  @override
  String productDetailCurrentStockLine(String qty, String unit) {
    return 'Текущий остаток: $qty $unit';
  }

  @override
  String productDetailMinStockLine(String qty, String unit) {
    return 'Минимальный: $qty $unit';
  }

  @override
  String get productDetailBarcodeLabel => 'Штрих-код';

  @override
  String get productDetailStockAvailabilityTitle => 'Наличие на складе';

  @override
  String get productDetailInfoSectionTitle => 'Информация';

  @override
  String get productDetailSellButton => 'Продать';

  @override
  String get productDetailDeleteConfirmTitle => 'Удалить товар?';

  @override
  String get productDetailMovementHistoryLoadError =>
      'Не удалось загрузить историю движений';

  @override
  String get productDetailMovementHistoryTitle => 'История движений';

  @override
  String get productDetailNoMovements => 'Нет движений';

  @override
  String get productDetailBatchNoDataMessage =>
      'Нет данных о последней закупке — оформите приход, чтобы видеть окупаемость партии.';

  @override
  String get productDetailBatchPayabilityTitle => 'Окупаемость партии';

  @override
  String get productDetailBatchCostLabel => 'Себестоимость партии';

  @override
  String get productDetailBatchRevenueLabel => 'Выручка от партии';

  @override
  String get productDetailBatchProfitEarnedLabel => 'Прибыль заработана';

  @override
  String get productDetailBatchTimeToPaybackLabel => 'До окупаемости партии';

  @override
  String get productDetailBatchPaidOffLabel => 'Партия окупилась';

  @override
  String get productDetailStockRemainingLabel => 'Остаток';

  @override
  String productDetailStockRemainingValue(String qty, String value) {
    return '$qty на $value';
  }

  @override
  String productDetailBatchPaybackPercentLine(String percent) {
    return '$percent% окупаемости';
  }

  @override
  String get pos => 'Касса';

  @override
  String get checkout => 'Оформить продажу';

  @override
  String get cart => 'Корзина';

  @override
  String get emptyCart => 'Корзина пуста';

  @override
  String get subtotal => 'Подытог';

  @override
  String get discount => 'Скидка';

  @override
  String get total => 'Итого';

  @override
  String get totalCaps => 'ИТОГО';

  @override
  String totalTjsLine(String amount) {
    return 'Итого: $amount TJS';
  }

  @override
  String get cash => 'Наличные';

  @override
  String get card => 'Карта';

  @override
  String get cardPaymentConfirmTitle => 'Оплата картой?';

  @override
  String cardPaymentConfirmMessage(String total) {
    return 'Сумма к оплате: $total';
  }

  @override
  String get debt => 'В долг';

  @override
  String get mixed => 'Смешанная оплата';

  @override
  String get paymentMixedShort => 'Смешанная';

  @override
  String get posCheckoutSearchHint => 'Поиск по названию';

  @override
  String get posCheckoutEmptyCartSubtitle =>
      'Найдите товар через поиск или выберите из списка выше';

  @override
  String posCheckoutCartHeader(String count, String word) {
    return 'Корзина ($count $word)';
  }

  @override
  String posCheckoutCta(String total) {
    return 'Оформить продажу — $total';
  }

  @override
  String posCheckoutBirthdayDiscountLabel(String percent) {
    return 'День рождения (-$percent%)';
  }

  @override
  String posCheckoutPointsRedeemPreview(String points, String value) {
    return '$points баллов = -$value TJS';
  }

  @override
  String posCheckoutPointsAvailableInline(String points) {
    return '$points баллов доступно';
  }

  @override
  String get posCheckoutRedeemPointsTitle => 'Списать баллы';

  @override
  String posCheckoutPointsAvailableLabel(String points) {
    return 'Доступно: $points баллов';
  }

  @override
  String posCheckoutDiscountPreview(String amount) {
    return 'Скидка: -$amount TJS';
  }

  @override
  String get posCheckoutDiscountTooBig =>
      'Скидка не может быть больше суммы чека';

  @override
  String get posCheckoutFreeSaleTitle => 'Отдать бесплатно?';

  @override
  String get posCheckoutFreeSaleBody =>
      'Скидка равна сумме чека: покупатель ничего не заплатит.';

  @override
  String get posCheckoutDiscountPercentHint => 'Процент';

  @override
  String get posCheckoutDiscountAmountHint => 'Сумма';

  @override
  String posCheckoutStoreDiscountLine(String name, String value) {
    return '$name: $value';
  }

  @override
  String get posCheckoutStoreDiscountsFailed =>
      'Скидки магазина не загрузились';

  @override
  String get transfer => 'Перевод';

  @override
  String get paidAmount => 'Оплачено';

  @override
  String get change => 'Сдача';

  @override
  String get debtAmount => 'Сумма долга';

  @override
  String get addToCart => 'В корзину';

  @override
  String get removeFromCart => 'Убрать из корзины';

  @override
  String get clearCart => 'Очистить корзину';

  @override
  String get cartMaxStockReached => 'Больше нет в наличии';

  @override
  String get cartRestoreDialogTitle => 'Восстановить корзину?';

  @override
  String cartRestoreDialogMessage(String time, String count) {
    return 'Найдена сохранённая корзина ($time, $count товаров).';
  }

  @override
  String get saleSuccess => 'Продажа оформлена';

  @override
  String get saleSuccessTitle => 'Продажа оформлена!';

  @override
  String saleSuccessChangeLine(String amount) {
    return 'Сдача: $amount';
  }

  @override
  String get saleSuccessSendToTelegramButton => 'Отправить в Telegram';

  @override
  String saleSuccessReceiptShareTextWhatsapp(String receiptNo, String total) {
    return 'Чек #$receiptNo\nИтого: $total TJS';
  }

  @override
  String saleSuccessReceiptShareTextSms(String receiptNo, String total) {
    return 'Чек #$receiptNo, Итого: $total TJS';
  }

  @override
  String get receiptNo => 'Чек №';

  @override
  String get receiptQtyAbbrev => 'Кол.';

  @override
  String get receiptQtyAbbrevShort => 'Кол';

  @override
  String receiptPointsEarnedLine(String points) {
    return 'Начислено баллов: +$points';
  }

  @override
  String receiptPointsBalanceLine(String points) {
    return 'Ваш баланс: $points баллов';
  }

  @override
  String get printReceipt => 'Печать чека';

  @override
  String get printReceiptButton => 'Печатать чек';

  @override
  String get shareReceipt => 'Отправить чек';

  @override
  String get newSale => 'Новая продажа';

  @override
  String get payment => 'Оплата';

  @override
  String get receipt => 'Чек';

  @override
  String get sales => 'Продажи';

  @override
  String get salesHistory => 'История продаж';

  @override
  String get salesFilterSheetTitle => 'Фильтры';

  @override
  String get salesFilterReset => 'Сбросить';

  @override
  String get salesFilterCustomDates => 'Выбрать даты';

  @override
  String get salesFilterPaymentTypeSectionLabel => 'Тип оплаты';

  @override
  String get debtLabel => 'Долг';

  @override
  String get salesFilterStatusSectionLabel => 'Статус';

  @override
  String get salesFilterStatusCompleted => 'Выполнен';

  @override
  String get salesFilterStatusCancelled => 'Отменён';

  @override
  String get salesHistoryCustomDateChip => 'Выбрать';

  @override
  String get salesHistoryEmptySubtitle =>
      'История продаж появится здесь после первой транзакции';

  @override
  String salesHistoryStatsLine(String count, String word, String amount) {
    return '$count $word  |  $amount';
  }

  @override
  String salesHistorySkippedRowsLine(String count, String word) {
    return '$count $word пропущено';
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
  String get recordsCountOne => 'запись';

  @override
  String get recordsCountFew => 'записи';

  @override
  String get recordsCountMany => 'записей';

  @override
  String get todaySales => 'Продажи за сегодня';

  @override
  String get transactionDetail => 'Детали операции';

  @override
  String get transactionDetailRefundedLabel => 'Возвращено';

  @override
  String get transactionDetailStatusReturned => 'Возвращён';

  @override
  String get transactionDetailInfoSectionTitle => 'Информация';

  @override
  String get transactionDetailNoItemsData => 'Нет данных о товарах';

  @override
  String get transactionDetailStatusPaid => 'Оплачен';

  @override
  String transactionDetailReceiptTitle(String receiptNo) {
    return 'Чек $receiptNo';
  }

  @override
  String get transactionDetailRetailCustomerFallback => 'Розничный';

  @override
  String get refund => 'Возврат';

  @override
  String get refundConfirmTitle => 'Подтвердить возврат?';

  @override
  String refundConfirmBody(String amount, String count) {
    return 'Сумма возврата: $amount\nВыбрано позиций: $count';
  }

  @override
  String get refundInstructionBanner => 'Выберите товары для возврата';

  @override
  String get refundSelectAll => 'Выбрать все';

  @override
  String get refundDeselectAll => 'Снять все';

  @override
  String get refundReasonLabel => 'Причина возврата';

  @override
  String get refundReasonHint => 'Укажите причину возврата';

  @override
  String get refundTotalLabel => 'Сумма возврата:';

  @override
  String get refundSubmitButton => 'Оформить возврат';

  @override
  String get completed => 'Завершена';

  @override
  String get returned => 'Возвращена';

  @override
  String get partiallyReturned => 'Частичный возврат';

  @override
  String get cancelled => 'Отменена';

  @override
  String get noSales => 'Нет продаж';

  @override
  String get noSalesYet => 'Пока нет продаж';

  @override
  String get emptySalesSubtitle =>
      'Совершите первую продажу через кассу, и она появится здесь';

  @override
  String get emptySalesGoToCheckout => 'Перейти к кассе';

  @override
  String get stockIntake => 'Приход товара';

  @override
  String get stockIntakeSearchHint => 'Найти товар для прихода';

  @override
  String get stockIntakeEmptyState => 'Найдите товар для оформления прихода';

  @override
  String stockIntakeRemainingLine(String quantity, String unit) {
    return 'Остаток: $quantity $unit';
  }

  @override
  String stockIntakePriceLine(String price) {
    return 'Цена: $price';
  }

  @override
  String get stockIntakeCostPerUnitLabel => 'Себестоимость (за единицу)';

  @override
  String get stockIntakeTotalCostLabel => 'Итоговая стоимость';

  @override
  String get stockMovement => 'Движение товара';

  @override
  String get purchase => 'Закупка';

  @override
  String get sale => 'Продажа';

  @override
  String get returnType => 'Возврат';

  @override
  String get adjustment => 'Корректировка';

  @override
  String get writeOff => 'Списание';

  @override
  String get intakeType => 'Приход';

  @override
  String get movementSale => 'Продано';

  @override
  String get movementReturn => 'Возврат от покупателя';

  @override
  String get movementTransfer => 'Перемещение';

  @override
  String get supplier => 'Поставщик';

  @override
  String get selectSupplier => 'Выберите поставщика';

  @override
  String get dashboard => 'Главная';

  @override
  String get todayRevenue => 'Выручка за сегодня';

  @override
  String get todayProfit => 'Прибыль за сегодня';

  @override
  String get totalProducts => 'Всего товаров';

  @override
  String get monthlySales => 'Продажи за месяц';

  @override
  String get quickActions => 'Быстрые действия';

  @override
  String get profit => 'Прибыль';

  @override
  String get margin => 'Маржа';

  @override
  String get costOfGoods => 'Себестоимость';

  @override
  String get more => 'Ещё';

  @override
  String get moreSalesFinanceTitle => 'Продажи и Финансы';

  @override
  String get moreStaffTitle => 'Персонал';

  @override
  String get moreRolesAndPermissions => 'Роли и права';

  @override
  String get moreCounterpartiesTitle => 'Контрагенты';

  @override
  String get moreClients => 'Клиенты';

  @override
  String get moreStoreTitle => 'Магазин';

  @override
  String get moreMyStores => 'Мои магазины';

  @override
  String get offline => 'Нет подключения к интернету. Работаем офлайн.';

  @override
  String get offlineBannerNoConnection => 'Нет подключения к интернету';

  @override
  String offlineBannerQueuedMessage(String count) {
    return 'Офлайн режим · $count в очереди';
  }

  @override
  String get offlineBannerSyncing => 'Синхронизация...';

  @override
  String offlineBannerSyncErrorMessage(String count) {
    return 'Ошибка синхронизации · $count не отправлено';
  }

  @override
  String offlineBannerPendingMessage(String count) {
    return '$count операций ожидают синхронизации';
  }

  @override
  String get offlineBannerShowFailed => 'Посмотреть';

  @override
  String get offlineResetSyncStatusButton => 'Сбросить статус синхронизации';

  @override
  String get offlineResetSyncStatusTitle => 'Сбросить статус синхронизации?';

  @override
  String get offlineResetSyncStatusBody =>
      'Отметка времени последней синхронизации будет сброшена на этом устройстве. Локальные данные не удаляются.';

  @override
  String get offlineResetSyncStatusConfirm => 'Сбросить';

  @override
  String get offlineSyncErrorPartialDetail =>
      'не удалось синхронизировать часть операций';

  @override
  String get offlineAllSynced => 'Всё синхронизировано';

  @override
  String offlinePendingOpsCount(String count) {
    return '$count операций в очереди';
  }

  @override
  String offlineLastSyncLabel(String date) {
    return 'Последняя синхронизация: $date';
  }

  @override
  String get offlineNeverSynced => 'Синхронизация ещё не выполнялась';

  @override
  String get offlineSyncingButton => 'Синхронизация...';

  @override
  String get offlineSyncNowButton => 'Синхронизировать сейчас';

  @override
  String get offlineAutoSyncLabel => 'Авто-синхронизация';

  @override
  String get offlineAutoSyncDescription =>
      'Синхронизировать при подключении к сети';

  @override
  String get offlineInfoBody =>
      'В офлайн-режиме все операции сохраняются локально и автоматически синхронизируются при восстановлении подключения к интернету.';

  @override
  String get offlineDataSectionLabel => 'Данные';

  @override
  String offlineFailedOpsCount(String count) {
    return 'Не отправлено: $count';
  }

  @override
  String get offlineFailedTitle => 'Сервер не принял';

  @override
  String get offlineFailedBody =>
      'Эти операции есть только на этом телефоне. Исправьте причину и отправьте их ещё раз.';

  @override
  String get offlineFailedRetryButton => 'Отправить ещё раз';

  @override
  String get offlineFailedDiscardTitle => 'Удалить операцию?';

  @override
  String offlineFailedDiscardBody(String operation) {
    return '«$operation» пропадёт с этого телефона, а на сервере её нет. Вернуть её будет нельзя.';
  }

  @override
  String offlineFailedReasonWhole(String product) {
    return '«$product» продаётся только целыми';
  }

  @override
  String offlineFailedReasonStock(String product, String available) {
    return 'Не хватает товара «$product», на складе $available';
  }

  @override
  String offlineFailedReasonStockGone(String product) {
    return 'Товар «$product» уже продан на другой кассе';
  }

  @override
  String get offlineOperationShift => 'Открытие смены';

  @override
  String get offlineOperationStock => 'Движение товара';

  @override
  String get offlineOperationDebtPayment => 'Оплата долга';

  @override
  String get offlineOperationSupplierPayment => 'Оплата поставщику';

  @override
  String get dashboardGreeting => 'Салом 👋';

  @override
  String get dashboardStoreFallback => 'Магазин';

  @override
  String get dashboardSelectStoreTitle => 'Выберите магазин';

  @override
  String get dashboardOperationsTitle => 'Операции';

  @override
  String get dashboardStockTitle => 'Остатки на складе';

  @override
  String dashboardStockSubtitle(String count, String word) {
    return '$count $word';
  }

  @override
  String dashboardStockSubtitleLow(String count, String word, String lowCount) {
    return '$count $word · $lowCount мало';
  }

  @override
  String get dashboardCustomerOwedTitle => 'Вам должны';

  @override
  String get dashboardCustomerOwedSubtitle => 'Долги клиентов по продажам';

  @override
  String get dashboardSupplierOwedTitle => 'Вы должны';

  @override
  String get dashboardSupplierOwedSubtitle => 'Долги поставщикам';

  @override
  String get dashboardInventorySubtitle => 'Проверить фактические остатки';

  @override
  String get dashboardRecentSalesTitle => 'Последние продажи';

  @override
  String get dashboardAllSalesLink => 'Все продажи >';

  @override
  String get dashboardRevenueToday => 'Выручка сегодня';

  @override
  String get dashboardRevenueWeek => 'Выручка за неделю';

  @override
  String get dashboardRevenueMonth => 'Выручка за месяц';

  @override
  String get dashboardRevenuePeriod => 'Выручка за период';

  @override
  String dashboardSalesCountLabel(String count, String word) {
    return '$count $word';
  }

  @override
  String dashboardAvgCheckLabel(String value) {
    return 'Средний чек $value';
  }

  @override
  String dashboardSaleReceiptLabel(String receiptNo) {
    return 'Чек #$receiptNo';
  }

  @override
  String get inventoryTitle => 'Инвентаризация';

  @override
  String get inventoryCountIntro =>
      'Запустите инвентаризацию, чтобы сверить фактические остатки товаров с ожидаемыми.';

  @override
  String get inventoryCountStart => 'Начать инвентаризацию';

  @override
  String get inventoryCountingTitle => 'Подсчёт';

  @override
  String get inventoryCountEditHint =>
      'Нажмите на число и введите, сколько на полке. Товары без отметки не изменятся.';

  @override
  String get inventoryCountNothingCounted =>
      'Посчитайте хотя бы один товар: нажмите на число и введите, сколько на полке.';

  @override
  String inventoryExpectedLine(String expected) {
    return 'Ожидается: $expected';
  }

  @override
  String get inventoryResultsTitle => 'Результаты';

  @override
  String get inventoryExpectedColumn => 'Ожидалось';

  @override
  String get inventoryActualColumn => 'Факт';

  @override
  String get inventoryCountCompleted => 'Инвентаризация завершена';

  @override
  String get inventoryCountUpdated => 'Остатки товаров успешно обновлены.';

  @override
  String get customers => 'Покупатели';

  @override
  String get suppliers => 'Поставщики';

  @override
  String get addCustomer => 'Добавить покупателя';

  @override
  String get addSupplier => 'Добавить поставщика';

  @override
  String get totalDebt => 'Общий долг';

  @override
  String get totalSpent => 'Всего потрачено';

  @override
  String get customer => 'Покупатель';

  @override
  String get selectCustomer => 'Выберите клиента';

  @override
  String get newCustomer => 'Новый клиент';

  @override
  String get editCustomer => 'Редактировать клиента';

  @override
  String get customerAdded => 'Клиент добавлен';

  @override
  String get customerUpdated => 'Клиент обновлён';

  @override
  String get customerFormBirthdayLabel => 'День рождения';

  @override
  String get customerFormPhoneLabel => 'Телефон (+992)';

  @override
  String get customerFormPhoneCodeError =>
      'Введите 9 цифр номера, например 92 700 11 22';

  @override
  String get customerListSearchHint => 'Поиск клиента';

  @override
  String get customerListFilterDebt => 'С долгом';

  @override
  String get customerListFilterVip => 'VIP';

  @override
  String get customerListFilterNew => 'Новые';

  @override
  String get customerListEmptyTitle => 'Клиентов пока нет';

  @override
  String get customerListEmptySubtitle =>
      'Добавьте первого клиента, чтобы отслеживать продажи и долги';

  @override
  String get customerListEmptyButton => 'Добавить клиента';

  @override
  String get customerListFilterEmptyTitle => 'Нет клиентов по этому фильтру';

  @override
  String get customerListFilterEmptySubtitle =>
      'Попробуйте выбрать другой фильтр';

  @override
  String get customerListResetFilterButton => 'Сбросить фильтр';

  @override
  String get customerListNameHint => 'Введите имя клиента';

  @override
  String get customerListAddConfirm => 'Добавить';

  @override
  String customerListStatsLine(String count, String debt) {
    return 'Клиентов: $count  |  Долг: $debt';
  }

  @override
  String get customerListNoDebt => 'Нет долга';

  @override
  String customerListPurchasesLine(String amount) {
    return 'Покупок: $amount';
  }

  @override
  String get customerDetailPageTitle => 'Клиент';

  @override
  String get customerDetailSpentLabel => 'Потрачено';

  @override
  String get customerDetailLoyaltyHistoryTitle => 'История баллов';

  @override
  String customerDetailPointsLine(String sign, String points) {
    return '$sign$points баллов';
  }

  @override
  String customerDetailPointsExpiryLine(String date) {
    return 'до $date';
  }

  @override
  String get newSupplier => 'Новый поставщик';

  @override
  String get editSupplier => 'Редактировать поставщика';

  @override
  String get supplierAdded => 'Поставщик добавлен';

  @override
  String get supplierUpdated => 'Поставщик обновлён';

  @override
  String get supplierListSearchHint => 'Поиск поставщика';

  @override
  String get supplierListEmptyTitle => 'Поставщиков пока нет';

  @override
  String get supplierListEmptySubtitle =>
      'Добавьте первого поставщика, чтобы отслеживать поставки и долги';

  @override
  String get supplierListNameHint => 'Введите название поставщика';

  @override
  String get supplierListAddConfirm => 'Добавить';

  @override
  String get address => 'Адрес';

  @override
  String get settings => 'Настройки';

  @override
  String get profile => 'Профиль';

  @override
  String get language => 'Язык';

  @override
  String get theme => 'Тема';

  @override
  String get darkMode => 'Тёмная тема';

  @override
  String get notifications => 'Уведомления';

  @override
  String get about => 'О приложении';

  @override
  String get notificationSettingsPageTitle => 'Настройки уведомлений';

  @override
  String get notificationSettingsSubtitle =>
      'Выберите какие уведомления вы хотите получать';

  @override
  String get notificationSettingsLowStockTitle => 'Низкий остаток';

  @override
  String get notificationSettingsLowStockSubtitle =>
      'Когда товар заканчивается на складе';

  @override
  String get notificationSettingsNewSaleSubtitle =>
      'Когда кассир оформляет продажу';

  @override
  String get notificationSettingsShiftClosedTitle => 'Закрытие смены';

  @override
  String get notificationSettingsShiftClosedSubtitle =>
      'Когда смена закрывается';

  @override
  String get notificationSettingsDeliveryTitle => 'Доставка выполнена';

  @override
  String get notificationSettingsDeliverySubtitle =>
      'Когда курьер доставил заказ';

  @override
  String get notificationSettingsDebtReminderTitle => 'Напоминание о долге';

  @override
  String get notificationSettingsDebtReminderSubtitle =>
      'Просроченные долги клиентов (> 7 дней)';

  @override
  String get notificationSettingsStaleProductTitle => 'Залежалый товар';

  @override
  String get notificationSettingsStaleProductSubtitle =>
      'Уведомлять, если товар не продаётся N дней и остаток ещё большой';

  @override
  String get notificationSettingsDaysWithoutSaleLabel => 'Дней без продаж';

  @override
  String get notificationSettingsRemainingPercentLabel =>
      'Остаток, % от партии';

  @override
  String debtReminderDueTomorrowBody(String customer, String amount) {
    return '$customer должен $amount TJS. Срок оплаты завтра.';
  }

  @override
  String get debtReminderDueTodayTitle => 'Срок оплаты долга';

  @override
  String debtReminderDueTodayBody(String customer, String amount) {
    return '$customer должен $amount TJS. Срок оплаты сегодня!';
  }

  @override
  String get debtReminderOverdueTitle => 'Просроченный долг';

  @override
  String debtReminderOverdueBody(String customer, String amount) {
    return '$customer: просрочен долг $amount TJS';
  }

  @override
  String get lowStockAlertTitle => 'Мало товара на складе';

  @override
  String lowStockAlertBody(String product, String quantity) {
    return '$product: осталось $quantity.';
  }

  @override
  String get notificationsEmptyState => 'Нет уведомлений';

  @override
  String get impersonationAccessGranted => 'Доступ предоставлен';

  @override
  String get impersonationRequestRejected => 'Запрос отклонён';

  @override
  String get impersonationRequestFailedMessage =>
      'Не удалось обработать запрос — возможно, он уже неактивен';

  @override
  String get impersonationBannerMessage => 'Вы вошли как поддержка Dukon';

  @override
  String get impersonationBannerEndSession => 'Завершить сессию';

  @override
  String get settingsLogoutTitle => 'Выход';

  @override
  String get settingsLogoutConfirmBody => 'Вы уверены, что хотите выйти?';

  @override
  String settingsPlanGateTitle(String plan) {
    return 'Доступно на тарифе $plan';
  }

  @override
  String get settingsPremiumGateBody =>
      'Интеграция с интернет-магазином доступна на тарифе PREMIUM. Перейдите на PREMIUM, чтобы синхронизировать остатки и заказы с вашим сайтом.';

  @override
  String get settingsPremiumGateLater => 'Позже';

  @override
  String get settingsPremiumGateUpgrade => 'Перейти к тарифам';

  @override
  String get settingsSectionIntegrations => 'Интеграции';

  @override
  String get settingsTileStaff => 'Продавцы';

  @override
  String get settingsTileRoles => 'Роли и доступы';

  @override
  String get settingsTileReceiptTemplates => 'Шаблоны чеков';

  @override
  String get settingsTileTelegramBot => 'Telegram-бот';

  @override
  String get settingsTileKkm => 'ККМ / Фискализация';

  @override
  String get settingsTilePrinter => 'Принтер чеков';

  @override
  String get settingsTileScanner => 'Сканер';

  @override
  String get settingsSectionApp => 'Приложение';

  @override
  String get settingsTileOfflineMode => 'Офлайн-режим';

  @override
  String get settingsSynced => 'Синхронизировано';

  @override
  String settingsPendingSyncOps(String count) {
    return '$count в очереди';
  }

  @override
  String get settingsSectionSubscription => 'Подписка';

  @override
  String get settingsPlanFallbackLabel => 'Тариф';

  @override
  String settingsPlanUntilDate(String plan, String date) {
    return '$plan до $date';
  }

  @override
  String get settingsChangePlan => 'Сменить тариф';

  @override
  String get settingsLogoutButton => 'Выйти из аккаунта';

  @override
  String get settingsDeleteAccountEntry => 'Удалить аккаунт';

  @override
  String get deleteAccountTitle => 'Удаление аккаунта';

  @override
  String get deleteAccountWarning =>
      'Это действие необратимо. Будут удалены ваш аккаунт, ваши магазины и все данные в них: товары, продажи, клиенты, долги и отчёты.';

  @override
  String get deleteAccountPasswordLabel => 'Введите пароль для подтверждения';

  @override
  String get deleteAccountConfirmButton => 'Удалить аккаунт навсегда';

  @override
  String get deleteAccountSuccess => 'Аккаунт удалён';

  @override
  String get deleteAccountStaffRemain =>
      'В магазине остались сотрудники. Удалите их или передайте магазин, затем повторите.';

  @override
  String get subscriptionFeatureSalesReport => 'Отчёт продаж';

  @override
  String get subscriptionFeatureCurrencies => 'Валюты';

  @override
  String get subscriptionFeatureAllReports => 'Все отчёты';

  @override
  String get subscriptionFeatureExportPdfExcel => 'Экспорт PDF/Excel';

  @override
  String get subscriptionFeaturePrioritySupport => 'Приоритетная поддержка';

  @override
  String subscriptionPriceLine(String amount) {
    return '$amount TJS/мес';
  }

  @override
  String subscriptionFeatureProductsLine(String count) {
    return '$count товаров';
  }

  @override
  String subscriptionFeatureStaffLine(String count) {
    return '$count сотрудников';
  }

  @override
  String subscriptionFeatureDiscountsLine(String count) {
    return '$count скидок';
  }

  @override
  String get subscriptionFeatureUnlimited => 'Без ограничений';

  @override
  String get subscriptionActiveStatus => 'Активна';

  @override
  String get subscriptionTrialStatus => 'Пробный период';

  @override
  String get subscriptionExpiredStatus => 'Истекла';

  @override
  String get subscriptionPastDueStatus => 'Просрочена';

  @override
  String get subscriptionUnknownStatus => 'Статус неизвестен';

  @override
  String subscriptionTrialDaysLeftLine(String days) {
    return 'Пробный период: осталось $days дн.';
  }

  @override
  String subscriptionExpiryUntilLine(String date) {
    return 'до $date';
  }

  @override
  String subscriptionAdminDiscountBadge(String percent) {
    return 'Скидка $percent%';
  }

  @override
  String get subscriptionPendingBannerText => 'Ожидает подтверждения оплаты';

  @override
  String get subscriptionCurrentPlanBadge => 'Текущий план';

  @override
  String get subscriptionSelectPlanButton => 'Выбрать';

  @override
  String get subscriptionPaymentPendingStatus => 'Ожидает';

  @override
  String get subscriptionPaymentConfirmedStatus => 'Подтверждено';

  @override
  String get subscriptionPaymentRejectedStatus => 'Отклонено';

  @override
  String get subscriptionPaymentFailedStatus => 'Не прошёл';

  @override
  String get subscriptionPaymentRefundedStatus => 'Возвращено';

  @override
  String get subscriptionPaymentUnknownStatus => 'Статус неизвестен';

  @override
  String subscriptionPaymentDialogTitle(String plan) {
    return 'Платёж — $plan';
  }

  @override
  String subscriptionPaymentAmountLine(String amount) {
    return 'Сумма: $amount TJS';
  }

  @override
  String get subscriptionCardTransferMethod => 'Перевод на карту';

  @override
  String subscriptionPaymentMethodLine(String method) {
    return 'Метод: $method';
  }

  @override
  String subscriptionPaymentStatusLine(String status) {
    return 'Статус: $status';
  }

  @override
  String subscriptionPaymentDateLine(String date) {
    return 'Дата: $date';
  }

  @override
  String subscriptionAdminNoteLine(String note) {
    return 'Примечание: $note';
  }

  @override
  String get subscriptionReceiptLabel => 'Чек:';

  @override
  String get subscriptionReceiptImageUnavailable => 'Изображение недоступно';

  @override
  String get subscriptionPlansSectionTitle => 'Тарифные планы';

  @override
  String get subscriptionCameraSource => 'Камера';

  @override
  String get subscriptionGallerySource => 'Галерея';

  @override
  String subscriptionPaymentSheetTitle(String plan) {
    return 'Оплата тарифа «$plan»';
  }

  @override
  String get subscriptionTransferDetailsTitle => 'Реквизиты для перевода';

  @override
  String get subscriptionRecipientLabel => 'Получатель';

  @override
  String get subscriptionBankLabel => 'Банк';

  @override
  String get subscriptionUploadReceiptButton => 'Я перевёл — загрузить чек';

  @override
  String get reportsExportSheetTitle => 'Экспорт отчёта';

  @override
  String get reportsExportPdf => 'Скачать PDF';

  @override
  String get reportsExportExcelLocal => 'Скачать Excel (локальный)';

  @override
  String get reportsExportExcelAllData => 'Скачать Excel (все данные)';

  @override
  String reportsPdfPeriodLabel(String period) {
    return 'Период: $period';
  }

  @override
  String reportsShareSubjectWithPeriod(String tabName, String period) {
    return 'Отчёт $tabName ($period)';
  }

  @override
  String get reportsRevenueColumnLabel => 'Выручка';

  @override
  String get reportsMetricColumnLabel => 'Показатель';

  @override
  String get reportsValueColumnLabel => 'Значение';

  @override
  String get reportsNetProfitLabel => 'Чистая прибыль';

  @override
  String get reportsMarginPercentLabel => 'Маржа %';

  @override
  String get reportsDeadStockPdfLabel => 'Залёжные товары';

  @override
  String reportsShareSubject(String tabName) {
    return 'Отчёт $tabName';
  }

  @override
  String reportsExportTypeShareSubject(String type) {
    return 'Экспорт $type';
  }

  @override
  String get reportsExportTypeSheetTitle => 'Что экспортировать?';

  @override
  String get reportsExcelTopProductsSectionHeader => '=== Топ товары ===';

  @override
  String get reportsExcelDeadStockSectionHeader => '=== Залёжные товары ===';

  @override
  String get reportsStockValueLabel => 'Стоимость склада';

  @override
  String get reportsPageTitle => 'Отчёты';

  @override
  String get reportsChannelAll => 'Все каналы';

  @override
  String get reportsChannelInStore => 'В магазине';

  @override
  String get reportsChannelOnline => 'Онлайн';

  @override
  String get reportsSalesDataSectionTitle => 'Данные по продажам';

  @override
  String get reportsAvgCheckColumnLabel => 'Ср. чек';

  @override
  String get reportsTop5ByRevenueChartTitle => 'Топ-5 товаров по выручке';

  @override
  String get reportsExpensesByCategoryChartTitle => 'Расходы по категориям';

  @override
  String get reportsDetailsSectionTitle => 'Детализация';

  @override
  String get reportsTopSalesSectionTitle => 'Топ продажи';

  @override
  String get reportsDeadStockSectionTitle => 'Залёжные товары (30+ дней)';

  @override
  String get reportsSalesByCashierChartTitle => 'Продажи по кассирам';

  @override
  String reportsSalesCountTooltip(String count, String word) {
    return '$count $word';
  }

  @override
  String get finances => 'Финансы';

  @override
  String get financeDashboard => 'Финансовый дашборд';

  @override
  String get financeDashboardPeriodHalfYear => '6 мес';

  @override
  String get financeTotalIncome => 'Общий доход';

  @override
  String get financeTotalExpenses => 'Общие расходы';

  @override
  String get financeGrossProfit => 'Валовая прибыль';

  @override
  String get financeNetProfit => 'Чистая прибыль';

  @override
  String get financeDashboardCurrencies => 'Валюты';

  @override
  String get financeDashboardDelivery => 'Доставка';

  @override
  String get financeDashboardReport => 'Отчёт';

  @override
  String get balance => 'Баланс';

  @override
  String get currentBalance => 'Текущий баланс';

  @override
  String get dynamics => 'Динамика';

  @override
  String get transactions => 'Транзакции';

  @override
  String get noTransactions => 'Транзакций нет';

  @override
  String get income => 'Доход';

  @override
  String get incomes => 'Доходы';

  @override
  String get expenses => 'Расходы';

  @override
  String get expense => 'Расход';

  @override
  String get salesCount => 'Кол-во продаж';

  @override
  String get salesCountAbbrev => 'Продаж';

  @override
  String get avgCheck => 'Средний чек';

  @override
  String get topProducts => 'Топ товары';

  @override
  String get period => 'Период';

  @override
  String get day => 'День';

  @override
  String get today => 'Сегодня';

  @override
  String get yesterday => 'Вчера';

  @override
  String get week => 'Неделя';

  @override
  String get month => 'Месяц';

  @override
  String get monthJanuary => 'Январь';

  @override
  String get monthFebruary => 'Февраль';

  @override
  String get monthMarch => 'Март';

  @override
  String get monthApril => 'Апрель';

  @override
  String get monthMay => 'Май';

  @override
  String get monthJune => 'Июнь';

  @override
  String get monthJuly => 'Июль';

  @override
  String get monthAugust => 'Август';

  @override
  String get monthSeptember => 'Сентябрь';

  @override
  String get monthOctober => 'Октябрь';

  @override
  String get monthNovember => 'Ноябрь';

  @override
  String get monthDecember => 'Декабрь';

  @override
  String get year => 'Год';

  @override
  String get addExpense => 'Добавить расход';

  @override
  String get editExpense => 'Изменить расход';

  @override
  String get expenseCategory => 'Категория расхода';

  @override
  String get rent => 'Аренда';

  @override
  String get salary => 'Зарплата';

  @override
  String get utilities => 'Коммунальные';

  @override
  String get transport => 'Транспорт';

  @override
  String get marketing => 'Маркетинг';

  @override
  String get amount => 'Сумма';

  @override
  String get amountRequired => 'Введите сумму';

  @override
  String get amountTjs => 'Сумма (TJS)';

  @override
  String get description => 'Описание';

  @override
  String get notes => 'Заметки';

  @override
  String get date => 'Дата';

  @override
  String get dateNotSelected => 'Не выбрана';

  @override
  String get debts => 'Долги';

  @override
  String get credits => 'Кредиты';

  @override
  String get weOwe => 'Мы должны';

  @override
  String get theyOwe => 'Нам должны';

  @override
  String get customerDebts => 'Долги клиентов';

  @override
  String get customerDebtsSalesTitle => 'Продажи с долгом';

  @override
  String get customerDebtsEmptyState => 'Нет продаж с долгом';

  @override
  String get supplierDebts => 'Наши долги поставщикам';

  @override
  String get noDebts => 'Нет активных долгов';

  @override
  String get overdueLabel => 'Просрочено';

  @override
  String get acceptDebtPayment => 'Принять оплату';

  @override
  String get recordPayment => 'Записать оплату';

  @override
  String get paymentAmount => 'Сумма оплаты';

  @override
  String get paymentMethod => 'Способ оплаты';

  @override
  String get paymentAccepted => 'Оплата принята';

  @override
  String get paymentRecorded => 'Оплата записана';

  @override
  String get subscriptionRequestSent =>
      'Заявка отправлена, ожидайте подтверждения';

  @override
  String get subscriptionRequestSentWithoutReceipt =>
      'Заявка отправлена, но чек не загрузился. Свяжитесь с поддержкой.';

  @override
  String get paymentQueuedOfflineMessage =>
      'Платёж сохранён офлайн — отправим при подключении';

  @override
  String paymentFormMaxAmountLine(String amount) {
    return 'Максимум: $amount TJS';
  }

  @override
  String get paymentHistory => 'История оплат';

  @override
  String get noPaymentRecords => 'Нет записей об оплате';

  @override
  String get creditsEmptyState => 'Записей нет';

  @override
  String get creditsTotalReceivableLabel => 'Общий долг нам';

  @override
  String get creditsTotalPayableLabel => 'Общий долг поставщикам';

  @override
  String creditsPersonCountLabel(String count) {
    return '$count чел.';
  }

  @override
  String creditsLastPaymentLabel(String date) {
    return 'посл. $date';
  }

  @override
  String get creditsAcceptPayment => 'Принять платёж';

  @override
  String get creditsMakePayment => 'Внести платёж';

  @override
  String get cashPaymentPageTitle => 'Оплата наличными';

  @override
  String get cashPaymentAmountToPayLabel => 'Сумма к оплате';

  @override
  String get cashPaymentReceivedFromCustomerLabel => 'Получено от клиента';

  @override
  String get cashPaymentNoChangeButton => 'Без сдачи';

  @override
  String get cashPaymentInsufficientLabel => 'Недостаточно';

  @override
  String get cashPaymentCompleteButton => 'Завершить и печатать чек';

  @override
  String get creditSaleTitle => 'Продажа в долг';

  @override
  String creditSaleAmountLabel(String amount) {
    return '$amount TJS';
  }

  @override
  String get creditSaleCustomerRequiredLabel => 'Клиент *';

  @override
  String get creditSaleDueDateLabel => 'Срок оплаты';

  @override
  String get creditSaleNoteLabel => 'Примечание';

  @override
  String get creditSaleNoteHint => 'Добавьте примечание (необязательно)';

  @override
  String get creditSaleCreateCustomerButton => 'Создать нового клиента';

  @override
  String get creditSaleConfirmButton => 'Оформить в долг';

  @override
  String get creditSalePaidNowLabel => 'Оплачено сейчас *';

  @override
  String get creditSaleRemainingDebtLabel => 'Останется в долг';

  @override
  String get creditSaleCustomerListEmpty => 'Список клиентов пуст';

  @override
  String get zakat => 'Закят';

  @override
  String get zakatCalculator => 'Калькулятор закята';

  @override
  String get zakatCalculatorAssetsSection => 'АКТИВЫ МАГАЗИНА';

  @override
  String get zakatCalculatorStockValueLabel => 'Товарные остатки';

  @override
  String get zakatCalculatorAutoFromCatalog => 'Автоматически из каталога';

  @override
  String get zakatCalculatorAutoBadge => 'Авто';

  @override
  String get zakatCalculatorSupplierDebtsLabel => 'Долги поставщикам';

  @override
  String get zakatCalculatorAutoFromSupplierModule => 'Автоматически из модуля';

  @override
  String get zakatCalculatorDeductionsSection => 'ВЫЧЕТЫ';

  @override
  String get zakatCalculatorTaxableAmountLabel => 'Облагаемая сумма:';

  @override
  String get zakatCalculatorNisabLabel => 'Нисаб (85г золота):';

  @override
  String get zakatCalculatorNisabExceededBadge => 'Превышен';

  @override
  String zakatCalculatorZakatAmountLabel(String rate) {
    return 'СУММА ЗАКЯТА ($rate%):';
  }

  @override
  String get zakatCalculatorMarkPaidButton => 'Отметить как оплачено';

  @override
  String zakatCalculatorInfoBanner(String rate) {
    return 'Закят — $rate% от имущества, хранящегося 1 лунный год';
  }

  @override
  String zakatCalculatorShareText(String due, String nisab, String netAssets) {
    return 'Закят: $due TJS\nНисаб: $nisab TJS\nЧистые активы: $netAssets TJS';
  }

  @override
  String get zakatCalculatorShareButton => 'Поделиться расчётом';

  @override
  String get zakatBreakdownTitle => 'Разбивка активов';

  @override
  String get zakatBreakdownStockLabel => 'Товарные запасы';

  @override
  String get zakatBreakdownNisabLabel => 'Нисаб';

  @override
  String get zakatBreakdownDueLabel => 'Закят (2.5%)';

  @override
  String get zakatSettings => 'Настройки закята';

  @override
  String get zakatSettingsSaved => 'Настройки закята сохранены';

  @override
  String get zakatPaymentRecorded => 'Выплата закята записана';

  @override
  String get zakatHistory => 'История выплат';

  @override
  String get zakatHistoryPageTitle => 'История закята';

  @override
  String get zakatHistoryEmptyTitle => 'Нет расчётов закята';

  @override
  String get zakatHistoryEmptySubtitle =>
      'Рассчитайте закят в калькуляторе, чтобы история появилась здесь';

  @override
  String get zakatHistoryTotalPaidLabel => 'Всего выплачено:';

  @override
  String zakatHistoryPaymentsCountLine(String count) {
    return 'за $count выплат';
  }

  @override
  String get zakatHistoryPaymentTitle => 'Выплата закята';

  @override
  String zakatHistoryPaidOnLine(String date) {
    return 'Оплачен $date';
  }

  @override
  String zakatHistoryTaxableLine(String amount) {
    return 'Облагаемая: $amount';
  }

  @override
  String get stockValue => 'Стоимость товаров';

  @override
  String get receivables => 'Дебиторская задолженность';

  @override
  String get payables => 'Кредиторская задолженность';

  @override
  String get netAssets => 'Чистые активы';

  @override
  String get nisabThreshold => 'Порог нисаба';

  @override
  String get zakatDue => 'Сумма закята';

  @override
  String get aboveNisab => 'Выше нисаба';

  @override
  String get belowNisab => 'Ниже нисаба';

  @override
  String get belowNisabNotice => 'Активы ниже нисаба. Закят не обязателен.';

  @override
  String get nisabNotConfiguredNotice =>
      'Нисаб не задан, поэтому закят не рассчитан. Укажите его в настройках.';

  @override
  String get recordZakatPayment => 'Записать выплату закята';

  @override
  String get nisabAmount => 'Сумма нисаба';

  @override
  String get zakatRate => 'Ставка закята';

  @override
  String get haulStartDate => 'Дата начала хауля';

  @override
  String get includeStock => 'Включить товарные запасы';

  @override
  String get includeCash => 'Включить наличные';

  @override
  String get includeDebts => 'Включить долги';

  @override
  String get zakatSettingsMethodSection => 'МЕТОД РАСЧЁТА';

  @override
  String get zakatSettingsNisabStandardLabel => 'Стандарт нисаба';

  @override
  String get zakatSettingsNisabGoldOption => 'По золоту (85g)';

  @override
  String get zakatSettingsNisabSilverOption => 'По серебру (595g)';

  @override
  String get zakatSettingsGoldPriceLabel => 'Курс золота (за 1g)';

  @override
  String get requiredFieldError => 'Обязательное поле';

  @override
  String get requiredNumberError => 'Введите число';

  @override
  String get cannotBeNegativeError => 'Не может быть отрицательным';

  @override
  String get zakatSettingsCashOnHandLabel => 'Наличные в кассе';

  @override
  String get zakatSettingsCashHelperText =>
      'Учитывается в активах при расчёте закята';

  @override
  String get zakatSettingsHaulSection => 'ЛУННЫЙ ГОД (ХАВЛЬ)';

  @override
  String get zakatSettingsHaulStartDateLabel => 'Дата начала хавля';

  @override
  String get zakatSettingsReminderTitle => 'Напоминание';

  @override
  String get zakatSettingsReminderSubtitle => 'За 30 дней до окончания хавля';

  @override
  String get zakatSettingsAutoDataSection => 'АВТОМАТИЧЕСКИЕ ДАННЫЕ';

  @override
  String get zakatSettingsStockValueToggleTitle => 'Товарные остатки магазина';

  @override
  String get zakatSettingsStockAutoSubtitle => 'Авто из каталога';

  @override
  String get zakatSettingsSupplierDebtsToggleTitle =>
      'Долги поставщикам (вычет)';

  @override
  String get zakatSettingsSupplierDebtsAutoSubtitle =>
      'Авто из модуля поставщиков';

  @override
  String get savingEllipsis => 'Сохранение...';

  @override
  String get editProfile => 'Редактировать профиль';

  @override
  String get editProfileChangePhotoLabel => 'Изменить фото';

  @override
  String get editProfileLastNameLabel => 'Фамилия';

  @override
  String get editProfileSecuritySectionLabel => 'Безопасность';

  @override
  String get editProfileSaveChangesButton => 'Сохранить изменения';

  @override
  String get recoveryEmailTitle => 'Почта для восстановления';

  @override
  String get recoveryEmailSubtitle =>
      'Если забудете пароль, мы отправим код на этот адрес.';

  @override
  String get recoveryEmailChangeAddress => 'Указать другой адрес';

  @override
  String get recoveryEmailConfirmed => 'Почта подтверждена';

  @override
  String get recoveryEmailMissing => 'Не указана';

  @override
  String recoveryEmailUnconfirmed(String email) {
    return '$email (не подтверждена)';
  }

  @override
  String get changePassword => 'Сменить пароль';

  @override
  String get aboutApp => 'О приложении';

  @override
  String get currentPassword => 'Текущий пароль';

  @override
  String get newPassword => 'Новый пароль';

  @override
  String get currentPasswordRequired => 'Введите текущий пароль';

  @override
  String get newPasswordRequired => 'Введите новый пароль';

  @override
  String get newPasswordMinLength => 'Минимум 8 символов';

  @override
  String get newPasswordTooCommon =>
      'Этот пароль слишком известный. Придумайте другой';

  @override
  String get newPasswordSameAsCurrent => 'Новый пароль совпадает с текущим';

  @override
  String get passwordChanged => 'Пароль успешно изменён';

  @override
  String get profileUpdated => 'Профиль обновлён';

  @override
  String get noExpenses => 'Расходов пока нет';

  @override
  String get expenseAdded => 'Расход добавлен';

  @override
  String get expenseSavedOffline =>
      'Сохранено на телефоне. Отправим, когда появится интернет';

  @override
  String get expenseDeleted => 'Расход удалён';

  @override
  String get expenseUpdated => 'Расход обновлён';

  @override
  String get expenseListForPeriod => 'За период';

  @override
  String get expenseListEmptySubtitle =>
      'Добавьте первый расход, чтобы видеть финансовую картину';

  @override
  String get expenseListDeleteTitle => 'Удалить расход?';

  @override
  String get noPurchases => 'Нет покупок';

  @override
  String get loyaltyPoints => 'Баллы';

  @override
  String get viewDebts => 'Посмотреть долги';

  @override
  String get recentPurchases => 'Последние покупки';

  @override
  String get call => 'Звонок';

  @override
  String get sms => 'СМС';

  @override
  String get order => 'Заказ';

  @override
  String get ourDebt => 'Наш долг';

  @override
  String get suppliedProducts => 'Поставленные товары';

  @override
  String get noDeliveryData => 'Нет данных о поставках';

  @override
  String get deliveryDetailTitle => 'Детали доставки';

  @override
  String get deliveryDetailCustomerLabel => 'Клиент';

  @override
  String get deliveryDetailAddressLabel => 'Адрес';

  @override
  String get deliveryDetailPickedUpButton => 'Забрал';

  @override
  String get deliveryDetailDeliveredButton => 'Доставлено';

  @override
  String get deliveryDetailStepCreated => 'Создан';

  @override
  String get deliveryDetailStepInTransit => 'В пути';

  @override
  String get deliveryDetailStepDelivered => 'Доставлен';

  @override
  String get deliveryListTitle => 'Доставки';

  @override
  String get deliveryListTabNew => 'Новые';

  @override
  String get deliveryListTabDelivered => 'Доставлены';

  @override
  String get deliveryListEmptyState => 'Доставок пока нет';

  @override
  String get deliveryListStatusNew => 'Новый';

  @override
  String get createDeliveryTitle => 'Новая доставка';

  @override
  String get createDeliveryAddressLabel => 'Адрес доставки';

  @override
  String get createDeliveryAddressHint => 'Введите адрес';

  @override
  String get createDeliveryCourierLabel => 'Курьер';

  @override
  String get createDeliveryNotesLabel => 'Примечания';

  @override
  String get createDeliveryNotesHint => 'Необязательно';

  @override
  String get createDeliveryButton => 'Создать доставку';

  @override
  String get loyaltySettingsTitle => 'Программа лояльности';

  @override
  String get loyaltySettingsAnalytics => 'Аналитика';

  @override
  String get loyaltySettingsActive => 'Активна';

  @override
  String get loyaltySettingsAccrualSection => 'Начисление баллов';

  @override
  String get loyaltySettingsAmountForPointsLabel => 'За каждые __ TJS';

  @override
  String get loyaltySettingsPointsPerAmountLabel => 'Начислять __ баллов';

  @override
  String get loyaltySettingsPointValueLabel => '1 балл = __ TJS';

  @override
  String get loyaltySettingsBonusSection => 'Бонусы';

  @override
  String get loyaltySettingsWelcomePointsLabel => 'Приветственные баллы';

  @override
  String get loyaltySettingsBirthdayDiscountLabel =>
      'Скидка в день рождения, %';

  @override
  String get loyaltySettingsBirthdayDiscountHint =>
      'Оставьте пустым, если не нужно';

  @override
  String get loyaltySettingsPointsExpireDaysLabel =>
      'Срок действия баллов, дней';

  @override
  String get loyaltySettingsPointsExpireDaysHint =>
      'Оставьте пустым — баллы не сгорают';

  @override
  String get loyaltyAnalyticsTitle => 'Аналитика баллов';

  @override
  String get loyaltyAnalyticsEarnedLabel => 'Начислено';

  @override
  String get loyaltyAnalyticsRedeemedLabel => 'Списано';

  @override
  String get loyaltyAnalyticsExpiredLabel => 'Сгорело';

  @override
  String get loyaltyAnalyticsSavingsLabel => 'Экономия';

  @override
  String loyaltyAnalyticsPointsValue(String value) {
    return '$value баллов';
  }

  @override
  String loyaltyAnalyticsSavingsValue(String value) {
    return '$value TJS';
  }

  @override
  String loyaltyAnalyticsActiveParticipantsLabel(String value) {
    return 'Активных участников: $value';
  }

  @override
  String get loyaltyAnalyticsTopCustomersTitle => 'Топ клиентов';

  @override
  String get printerSettingsTitle => 'Настройки принтера';

  @override
  String get printerSettingsConnected => 'Подключён';

  @override
  String get printerSettingsNotConnected => 'Не подключён';

  @override
  String get printerSettingsDisconnectButton => 'Отключить';

  @override
  String get printerSettingsDefaultPrinterLabel => 'Принтер по умолчанию';

  @override
  String get printerSettingsScanButton => 'Найти принтеры';

  @override
  String get printerSettingsScanningButton => 'Поиск...';

  @override
  String get printerSettingsFoundDevicesTitle => 'Найденные устройства';

  @override
  String get printerSettingsNothingFound =>
      'Принтеры не найдены. Включите принтер и Bluetooth на телефоне и попробуйте ещё раз.';

  @override
  String get printerSettingsTestPrintButton => 'Тестовая печать';

  @override
  String get printerSettingsPrintingButton => 'Печать...';

  @override
  String get printerSettingsDefaultBadge => 'По умолчанию';

  @override
  String get printerSettingsConnectButton => 'Подключить';

  @override
  String get printerSettingsSetDefaultButton => 'По умолч.';

  @override
  String get kkmTicketHeaderLine => 'ККМ/Фискализация\n';

  @override
  String get kkmTestPrintTicketLine => 'Тестовая печать\n';

  @override
  String get kkmFiscalNoteBody =>
      'Фискализация чеков через подключённый ККМ-принтер. Убедитесь, что устройство зарегистрировано в налоговой.';

  @override
  String get kkmBluetoothPrinterSectionLabel => 'Bluetooth принтер';

  @override
  String get kkmAutoPrintLabel => 'Автопечать при продаже';

  @override
  String get scannerPageTitle => 'Сканер штрихкодов';

  @override
  String get scannerCameraSectionLabel => 'Камера';

  @override
  String get scannerBackCameraLabel => 'Задняя камера';

  @override
  String get scannerBackCameraHint => 'Рекомендуется для сканирования';

  @override
  String get scannerFrontCameraLabel => 'Передняя камера';

  @override
  String get scannerFrontCameraHint => 'Фронтальная камера';

  @override
  String get scannerBehaviorSectionLabel => 'Поведение';

  @override
  String get scannerSoundLabel => 'Звук при сканировании';

  @override
  String get scannerVibrationLabel => 'Вибрация при сканировании';

  @override
  String get scannerAutoAddToCartLabel => 'Авто-добавление в корзину';

  @override
  String get scannerFormatsSectionLabel => 'Форматы штрихкодов';

  @override
  String get scannerSaveSettingsButton => 'Сохранить настройки';

  @override
  String get receiptTemplatePageTitle => 'Шаблон чека';

  @override
  String get receiptTemplateSaveButton => 'Сохранить шаблон';

  @override
  String get receiptTemplatePreviewLabel => 'Предпросмотр';

  @override
  String get receiptTemplateTextSectionLabel => 'Текст';

  @override
  String get receiptTemplateHeaderFieldLabel => 'Заголовок чека';

  @override
  String get receiptTemplateHeaderFieldHint =>
      'Название магазина или приветствие';

  @override
  String get receiptTemplateFooterFieldLabel => 'Подвал чека';

  @override
  String get receiptPreviewDefaultFooter => 'Спасибо за покупку!';

  @override
  String get receiptTemplateFontSizeLabel => 'Размер шрифта';

  @override
  String get receiptTemplateFontSizeSmall => 'Мал.';

  @override
  String get receiptTemplateFontSizeMedium => 'Ср.';

  @override
  String get receiptTemplateFontSizeLarge => 'Бол.';

  @override
  String get receiptTemplatePaperWidthLabel => 'Ширина бумаги';

  @override
  String get receiptTemplatePaperWidth58mm => '58 мм';

  @override
  String get receiptTemplatePaperWidth80mm => '80 мм';

  @override
  String get receiptTemplateShowOnReceiptLabel => 'Показывать на чеке';

  @override
  String get receiptTemplateDateTimeToggleLabel => 'Дата и время';

  @override
  String get receiptPreviewDefaultHeader => 'Ваш магазин';

  @override
  String get receiptPreviewItemLine1 => 'Товар 1                 50.00 TJS';

  @override
  String get receiptPreviewItemLine2 => 'Товар 2                 30.00 TJS';

  @override
  String get receiptPreviewDiscountLine => 'Скидка                  -5.00 TJS';

  @override
  String get receiptPreviewTotalLine => 'ИТОГО                   75.00 TJS';

  @override
  String get receiptPreviewCashierLine => 'Кассир: Иванов И.';

  @override
  String get ecommerceSettingsTitle => 'Интернет-магазин';

  @override
  String get ecommerceSettingsInboundUrlLabel => 'URL для входящих заказов';

  @override
  String get ecommerceSettingsApiKeyLabel => 'API-ключ';

  @override
  String get ecommerceSettingsSaveToCreateKey =>
      'Сохраните настройки, чтобы создать ключ';

  @override
  String get ecommerceSettingsKeyLabel => 'Ключ';

  @override
  String get ecommerceSettingsRegenerateKeyButton => 'Перегенерировать ключ';

  @override
  String get ecommerceSettingsRegenerateKeyTitle => 'Перегенерировать ключ?';

  @override
  String get ecommerceSettingsRegenerateKeyBody =>
      'Старый ключ сразу перестанет работать. Пока вы не впишете новый на сайте, заказы с сайта приходить не будут.';

  @override
  String get ecommerceSettingsOutboundUrlLabel => 'URL вебхука вашего сайта';

  @override
  String get ecommerceSettingsIntegrationActiveLabel => 'Интеграция активна';

  @override
  String get ecommerceSettingsProductMappingButton => 'Сопоставление товаров';

  @override
  String get ecommerceSettingsKeyRegenerated => 'Ключ перегенерирован';

  @override
  String ecommerceSettingsCopiedMessage(String label) {
    return '$label скопирован(о)';
  }

  @override
  String get ecommerceMappingSearchHint => 'Поиск по названию товара';

  @override
  String get ecommerceMappingExternalIdHint => 'Внешний ID';

  @override
  String get telegramLinkedCustomersLabel => 'Подключённых клиентов';

  @override
  String get telegramHowToConnectTitle => 'Как подключить клиентов';

  @override
  String telegramStep1Text(String username) {
    return 'Клиент находит бота $username в Telegram';
  }

  @override
  String get telegramStep2Text =>
      'Нажимает /start и вводит свой номер телефона';

  @override
  String get telegramStep3Text =>
      'Бот проверяет номер в базе клиентов и связывает аккаунт';

  @override
  String get telegramStep4Text =>
      'Клиент получает уведомления о продажах и долгах';

  @override
  String get telegramSendingButton => 'Отправка...';

  @override
  String get telegramTestMessageButton => 'Тестовое сообщение';

  @override
  String get languageSettingsPageTitle => 'Язык интерфейса';

  @override
  String get languageSettingsChooseLabel => 'Выберите язык';

  @override
  String get languageSettingsRestartNotice =>
      'Для применения языка перезапустите приложение.';

  @override
  String get employees => 'Сотрудники';

  @override
  String get unknownStaffLabel => 'Сотрудник';

  @override
  String get addEmployee => 'Добавить сотрудника';

  @override
  String get editEmployee => 'Редактировать сотрудника';

  @override
  String get staffDeleteAction => 'Удалить сотрудника';

  @override
  String get staffDeleteTitle => 'Удалить сотрудника?';

  @override
  String staffDeleteBody(String name) {
    return '$name больше не сможет работать в этом магазине. Прошлые продажи и смены останутся в отчётах. Его можно добавить снова с тем же номером телефона.';
  }

  @override
  String get employeeDetail => 'Профиль сотрудника';

  @override
  String get staffFormNameLabel => 'Имя сотрудника';

  @override
  String get staffRoleWarehouseShort => 'Склад';

  @override
  String get staffStatusLabel => 'Статус';

  @override
  String get staffNotOnShiftStatusDetail => 'Нет смены';

  @override
  String get staffStatsTabLabel => 'Статистика';

  @override
  String get staffTodaySalesLabel => 'Продажи сегодня';

  @override
  String get staffRegistrationDateLabel => 'Дата регистрации';

  @override
  String get staffListEmptyTitle => 'Сотрудников пока нет';

  @override
  String get staffListEmptySubtitle =>
      'Добавьте сотрудников для учёта смен и зарплаты';

  @override
  String staffListTodaySalesLine(String amount) {
    return 'Сегодня: $amount';
  }

  @override
  String get staffCardTodayLabel => 'сегодня';

  @override
  String staffInviteInstructions(String button, String phone) {
    return 'Сотрудник откроет DukonPro, нажмёт «$button» и введёт свой номер $phone и этот код.';
  }

  @override
  String staffInviteExpiry(String date) {
    return 'Действует до $date';
  }

  @override
  String staffInviteShareText(
    String button,
    String phone,
    String code,
    String date,
  ) {
    return 'Вас добавили в DukonPro. Откройте приложение, нажмите «$button» и введите:\nномер $phone\nкод $code\n\nКод действует до $date.';
  }

  @override
  String get staffInvitePending => 'Сотрудник ещё не вошёл в приложение';

  @override
  String get staffInviteNewButton => 'Новый код приглашения';

  @override
  String get staffInviteUnavailable =>
      'Код не выдан: сотрудник уже вошёл, или код ему дал другой магазин.';

  @override
  String get role => 'Роль';

  @override
  String get admin => 'Администратор';

  @override
  String get adminRoleShort => 'Админ';

  @override
  String get cashier => 'Кассир';

  @override
  String get warehouse => 'Складовщик';

  @override
  String get owner => 'Владелец';

  @override
  String get allRoles => 'Все роли';

  @override
  String get commission => 'Комиссия';

  @override
  String get commissionPercent => 'Комиссия %';

  @override
  String get commissionPercentField => 'Комиссия (%)';

  @override
  String get baseSalary => 'Оклад';

  @override
  String get baseSalaryTjs => 'Оклад (TJS)';

  @override
  String get isOnShift => 'На смене';

  @override
  String get notOnShift => 'Не на смене';

  @override
  String get shifts => 'Смены';

  @override
  String get openShift => 'Открыть смену';

  @override
  String get openShiftHeading => 'Начало смены';

  @override
  String get openShiftSubtitle =>
      'Укажите сумму наличных в кассе на начало смены';

  @override
  String get openShiftCashLabel => 'Сумма наличных (TJS)';

  @override
  String get closeShift => 'Закрыть смену';

  @override
  String get currentShift => 'Текущая смена';

  @override
  String get shiftHistory => 'История смен';

  @override
  String get openingCash => 'Начальная касса';

  @override
  String get closingCash => 'Конечная касса';

  @override
  String get expectedCash => 'Ожидаемая касса';

  @override
  String get cashDifference => 'Разница';

  @override
  String get noActiveShift => 'Нет активной смены';

  @override
  String get shiftOpened => 'Смена открыта';

  @override
  String get shiftClosed => 'Смена закрыта';

  @override
  String get enterOpeningCash => 'Введите сумму начальной кассы';

  @override
  String get shiftsCloseCashPrompt => 'Введите сумму наличных в кассе:';

  @override
  String get shiftsCashAmountLabel => 'Сумма наличных';

  @override
  String get shiftsCashAmountNegative => 'Сумма не может быть отрицательной';

  @override
  String get shiftsWithdrawalsLabel => 'Изъято из кассы';

  @override
  String shiftsDurationFormat(String hours, String minutes) {
    return '$hoursч $minutesм';
  }

  @override
  String get shiftsEmptySubtitle =>
      'Откройте смену, чтобы начать приём платежей';

  @override
  String get shiftsActiveStatus => 'Активна';

  @override
  String shiftsCashierLine(String name) {
    return 'Кассир: $name';
  }

  @override
  String get shiftsUnknownCashier => 'Не указан';

  @override
  String shiftsOpenedLine(String time, String duration) {
    return 'Открыта: $time  •  Время работы: $duration';
  }

  @override
  String shiftsSalesLine(String count, String amount) {
    return 'Продаж: $count  |  Сумма: $amount';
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
  String get shiftsClosedStatus => 'Сдано';

  @override
  String get shiftsOpenStatus => 'Открыта';

  @override
  String get shiftCardClosedStatus => 'Закрыта';

  @override
  String shiftCardSalesCountLine(String count, String word) {
    return '$count $word';
  }

  @override
  String get zReport => 'Z-отчёт';

  @override
  String get salesBreakdown => 'Разбивка продаж';

  @override
  String get cashSales => 'Продажи наличными';

  @override
  String get cardSales => 'Продажи картой';

  @override
  String get debtSales => 'Продажи в долг';

  @override
  String get returns => 'Возвраты';

  @override
  String get cashDrawer => 'Денежный ящик';

  @override
  String get withdrawals => 'Изъятия';

  @override
  String get topProductsSold => 'Топ товары по продажам';

  @override
  String get zReportHeaderTitle => 'Z-ОТЧЁТ';

  @override
  String get zReportSalesCount => 'Количество продаж';

  @override
  String get zReportTotalSales => 'Итого продаж';

  @override
  String get zReportReturnsCount => 'Количество возвратов';

  @override
  String get zReportReturnsAmount => 'Сумма возвратов';

  @override
  String get zReportOpeningAmount => 'Начальная сумма';

  @override
  String get zReportCashSalesLabel => 'Продажи (нал.)';

  @override
  String get zReportCashReturnsLabel => 'Возвраты (нал.)';

  @override
  String get zReportDebtCollectedLabel => 'Погашение долгов (нал.)';

  @override
  String get zReportExpectedAmount => 'Ожидаемая сумма';

  @override
  String get zReportActualAmount => 'Фактическая сумма';

  @override
  String get zReportPrintButton => 'Печать Z-отчёта';

  @override
  String zReportPdfSalesReturnsLine(String sales, String returns) {
    return 'Продаж: $sales  Возвратов: $returns';
  }

  @override
  String zReportPdfDebtLine(String debt) {
    return 'Долг: $debt';
  }

  @override
  String zReportPdfTotalLine(String total) {
    return 'ИТОГО: $total TJS';
  }

  @override
  String get payroll => 'Зарплата';

  @override
  String get calculatePayroll => 'Рассчитать зарплату';

  @override
  String get payrollPeriod => 'Период зарплаты';

  @override
  String get bonus => 'Бонус';

  @override
  String get deduction => 'Вычет';

  @override
  String get addBonus => 'Добавить бонус';

  @override
  String get addDeduction => 'Добавить вычет';

  @override
  String get pay => 'Оплатить';

  @override
  String get payAll => 'Оплатить всем';

  @override
  String get paid => 'Оплачено';

  @override
  String get unpaid => 'Не оплачено';

  @override
  String get shiftsWorked => 'Отработано смен';

  @override
  String get totalSales => 'Общие продажи';

  @override
  String get totalAmount => 'Общая сумма';

  @override
  String get adjustmentType => 'Тип';

  @override
  String get adjustmentAmount => 'Сумма';

  @override
  String get adjustmentDescription => 'Описание';

  @override
  String get payrollCalculated => 'Зарплата рассчитана';

  @override
  String get payrollPaid => 'Зарплата выплачена';

  @override
  String get allPayrollsPaid => 'Все зарплаты выплачены';

  @override
  String get payrollPayAllTitle => 'Выплатить всем';

  @override
  String get payrollPayAllConfirmBody =>
      'Вы уверены, что хотите выплатить зарплату всем сотрудникам?';

  @override
  String get payrollPayAllConfirm => 'Выплатить';

  @override
  String get payrollPayOneTitle => 'Выплатить зарплату?';

  @override
  String payrollPayOneBody(String name, String amount) {
    return '$name — $amount TJS';
  }

  @override
  String get payrollStaffCardPayButton => 'Выплатить';

  @override
  String get payrollDeleteAdjustmentTitle => 'Удалить корректировку?';

  @override
  String get payrollCalculateButton => 'Рассчитать';

  @override
  String get payrollCalculateEmptyTitle => 'Расчёт зарплаты';

  @override
  String get payrollCalculateEmptySubtitle =>
      'Выберите месяц и нажмите \"Рассчитать\" для расчёта зарплаты сотрудников';

  @override
  String get payrollNoDataTitle => 'Нет данных по зарплате';

  @override
  String get payrollNoDataSubtitle => 'Выберите месяц и нажмите \"Рассчитать\"';

  @override
  String get payrollAddAdjustmentTooltip => 'Добавить корректировку';

  @override
  String get payrollNoStaffData => 'Нет данных по сотрудникам';

  @override
  String get payrollStatusCalculated => 'Рассчитано';

  @override
  String get payrollStatusPartiallyPaid => 'Частично оплачено';

  @override
  String get payrollPaidLabel => 'Выплачено';

  @override
  String get payrollAdjustmentPageTitle => 'Корректировка';

  @override
  String get payrollAdjustmentInstructions =>
      'Укажите тип, сумму и описание корректировки';

  @override
  String get payrollAdjustmentTypeLabel => 'Тип корректировки';

  @override
  String get payrollAdjustmentStaffRequiredError => 'Выберите сотрудника';

  @override
  String get payrollAdjustmentEveryoneOption => 'Всем сотрудникам';

  @override
  String get payrollDeductionTypeLabel => 'Удержание';

  @override
  String get payrollAdjustmentDescriptionRequiredError => 'Введите описание';

  @override
  String get payrollAdjustmentSubmit => 'Добавить';

  @override
  String get permissions => 'Права доступа';

  @override
  String get viewSales => 'Просмотр продаж';

  @override
  String get createSales => 'Создание продаж';

  @override
  String get cancelSales => 'Отмена продаж';

  @override
  String get viewProfit => 'Просмотр прибыли';

  @override
  String get changePrices => 'Изменение цен';

  @override
  String get manageProducts => 'Управление товарами';

  @override
  String get addExpenses => 'Добавление расходов';

  @override
  String get manageCustomers => 'Управление клиентами';

  @override
  String get manageStaff => 'Управление сотрудниками';

  @override
  String get viewReports => 'Просмотр отчётов';

  @override
  String get permissionManageStaffLabel => 'Управление персоналом';

  @override
  String get permissionManageExpensesLabel => 'Управление расходами';

  @override
  String get permissionManageCustomersLabel => 'Управление покупателями';

  @override
  String get permissionManageSuppliersLabel => 'Управление поставщиками';

  @override
  String get permissionManageStockLabel => 'Управление складом';

  @override
  String get permissionManageDebtsLabel => 'Управление долгами';

  @override
  String get permissionManageSettingsLabel => 'Настройки магазина';

  @override
  String get permissionOpenCloseShiftLabel => 'Открытие/закрытие смены';

  @override
  String get permissionApplyDiscountsLabel => 'Применение скидок';

  @override
  String get permissionManagePayrollLabel => 'Управление зарплатой';

  @override
  String get employeeCreated => 'Сотрудник создан';

  @override
  String get employeeAdded => 'Сотрудник добавлен';

  @override
  String get employeeUpdated => 'Сотрудник обновлён';

  @override
  String get employeeDeactivated => 'Сотрудник деактивирован';

  @override
  String get permissionsUpdated => 'Права обновлены';

  @override
  String get noEmployees => 'Нет сотрудников';

  @override
  String get noShifts => 'Нет смен';

  @override
  String get selectMonth => 'Выберите месяц';

  @override
  String get duration => 'Длительность';

  @override
  String get navHome => 'Главная';

  @override
  String get navProducts => 'Товары';

  @override
  String get navPOS => 'Касса';

  @override
  String get navFinance => 'Финансы';

  @override
  String get navMore => 'Ещё';

  @override
  String get a11yShare => 'Поделиться';

  @override
  String get a11yRefresh => 'Обновить';

  @override
  String get a11yFilter => 'Фильтр';

  @override
  String get a11yFilters => 'Фильтры';

  @override
  String get a11yDeleteProduct => 'Удалить товар';

  @override
  String get a11yAddClient => 'Добавить клиента';

  @override
  String get a11yCallClient => 'Позвонить клиенту';

  @override
  String get a11ySelectClient => 'Выбрать клиента';

  @override
  String get a11yEditStore => 'Редактировать магазин';

  @override
  String get a11yEditDiscount => 'Редактировать скидку';

  @override
  String get a11yDeleteDiscount => 'Удалить скидку';

  @override
  String get discountsPageTitle => 'Скидки';

  @override
  String get discountsEmptyState => 'Нет скидок. Нажмите + для создания.';

  @override
  String get discountsDeleteTitle => 'Удалить скидку?';

  @override
  String get discountsEditTitle => 'Редактировать скидку';

  @override
  String get discountsNewTitle => 'Новая скидка';

  @override
  String get discountsTypePercent => '% Процент';

  @override
  String get discountsTypeFixed => 'Сум Фиксированная';

  @override
  String get discountsValuePercentLabel => 'Значение (%)';

  @override
  String get discountsValueFixedLabel => 'Значение (TJS)';

  @override
  String get discountsMinOrderLabel =>
      'Мин. сумма заказа (условие, необязательно)';

  @override
  String get discountsValueInvalidError => 'Больше 0 и не больше 100 %';

  @override
  String get discountsAmountInvalidError => 'Введите сумму больше 0';

  @override
  String get a11yEditCategory => 'Редактировать категорию';

  @override
  String get a11yDeleteCategory => 'Удалить категорию';

  @override
  String get a11yOpenReports => 'Открыть отчёты';

  @override
  String get a11yCalculationHistory => 'История расчётов';

  @override
  String get a11yIncreaseQuantity => 'Увеличить количество';

  @override
  String get a11yDecreaseQuantity => 'Уменьшить количество';

  @override
  String get a11yWithoutChange => 'Без сдачи';

  @override
  String get a11ySelectPeriod => 'Выбрать период';

  @override
  String get a11yUploadPhoto => 'Загрузить фото';

  @override
  String get a11yOpenZReport => 'Открыть Z-отчёт';

  @override
  String get a11yMarkAsRead => 'Отметить как прочитанное';

  @override
  String get a11yEditProfile => 'Редактировать профиль';

  @override
  String a11yQuickAmount(String amount) {
    return 'Быстрая сумма $amount';
  }

  @override
  String a11ySelectCurrency(String code) {
    return 'Выбрать валюту $code';
  }

  @override
  String a11ySelectStore(String name) {
    return 'Выбрать магазин $name';
  }

  @override
  String a11yChooseLanguage(String language) {
    return 'Выбрать язык $language';
  }

  @override
  String a11yOpenProduct(String name) {
    return 'Открыть товар $name';
  }

  @override
  String a11yPaymentOf(String plan) {
    return 'Платёж $plan';
  }

  @override
  String get snackRefundSuccess => 'Возврат успешно оформлен';

  @override
  String get snackSelectOrder => 'Выберите заказ';

  @override
  String get snackSelectCourier => 'Выберите курьера';

  @override
  String get snackAdjustmentAdded => 'Корректировка добавлена';

  @override
  String get snackSyncStatusReset => 'Статус синхронизации сброшен';

  @override
  String get snackScannerSettingsSaved => 'Настройки сканера сохранены';

  @override
  String get snackSettingsSaved => 'Настройки сохранены';

  @override
  String get snackTelegramSendFailed =>
      'Не удалось отправить чек. Попробуйте ещё раз';

  @override
  String get snackNoPhoneNumber => 'Номер телефона не указан';

  @override
  String get snackPrintError => 'Ошибка печати';

  @override
  String get snackSaveError => 'Ошибка сохранения';

  @override
  String get snackLoadError => 'Ошибка загрузки';

  @override
  String get snackPrinterNotConnected =>
      'Принтер не подключён. Настройте в Настройки → Принтер.';

  @override
  String get snackIntakeSuccess => 'Приход успешно оформлен';

  @override
  String get snackCalculationCopied => 'Расчёт скопирован';

  @override
  String get snackSyncCompleted => 'Синхронизация выполнена';

  @override
  String get snackShiftClosed => 'Смена закрыта';

  @override
  String get snackShiftOpened => 'Смена открыта';

  @override
  String get snackTestPrintDone => 'Тестовая печать выполнена';

  @override
  String get snackTestMessageSent => 'Тестовое сообщение отправлено';

  @override
  String get snackReceiptPrinted => 'Чек напечатан';

  @override
  String get snackReceiptSentToTelegram => 'Чек отправлен в Telegram';

  @override
  String get snackTelegramBotDisabled =>
      'Бот магазина не подключён. Подключите его в настройках';

  @override
  String get snackTelegramCustomerNotLinked =>
      'Покупатель не подключён к боту магазина';

  @override
  String snackContactAppMissing(String phone) {
    return 'Не удалось открыть приложение. Номер: $phone';
  }

  @override
  String get snackTemplateSaved => 'Шаблон сохранён';

  @override
  String get snackLanguageSaved =>
      'Язык сохранён. Перезапустите приложение для применения.';

  @override
  String snackCustomerSelectedForSale(String name) {
    return 'Клиент $name выбран для продажи';
  }

  @override
  String snackStoreSelected(String name) {
    return 'Магазин \"$name\" выбран';
  }

  @override
  String snackPrintErrorDetails(String error) {
    return 'Ошибка печати: $error';
  }

  @override
  String snackConnectionError(String error) {
    return 'Ошибка подключения: $error';
  }

  @override
  String snackSyncError(String error) {
    return 'Ошибка синхронизации: $error';
  }

  @override
  String snackGenericError(String error) {
    return 'Ошибка: $error';
  }

  @override
  String snackProductAddedToCart(String name) {
    return '$name добавлен в корзину';
  }

  @override
  String get snackActionGoToCheckout => 'В кассу';

  @override
  String get investmentCreated => 'Вложение добавлено';

  @override
  String get investmentUpdated => 'Вложение обновлено';

  @override
  String get investmentDeleted => 'Вложение удалено';

  @override
  String get investmentAddPageTitle => 'Добавить вложение';

  @override
  String get investmentEditPageTitle => 'Изменить вложение';

  @override
  String get investmentDeleteTitle => 'Удалить вложение?';

  @override
  String get investmentStatusLabel => 'Статус';

  @override
  String get investmentInvestorNameRequiredError => 'Введите имя инвестора';

  @override
  String get investmentStartDateLabel => 'Дата начала';

  @override
  String get investmentEndDateLabel => 'Дата окончания (необязательно)';

  @override
  String get investmentInvestorNameLabel => 'Имя инвестора *';

  @override
  String get investmentAmountLabel => 'Сумма *';

  @override
  String get investmentReturnAmountLabel => 'Сумма возврата';

  @override
  String get investmentInvestorPhoneLabel => 'Телефон инвестора';

  @override
  String get investments => 'Вложения';

  @override
  String get investmentEmptyState => 'Вложений пока нет';

  @override
  String get investmentStatusActive => 'Активно';

  @override
  String get investmentStatusCompleted => 'Завершено';

  @override
  String get investmentStatusCancelled => 'Отменено';

  @override
  String get currenciesPageTitle => 'Курсы валют';

  @override
  String get currenciesHistoryChartTitle => 'Динамика за 30 дней';

  @override
  String get currenciesNoHistoryData => 'Нет данных за 30 дней';

  @override
  String get currenciesConverterTitle => 'Конвертер';

  @override
  String get currenciesConvertedResultLabel => 'Результат (в TJS):';

  @override
  String get nbtBankLabel => 'НБТ — Национальный банк Таджикистана';

  @override
  String get currencyUsd => 'Доллар США';

  @override
  String get currencyRub => 'Российский рубль';

  @override
  String get currencyEur => 'Евро';

  @override
  String get currencyCny => 'Китайский юань';
}
