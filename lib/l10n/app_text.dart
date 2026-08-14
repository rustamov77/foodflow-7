/// Supported UI languages.
enum AppLang { en, ru }

/// Lightweight string table (no ARB/codegen) for the always-visible chrome and
/// the auth / profile screens. Extend with more getters as screens are localized.
class AppText {
  final AppLang lang;
  const AppText(this.lang);

  String _(String en, String ru) => lang == AppLang.ru ? ru : en;

  // Bottom nav
  String get navHome => _('Home', 'Главная');
  String get navOrders => _('Orders', 'Заказы');
  String get navCart => _('Cart', 'Корзина');
  String get navProfile => _('Profile', 'Профиль');

  // Address / header
  String get deliverTo => _('Deliver to', 'Доставить в');
  String get detectingAddress => _('Detecting address…', 'Определяем адрес…');
  String get chooseAddress => _('Choose address', 'Выберите адрес');
  String get deliveryAddress => _('Delivery address', 'Адрес доставки');
  String get tapToPickOnMap => _('Tap to pick on the map', 'Нажмите, чтобы выбрать на карте');
  String get select => _('Select', 'Выбрать');
  String get change => _('Change', 'Изменить');

  // Profile
  String get profile => _('Profile', 'Профиль');
  String get guest => _('Guest', 'Гость');
  String get myOrders => _('My orders', 'Мои заказы');
  String get deliveryAddresses => _('Delivery addresses', 'Адреса доставки');
  String get paymentMethods => _('Payment methods', 'Способы оплаты');
  String get helpSupport => _('Help & support', 'Помощь и поддержка');

  // Help & support
  String get contactUs => _('Contact us', 'Связаться с нами');
  String get emailUs => _('Email us', 'Написать на почту');
  String get callUs => _('Call us', 'Позвонить');
  String get faqTitle => _('Frequently asked', 'Частые вопросы');
  String get couldNotOpen => _('Could not open', 'Не удалось открыть');
  String get faqQ1 => _('How do I track my order?', 'Как отследить заказ?');
  String get faqA1 => _(
      'Open the Orders tab and tap an order to see its live status on the map.',
      'Откройте вкладку «Заказы» и нажмите на заказ, чтобы видеть его статус на карте.');
  String get faqQ2 => _('How do I change my delivery address?', 'Как изменить адрес доставки?');
  String get faqA2 => _(
      'Tap the address at the top of Home (or in Profile) and pick a new point on the map.',
      'Нажмите на адрес вверху главного экрана (или в профиле) и выберите новую точку на карте.');
  String get faqQ3 => _('What are the delivery fees?', 'Сколько стоит доставка?');
  String get faqA3 => _(
      'Delivery is free on orders over \$25, otherwise \$2.99, plus a 5% service fee.',
      'Доставка бесплатна при заказе от \$25, иначе \$2.99, плюс сервисный сбор 5%.');
  String get language => _('Language', 'Язык');
  String get account => _('Account', 'Аккаунт');
  String get preferences => _('Preferences', 'Настройки');
  String get more => _('More', 'Ещё');
  String get signedIn => _('Signed in ✓', 'Вы вошли ✓');
  String get signedInAs => _('Signed in as', 'Вы вошли как');
  String get syncOrdersHint =>
      _('Sign in to sync your orders across devices', 'Войдите, чтобы синхронизировать заказы');

  // Auth
  String get signIn => _('Sign in', 'Войти');
  String get signUp => _('Sign up', 'Регистрация');
  String get signOut => _('Sign out', 'Выйти');
  String get signInOrUp => _('Sign in / Sign up', 'Войти / Регистрация');
  String get email => _('Email', 'Эл. почта');
  String get password => _('Password', 'Пароль');
  String get welcomeBack => _('Welcome back 👋', 'С возвращением 👋');
  String get createYourAccount => _('Create your account', 'Создайте аккаунт');
  String get haveAccountSignIn => _('Have an account? Sign in', 'Уже есть аккаунт? Войти');
  String get noAccountSignUp => _('No account? Sign up', 'Нет аккаунта? Зарегистрироваться');
  String get authUnavailable => _(
      'Auth is unavailable — restart the app with an internet connection',
      'Авторизация недоступна — перезапустите приложение с интернетом');

  // Edit profile
  String get editProfile => _('Edit profile', 'Редактировать профиль');
  String get name => _('Name', 'Имя');
  String get newEmail => _('New email', 'Новая почта');
  String get currentPassword => _('Current password', 'Текущий пароль');
  String get newPassword => _('New password', 'Новый пароль');
  String get changesSaved => _('Changes saved ✓', 'Изменения сохранены ✓');
  String get confirmationSent => _(
      'Confirmation sent to the new email — sign in again after confirming',
      'Письмо отправлено на новую почту — после подтверждения войдите заново');
  String get passwordChanged => _('Password changed ✓', 'Пароль изменён ✓');
  String get enterName => _('Enter a name', 'Введите имя');
  String get fillAllFields => _('Please fill in all fields', 'Заполните все поля');
  String get passwordTooShort =>
      _('Password must be at least 6 characters', 'Пароль должен быть не менее 6 символов');
  String get sectionName => _('Name', 'Имя');
  String get sectionEmail => _('Email', 'Почта');
  String get sectionPassword => _('Password', 'Пароль');

  // Cart / checkout
  String get yourCart => _('Your Cart', 'Ваша корзина');
  String get goToCheckout => _('Go to checkout', 'К оформлению');
  String get subtotal => _('Subtotal', 'Подытог');
  String get delivery => _('Delivery', 'Доставка');
  String get free => _('Free', 'Бесплатно');
  String get serviceFee => _('Service fee', 'Сервисный сбор');
  String get total => _('Total', 'Итого');
  String get cartEmpty => _('Your cart is empty', 'Корзина пуста');
  String get cartEmptyHint =>
      _('Add some tasty dishes to get started!', 'Добавьте вкусных блюд, чтобы начать!');
  String get browseMenu => _('Browse menu', 'Открыть меню');
  String get checkout => _('Checkout', 'Оформление');
  String get placeOrder => _('Place order', 'Оформить заказ');
  String get couldNotPlaceOrder => _('Could not place order', 'Не удалось оформить заказ');
  String get payment => _('Payment', 'Оплата');
  String get expires => _('Expires', 'Истекает');

  // Payment methods
  String get addCard => _('Add card', 'Добавить карту');
  String get addNewCard => _('＋ Add new card', '＋ Добавить карту');
  String get cardNumber => _('Card number', 'Номер карты');
  String get expiryDate => _('MM/YY', 'ММ/ГГ');
  String get cvv => _('CVV', 'CVV');
  String get cardholderName => _('Cardholder name', 'Имя держателя');
  String get cashOnDelivery => _('Cash on delivery', 'Наличными при доставке');
  String get selectPayment => _('Payment method', 'Способ оплаты');
  String get noPaymentCards =>
      _('No cards yet — add one below.', 'Карт пока нет — добавьте ниже.');
  String get removeCard => _('Remove', 'Удалить');
  String get save => _('Save', 'Сохранить');
  String get invalidCardNumber => _('Enter a 16-digit card number', 'Введите 16-значный номер карты');
  String get invalidExpiry => _('Enter a valid expiry (MM/YY)', 'Введите корректный срок (ММ/ГГ)');
  String get invalidCvv => _('CVV must be 3 digits', 'CVV должен быть из 3 цифр');
  String get enterCardholderName => _('Enter the cardholder name', 'Введите имя держателя карты');
  // Payments (Payme / Click)
  String get payWithPayme => _('Pay with Payme', 'Оплатить через Payme');
  String get payWithClick => _('Pay with Click', 'Оплатить через Click');
  String redirectingTo(String provider) =>
      _('Redirecting to $provider…', 'Переход на $provider…');
  String get demoPaymentNote => _(
      'Demo mode — no real charge is made.',
      'Демо-режим — реальная оплата не производится.');
  String get simulatePaymentSuccess =>
      _('Simulate successful payment ✅', 'Симулировать успешную оплату ✅');
  String get simulatePaymentFailure =>
      _('Simulate failure ❌', 'Симулировать неудачу ❌');
  String get openRealPaymentPage =>
      _('Open real payment page ↗', 'Открыть настоящую страницу оплаты ↗');
  String get couldNotOpenPayment =>
      _('Could not open the payment page', 'Не удалось открыть страницу оплаты');
  String get paymentSuccessful => _('Payment successful 🎉', 'Оплата прошла 🎉');
  String get paymentFailed => _('Payment failed', 'Оплата не прошла');
  String get tryAnotherMethod =>
      _('Payment failed — try another method.', 'Оплата не прошла — попробуйте другой способ.');
  String get paidVia => _('Paid via', 'Оплачено через');
  String get paymentPending => _('Payment pending', 'Ожидает оплаты');

  String get deliveryTime => _('Delivery time', 'Время доставки');
  String get standard => _('Standard', 'Стандарт');
  String get express => _('Express', 'Экспресс');
  String get min2030 => _('20–30 min', '20–30 мин');
  String get min1015 => _('10–15 min', '10–15 мин');
  String get items => _('items', 'шт.');

  // Dish detail
  // Home sections / search
  String get categories => _('Categories', 'Категории');
  String get searchHint =>
      _('Search tacos, pizza, sushi…', 'Поиск: тако, пицца, суши…');

  /// Translates the (English) seed promo-banner strings. Custom/unknown text is
  /// returned unchanged (promo content is data, not UI).
  String promoText(String en) => switch (en) {
        '50% OFF' => _('50% OFF', 'Скидка 50%'),
        'On your first order over \$15' =>
          _('On your first order over \$15', 'На первый заказ от \$15'),
        'Order now' => _('Order now', 'Заказать'),
        'Free Delivery' => _('Free Delivery', 'Бесплатная доставка'),
        'All weekend long, no minimum' =>
          _('All weekend long, no minimum', 'Все выходные, без минимума'),
        'Grab it' => _('Grab it', 'Забрать'),
        'Sweet Treats' => _('Sweet Treats', 'Сладости'),
        'Desserts from \$3.50 today' =>
          _('Desserts from \$3.50 today', 'Десерты от \$3.50 сегодня'),
        'See menu' => _('See menu', 'В меню'),
        _ => en,
      };

  // Restaurants
  String get restaurants => _('Restaurants', 'Рестораны');
  String get dishes => _('Dishes', 'Блюда');
  String get popularNearYou => _('Popular near you', 'Популярное рядом');
  String get popular => _('Popular', 'Популярное');
  String get allRestaurants => _('All restaurants', 'Все рестораны');
  String get fastFilter => _('Fast', 'Быстро');
  String get topRatedFilter => _('4.5+', '4.5+');
  String get seeAll => _('See all', 'Все');
  String get closed => _('Closed', 'Закрыто');
  String get open => _('Open', 'Открыто');
  String get menu => _('Menu', 'Меню');
  String get freeDelivery => _('Free delivery', 'Бесплатная доставка');
  String get noDishesYet =>
      _('No dishes here yet.', 'Здесь пока нет блюд.');
  String get noResults => _('Nothing found', 'Ничего не найдено');
  String get closedBanner =>
      _('This restaurant is closed right now.', 'Ресторан сейчас закрыт.');
  String get fromRestaurant => _('From', 'Из');

  // Cart conflict
  String get cancel => _('Cancel', 'Отмена');
  String get startNewOrder => _('Start a new order?', 'Начать новый заказ?');
  String get clearAndAdd => _('Clear & add', 'Очистить и добавить');
  String cartConflictMessage(String oldName, String newName) => _(
      'Your cart has items from $oldName. Clear it to order from $newName?',
      'В корзине блюда из «$oldName». Очистить, чтобы заказать из «$newName»?');

  // Dish detail
  String get whatsInside => _("What's inside", 'Что внутри');
  String get quantity => _('Quantity', 'Количество');
  String get addToCart => _('Add to cart', 'В корзину');
  String get added => _('Added', 'Добавлено');

  // Tracking
  String get trackOrder => _('Track Order', 'Отслеживание');
  String get yourOrder => _('Your order', 'Ваш заказ');
  String get statusPending => _('Pending', 'Ожидание');
  String get statusCooking => _('Cooking', 'Готовится');
  String get statusOnWay => _('On the way', 'В пути');
  String get statusDelivered => _('Delivered', 'Доставлено');
  String get etaArrived => _('Your order has arrived 🎉', 'Ваш заказ прибыл 🎉');
  String get etaArriving => _('Marco is arriving in ~8 min', 'Марко приедет через ~8 мин');
  String get etaCooking => _('Your food is being cooked!', 'Ваше блюдо готовится!');
  String get etaConfirming => _('Confirming your order…', 'Подтверждаем заказ…');
  String get noActiveOrder => _('No active order', 'Нет активного заказа');
  String get noActiveOrderHint =>
      _('Place an order and track it live here.', 'Оформите заказ, чтобы отслеживать его здесь.');
  String get yourDeliveryRider => _('Your delivery rider', 'Ваш курьер');
  String get lookingForCourier => _('Looking for a courier…', 'Ищем курьера…');
  String get couldNotCall => _('Could not start the call', 'Не удалось позвонить');

  // Courier chat (mock)
  String get chatCourierHi => _("I'm on my way! 🛵", 'Уже еду к вам! 🛵');
  String get chatCourierEta =>
      _("I'll be at your place in about 8 minutes.", 'Буду у вас примерно через 8 минут.');
  String get chatCourierAck => _('Got it, thanks! 🙌', 'Понял, спасибо! 🙌');
  String get chatReplyWaiting => _('Ok, waiting! 👍', 'Хорошо, жду! 👍');
  String get chatReplyCallMe => _('Please call me 📞', 'Позвоните мне 📞');
  String get chatReplyThanks => _('Thank you! 😊', 'Спасибо! 😊');

  // Cancel order
  String get cancelOrder => _('Cancel order', 'Отменить заказ');
  String get keepOrder => _('Keep order', 'Оставить');
  String get couldNotCancelOrder => _('Could not cancel order', 'Не удалось отменить заказ');
  String get cancelConfirm => _('Cancel this order?', 'Отменить этот заказ?');
  String get orderCancelled => _('Order cancelled', 'Заказ отменён');
  String get orderCancelledHint => _(
      'This order was cancelled. Browse the menu to order again.',
      'Этот заказ отменён. Откройте меню, чтобы заказать снова.');

  // History
  String get couldntLoadOrders => _("Couldn't load your orders.", 'Не удалось загрузить заказы.');
  String get noOrdersYet => _(
      'No orders yet — your placed orders will appear here.',
      'Заказов пока нет — здесь появятся ваши заказы.');

  // Map picker
  String get detectingLocation => _('Detecting location…', 'Определяем местоположение…');
  String get dragMapToPick =>
      _('Drag the map to pick an address', 'Двигайте карту, чтобы выбрать адрес');
  String get confirmAddress => _('Confirm address', 'Подтвердить адрес');
  String get locationOffTitle => _('Location is off', 'Геолокация выключена');
  String get locationDeniedTitle => _('No location access', 'Нет доступа к геолокации');
  String get locationOffHint => _(
      'Turn on location on your device to pick an address on the map.',
      'Включите геолокацию на устройстве, чтобы выбрать адрес на карте.');
  String get locationDeniedHint => _(
      'Allow location access to pick an address on the map.',
      'Разрешите доступ к местоположению, чтобы выбрать адрес на карте.');
  String get openSettings => _('Open settings', 'Открыть настройки');

  // ---- Admin panel (web) ----
  String get adminSignInSubtitle =>
      _('Sign in with the admin account', 'Войдите под аккаунтом администратора');
  String get adminVerifyTitle => _('Verify your email', 'Подтвердите почту');
  String get adminVerifyHint => _(
      'Confirm your address to unlock admin access.',
      'Подтвердите адрес, чтобы получить доступ администратора.');
  String get adminSendVerification =>
      _('Send verification email', 'Отправить письмо для подтверждения');
  String get adminVerificationSent =>
      _('Verification email sent ✉️', 'Письмо для подтверждения отправлено ✉️');
  String get adminCouldNotSend => _('Could not send', 'Не удалось отправить');
  String get adminIveVerified => _("I've verified", 'Я подтвердил(а)');
  String get adminDishes => _('Dishes', 'Блюда');
  String get adminOrders => _('Orders', 'Заказы');
  String get adminRestaurants => _('Restaurants', 'Рестораны');
  String get adminNewRestaurant => _('New restaurant', 'Новый ресторан');
  String get adminCouldntLoadRestaurants =>
      _("Couldn't load restaurants.", 'Не удалось загрузить рестораны.');
  String get adminNoRestaurants =>
      _('No restaurants yet — add your first one.', 'Ресторанов пока нет — добавьте первый.');
  String get adminDeleteRestaurant => _('Delete restaurant', 'Удалить ресторан');
  String adminRemoveRestaurant(String name) =>
      _('Remove “$name”?', 'Удалить «$name»?');
  String get adminAddRestaurant => _('Add restaurant', 'Добавить ресторан');
  String get adminEditRestaurant => _('Edit restaurant', 'Редактировать ресторан');
  String get adminHintDeliveryTime =>
      _('Delivery time (e.g. 20–30 min)', 'Время доставки (напр. 20–30 мин)');
  String get adminHintDeliveryFee =>
      _('Delivery fee (0 = free)', 'Доставка (0 = бесплатно)');
  String get adminRestaurant => _('Restaurant', 'Ресторан');
  String get adminAllRestaurants => _('All restaurants', 'Все рестораны');
  String get adminSelectRestaurant => _('Select a restaurant', 'Выберите ресторан');
  String get adminHintCategories =>
      _('Categories (comma-separated)', 'Категории (через запятую)');
  String get adminOpenForOrders => _('Open for orders', 'Открыт для заказов');
  String get adminRestaurantValidation =>
      _('ID and name are required.', 'Нужны ID и название.');
  String get adminNewDish => _('New dish', 'Новое блюдо');
  String get adminCouldntLoadDishes =>
      _("Couldn't load dishes.", 'Не удалось загрузить блюда.');
  String get adminNoDishes =>
      _('No dishes yet — add your first one.', 'Блюд пока нет — добавьте первое.');
  String get adminEdit => _('Edit', 'Изменить');
  String get adminDelete => _('Delete', 'Удалить');
  String get adminDeleteDish => _('Delete dish', 'Удалить блюдо');
  String adminRemoveFromMenu(String name) =>
      _('Remove “$name” from the menu?', 'Убрать «$name» из меню?');
  String get adminCancel => _('Cancel', 'Отмена');
  String get adminAddDish => _('Add dish', 'Добавить блюдо');
  String get adminEditDish => _('Edit dish', 'Редактировать блюдо');
  String get adminAdd => _('Add', 'Добавить');
  String get adminSave => _('Save', 'Сохранить');
  String get adminHintId => _('ID (e.g. tacos)', 'ID (напр. tacos)');
  String get adminHintName => _('Name', 'Название');
  String get adminHintEmoji => _('Emoji', 'Эмодзи');
  String get adminHintCategory => _('Category', 'Категория');
  String get adminHintPrice => _('Price', 'Цена');
  String get adminHintRating => _('Rating', 'Рейтинг');
  String get adminHintDescription => _('Description', 'Описание');
  String get adminHintImageUrl =>
      _('Image URL (optional)', 'URL картинки (необязательно)');
  String get adminUpload => _('Upload', 'Загрузить');
  String get adminHintColor =>
      _('Colour hex (e.g. FFE0D2)', 'Цвет hex (напр. FFE0D2)');
  String get adminValidationRequired => _(
      'ID, name and a numeric price are required.',
      'Нужны ID, название и числовая цена.');
  String get adminPermissionDenied =>
      _('Permission denied — admin only.', 'Доступ запрещён — только для админа.');
  String get adminCouldNotOpenPicker =>
      _('Could not open the file picker.', 'Не удалось открыть выбор файла.');
  String get adminCouldNotReadFile =>
      _('Could not read the selected file.', 'Не удалось прочитать выбранный файл.');
  String get adminCouldntLoadOrders =>
      _("Couldn't load orders.", 'Не удалось загрузить заказы.');
  String get adminNoOrders => _('No orders yet.', 'Заказов пока нет.');
  String get adminSignOut => _('Sign out', 'Выйти');
  String get adminItems => _('items', 'шт.');
  String get adminSeedData => _('Seed demo data', 'Залить демо-данные');
  String get adminSeedConfirm => _(
      'Overwrite the catalog with demo data? This replaces the current dishes and promos, and adds the demo restaurants.',
      'Перезаписать каталог демо-данными? Это заменит текущие блюда и промо и добавит демо-рестораны.');
  String get adminSeedDone => _('Demo data seeded ✓', 'Демо-данные залиты ✓');
  String get adminSeedFailed => _('Seeding failed', 'Не удалось залить данные');

  /// Localized order-status label for the admin badges / buttons.
  String orderStatusText(String status) => switch (status) {
        'placed' => _('Order placed', 'Заказ создан'),
        'cooking' => _('Cooking', 'Готовится'),
        'delivering' => _('On the way', 'В пути'),
        'delivered' => _('Delivered', 'Доставлено'),
        'cancelled' => _('Cancelled', 'Отменён'),
        _ => status,
      };
}
