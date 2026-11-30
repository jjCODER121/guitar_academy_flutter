import '../../domain/enums.dart';

/// Строки интерфейса и документа. Ключа нет в таджикском — берётся русский.
class S {
  final String code; // ru | tg
  final Map<String, String> _m;
  const S._(this.code, this._m);

  static S forCode(String code) => code == 'tg' ? const S._('tg', _tg) : const S._('ru', _ru);

  String _t(String k) => _m[k] ?? _ru[k] ?? k;
  String t(String k) => _t(k);

  // --- общее
  String get appTitle => _t('appTitle');
  String get estimates => _t('estimates');
  String get catalog => _t('catalog');
  String get clients => _t('clients');
  String get profile => _t('profile');
  String get save => _t('save');
  String get cancel => _t('cancel');
  String get delete => _t('delete');
  String get edit => _t('edit');
  String get add => _t('add');
  String get ok => _t('ok');
  String get rename => _t('rename');
  String get nothingFound => _t('nothingFound');
  String get deleteConfirm => _t('deleteConfirm');
  String get required => _t('required');
  String get invalidNumber => _t('invalidNumber');
  String get all => _t('all');
  String get saved => _t('saved');
  String get duplicate => _t('duplicate');

  String status(EstimateStatus st) => _t('st_${st.name}');
  String kind(ItemKind k) => _t('kind_${k.name}');

  // --- мои сметы
  String get myEstimates => _t('myEstimates');
  String get searchEstimates => _t('searchEstimates');
  String get newEstimate => _t('newEstimate');
  String get emptyEstimates => _t('emptyEstimates');
  String positions(int n) => code == 'tg' ? '$n мавқеъ' : '$n ${_plural(n, 'позиция', 'позиции', 'позиций')}';
  String roomsCount(int n) => code == 'tg' ? '$n ҳуҷра' : '$n ${_plural(n, 'комната', 'комнаты', 'комнат')}';

  // --- смета
  String get estimateNo => _t('estimateNo');
  String get addRoom => _t('addRoom');
  String get roomName => _t('roomName');
  String get addLine => _t('addLine');
  String get legendPart => _t('legendPart');
  String get legendService => _t('legendService');
  String get workSuffix => _t('workSuffix');
  String get materials => _t('materials');
  String get work => _t('work');
  String get extrasShort => _t('extrasShort');
  String get extras => _t('extras');
  String get total => _t('total');
  String get totalsAndPdf => _t('totalsAndPdf');
  String get client => _t('client');
  String get clientPhone => _t('clientPhone');
  String get object => _t('object');
  String get address => _t('address');
  String get date => _t('date');
  String get headerEdit => _t('headerEdit');
  String get emptyRoom => _t('emptyRoom');
  String get pickClient => _t('pickClient');
  String get workTerm => _t('workTerm');
  String get workTermHint => _t('workTermHint');
  String get statusLabel => _t('statusLabel');
  String get qty => _t('qty');
  String get name => _t('name');
  String get description => _t('description');
  String get unit => _t('unit');

  // --- добавить позицию
  String get addTitle => _t('addTitle');
  String get searchHint => _t('searchHint');
  String found(int n, String room) => code == 'tg' ? 'Ёфт шуд $n · ба «$room»' : 'Найдено $n · в комнату «$room»';
  String get partPrice => _t('partPrice');
  String get servicePrice => _t('servicePrice');
  String priceFrom(String d) => code == 'tg' ? 'Нарх аз $d' : 'Цена от $d';
  String get priceOld => _t('priceOld');
  String get savesToCatalog => _t('savesToCatalog');
  String get addToEstimate => _t('addToEstimate');
  String get createOwn => _t('createOwn');
  String get partWord => _t('partWord');
  String get serviceWord => _t('serviceWord');
  String get works => _t('works');

  // --- итоги
  String get totalsTitle => _t('totalsTitle');
  String get docKind => _t('docKind');
  String docKindTitle(DocKind k) => _t('doc_${k.name}');
  String docKindSub(DocKind k) => _t('docSub_${k.name}');
  String get discount => _t('discount');
  String get toPay => _t('toPay');
  String get advance => _t('advance');
  String get remainder => _t('remainder');
  String get docWithLogo => _t('docWithLogo');
  String get docWithLogoSub => _t('docWithLogoSub');
  String get openPreview => _t('openPreview');
  String get taxiSeparate => _t('taxiSeparate');
  String get taxiSeparateHint => _t('taxiSeparateHint');
  String get viewDocument => _t('viewDocument');
  String get checkFirst => _t('checkFirst');

  // --- просмотр
  String get previewTitle => _t('previewTitle');
  String page(int i, int n) => code == 'tg' ? 'Саҳ. $i аз $n' : 'Стр. $i из $n';
  String get allRight => _t('allRight');
  String get download => _t('download');
  String get send => _t('send');
  String get downloadAs => _t('downloadAs');
  String savedTo(String where) => code == 'tg' ? 'Нигоҳ дошта шуд: $where' : 'Сохранено: $where';

  // --- профиль
  String get profileTitle => _t('profileTitle');
  String get profileSub => _t('profileSub');
  String get logo => _t('logo');
  String get logoHint => _t('logoHint');
  String get replace => _t('replace');
  String get remove => _t('remove');
  String get about => _t('about');
  String get company => _t('company');
  String get slogan => _t('slogan');
  String get services => _t('services');
  String get masterName => _t('masterName');
  String get contacts => _t('contacts');
  String get phone => _t('phone');
  String get messenger => _t('messenger');
  String get workshop => _t('workshop');
  String get docSettings => _t('docSettings');
  String get currency => _t('currency');
  String get currencyShort => _t('currencyShort');
  String get priceDays => _t('priceDays');
  String get warranty => _t('warranty');
  String get advanceDefault => _t('advanceDefault');
  String get footer => _t('footer');
  String get headerPreview => _t('headerPreview');
  String get backup => _t('backup');
  String get backupCreate => _t('backupCreate');
  String get backupRestore => _t('backupRestore');
  String get restoreWarning => _t('restoreWarning');
  String get restoreDone => _t('restoreDone');
  String get backupError => _t('backupError');
  String get language => _t('language');
  String get theme => _t('theme');
  String get themeSystem => _t('themeSystem');
  String get themeLight => _t('themeLight');
  String get themeDark => _t('themeDark');
  String get crop => _t('crop');
  String get noCrop => _t('noCrop');
  String get cropHint => _t('cropHint');

  // --- каталог
  String get perUnit => _t('perUnit');
  String get importExcel => _t('importExcel');
  String get exportExcel => _t('exportExcel');
  String imported(int n) => code == 'tg' ? 'Ворид шуд: $n' : 'Импортировано: $n';
  String get newItem => _t('newItem');
  String get category => _t('category');
  String get brand => _t('brand');
  String get model => _t('model');
  String get size => _t('size');
  String get purpose => _t('purpose');
  String get photo => _t('photo');
  String get camera => _t('camera');
  String get gallery => _t('gallery');
  String get isTaxi => _t('isTaxi');
  String get type => _t('type');
  String get priceDate => _t('priceDate');

  // --- клиенты
  String get newClient => _t('newClient');
  String get note => _t('note');
  String get noEstimatesYet => _t('noEstimatesYet');

  // --- документ
  String pdfTitle(DocKind k) => _t('pdf_${k.name}');
  String get pdfFrom => _t('pdfFrom');
  String get customer => _t('customer');
  String get tel => _t('tel');
  String get colNo => '№';
  String get colName => _t('colName');
  String get colUnit => _t('colUnit');
  String get colQty => _t('colQty');
  String get colPart => _t('colPart');
  String get colService => _t('colService');
  String get colSum => _t('colSum');
  String roomTotal(String room) => '${_t('roomTotal')}: ${room.toLowerCase()}';
  String get conditions => _t('conditions');
  String get totalToPay => _t('totalToPay');
  String get totalParts => _t('totalParts');
  String get workNotIncluded => _t('workNotIncluded');
  String advanceN(int p) => '${_t('advance')} $p%';
  String get master => _t('master');
  String get signature => _t('signature');
  String get fileWord => _t('fileWord');
  String get continued => _t('continued');
  String get condTemplate => _t('condTemplate');
  String get condTemplateHint => _t('condTemplateHint');
  String get addCondition => _t('addCondition');
  String get ownCondition => _t('ownCondition');
  String get condition => _t('condition');
  String get condTemplateNote => _t('condTemplateNote');
  String get signatures => _t('signatures');
  String get signNone => _t('signNone');
  String get signLines => _t('signLines');
  String get signMine => _t('signMine');
  String get stamp => _t('stamp');
  String get customerSignature => _t('customerSignature');
  String get mySignature => _t('mySignature');
  String get myStamp => _t('myStamp');
  String get draw => _t('draw');
  String get fromPhoto => _t('fromPhoto');
  String get clear => _t('clear');
  String get undo => _t('undo');
  String get signHere => _t('signHere');
  String get colorNavy => _t('colorNavy');
  String get colorBlack => _t('colorBlack');
  String get colorOriginal => _t('colorOriginal');
  String get signProtection => _t('signProtection');
  String get protNone => _t('protNone');
  String get protDevice => _t('protDevice');
  String get protPin => _t('protPin');
  String get setPin => _t('setPin');
  String get enterPin => _t('enterPin');
  String get wrongPin => _t('wrongPin');
  String get authReason => _t('authReason');
  String get authFailed => _t('authFailed');
  String get noSignature => _t('noSignature');
  String get signAtCustomer => _t('signAtCustomer');
  String get signedLabel => _t('signedLabel');
  String get lockedBanner => _t('lockedBanner');
  String get newVersion => _t('newVersion');
  String get processing => _t('processing');
  String get cropFrame => _t('cropFrame');
  String get inkHint => _t('inkHint');
  String get storedLocally => _t('storedLocally');
  String get customerSigns => _t('customerSigns');
  String get customerSignedNow => _t('customerSignedNow');
  List<String> get defaultConditions => code == 'tg'
      ? const ['Нархҳо {срок_цен} рӯз эътибор доранд', 'Кафолат ба корҳо: {гарантия} моҳ', 'Ҳамаи маблағҳо бо сомонӣ нишон дода шудаанд']
      : const ['Цены действительны {срок_цен} дней', 'Гарантия на работы: {гарантия} месяцев', 'Все суммы указаны в сомони'];

  String get extrasSection => _t('extrasSection');

  static String _plural(int n, String one, String few, String many) {
    final m10 = n % 10, m100 = n % 100;
    if (m10 == 1 && m100 != 11) return one;
    if (m10 >= 2 && m10 <= 4 && (m100 < 12 || m100 > 14)) return few;
    return many;
  }
}

const _ru = <String, String>{
  'appTitle': 'Смета-мастер',
  'estimates': 'Сметы',
  'catalog': 'Каталог',
  'clients': 'Клиенты',
  'profile': 'Профиль',
  'save': 'Сохранить',
  'cancel': 'Отмена',
  'delete': 'Удалить',
  'edit': 'Изменить',
  'add': 'Добавить',
  'ok': 'Готово',
  'rename': 'Переименовать',
  'nothingFound': 'Ничего не найдено',
  'deleteConfirm': 'Удалить безвозвратно?',
  'required': 'Заполните поле',
  'invalidNumber': 'Неверное число',
  'all': 'Все',
  'saved': 'Сохранено',
  'duplicate': 'Копия сметы',
  'st_draft': 'Черновик',
  'st_sent': 'Отправлена',
  'st_approved': 'Согласована',
  'st_inWork': 'В работе',
  'st_closed': 'Закрыта',
  'kind_part': 'Деталь',
  'kind_work': 'Работа',
  'kind_extra': 'Доп. расход',
  'myEstimates': 'Мои сметы',
  'searchEstimates': 'Клиент, адрес, №',
  'newEstimate': 'Новая смета',
  'emptyEstimates': 'Смет пока нет.\nНажмите «Новая смета».',
  'estimateNo': 'Смета №',
  'addRoom': '+ Комната',
  'roomName': 'Название комнаты',
  'addLine': 'Добавить позицию',
  'legendPart': 'Деталь',
  'legendService': 'Услуга (работа)',
  'workSuffix': 'работа',
  'materials': 'Материалы',
  'work': 'Работа',
  'extrasShort': 'Доп.',
  'extras': 'Доп. расходы',
  'total': 'Итого',
  'totalsAndPdf': 'Итоги и PDF',
  'client': 'Заказчик',
  'clientPhone': 'Телефон',
  'object': 'Объект',
  'address': 'Адрес',
  'date': 'Дата',
  'headerEdit': 'Заказчик и объект',
  'emptyRoom': 'В комнате пока пусто',
  'pickClient': 'Выбрать из клиентов',
  'workTerm': 'Срок работ',
  'workTermHint': '4–5 рабочих дней',
  'statusLabel': 'Статус',
  'qty': 'Количество',
  'name': 'Название',
  'description': 'Описание',
  'unit': 'Ед.',
  'addTitle': 'Добавить позицию',
  'searchHint': 'Название, марка, размер…',
  'partPrice': 'Цена детали',
  'servicePrice': 'Цена услуги',
  'priceOld': 'цена старше 30 дней — уточните',
  'savesToCatalog': 'новая цена сохранится в каталог',
  'addToEstimate': 'Добавить в смету',
  'createOwn': 'Создать свою позицию',
  'partWord': 'деталь',
  'serviceWord': 'услуга',
  'works': 'Работы',
  'totalsTitle': 'Итоги и отправка',
  'docKind': 'Вид документа',
  'doc_full': 'Детали + услуги',
  'doc_partsOnly': 'Только детали',
  'docSub_full': 'с оплатой работы',
  'docSub_partsOnly': 'без оплаты услуг',
  'discount': 'Скидка',
  'toPay': 'К оплате',
  'advance': 'Аванс',
  'remainder': 'Остаток после работ',
  'docWithLogo': 'Документ с логотипом',
  'docWithLogoSub': 'A4 · таблица по комнатам · деталь и услуга отдельно · подписи',
  'openPreview': 'Открыть просмотр',
  'taxiSeparate': 'Такси отдельной строкой',
  'taxiSeparateHint': 'Выключено — такси не входит в документ',
  'viewDocument': 'Посмотреть документ',
  'checkFirst': 'Сначала проверьте документ, потом скачайте или отправьте',
  'previewTitle': 'Просмотр документа',
  'allRight': 'Всё верно? Скачайте или отправьте',
  'download': 'Скачать',
  'send': 'Отправить',
  'downloadAs': 'Скачать как',
  'profileTitle': 'Профиль и документ',
  'profileSub': 'Эти данные попадают в шапку сметы',
  'logo': 'Логотип',
  'logoHint': 'PNG или JPG, лучше квадратный, от 500×500',
  'replace': 'Заменить',
  'remove': 'Убрать',
  'about': 'О ФИРМЕ',
  'company': 'Название фирмы',
  'slogan': 'Слоган',
  'services': 'Описание услуг',
  'masterName': 'Имя мастера',
  'contacts': 'КОНТАКТЫ',
  'phone': 'Телефон',
  'messenger': 'Telegram / WhatsApp',
  'workshop': 'Адрес / мастерская',
  'docSettings': 'НАСТРОЙКИ ДОКУМЕНТА',
  'currency': 'Валюта',
  'currencyShort': 'Сокращение',
  'priceDays': 'Цены действуют, дней',
  'warranty': 'Гарантия, мес.',
  'advanceDefault': 'Аванс по умолч., %',
  'footer': 'Текст внизу документа',
  'headerPreview': 'ТАК ВЫГЛЯДИТ ШАПКА',
  'backup': 'РЕЗЕРВНАЯ КОПИЯ',
  'backupCreate': 'Сохранить копию в файл',
  'backupRestore': 'Восстановить из файла',
  'restoreWarning': 'Все текущие данные заменятся данными из файла. Продолжить?',
  'restoreDone': 'Данные восстановлены',
  'backupError': 'Файл повреждён или это не копия Смета-мастера',
  'language': 'ЯЗЫК',
  'theme': 'ТЕМА',
  'themeSystem': 'Как в системе',
  'themeLight': 'Светлая',
  'themeDark': 'Тёмная',
  'crop': 'Обрезать',
  'noCrop': 'Без обрезки',
  'cropHint': 'Двигайте и масштабируйте логотип двумя пальцами',
  'perUnit': 'Итого за ед.',
  'importExcel': 'Импорт из Excel',
  'exportExcel': 'Экспорт в Excel',
  'newItem': 'Новая позиция',
  'category': 'Категория',
  'brand': 'Марка',
  'model': 'Модель',
  'size': 'Размер / диаметр',
  'purpose': 'Назначение',
  'photo': 'Фото',
  'camera': 'Камера',
  'gallery': 'Галерея',
  'isTaxi': 'Это такси',
  'type': 'Тип',
  'priceDate': 'Дата цены',
  'newClient': 'Новый клиент',
  'note': 'Заметка',
  'noEstimatesYet': 'Смет у клиента пока нет',
  'pdf_full': 'СМЕТА',
  'pdf_partsOnly': 'СМЕТА НА ДЕТАЛИ',
  'pdfFrom': 'от',
  'customer': 'Заказчик',
  'tel': 'Тел.',
  'colName': 'Наименование и описание',
  'colUnit': 'Ед.',
  'colQty': 'Кол-во',
  'colPart': 'Цена детали',
  'colService': 'Цена услуги',
  'colSum': 'Сумма',
  'roomTotal': 'Итого',
  'conditions': 'Условия',
  'totalToPay': 'ИТОГО К ОПЛАТЕ',
  'totalParts': 'ИТОГО ЗА ДЕТАЛИ',
  'workNotIncluded': 'Стоимость работ не включена',
  'master': 'Мастер',
  'signature': 'подпись',
  'fileWord': 'Смета',
  'continued': 'продолжение',
  'extrasSection': 'Дополнительные расходы',
  'condTemplate': 'ШАБЛОН УСЛОВИЙ',
  'condTemplateHint': 'Подстановки: {срок_цен}, {гарантия}, {аванс}, {срок_работ}. Пункты можно перетаскивать.',
  'addCondition': '+ Пункт',
  'ownCondition': '+ Своё условие (только для этой сметы)',
  'condition': 'Условие',
  'condTemplateNote': 'Пункты из шаблона профиля. Выключение действует только на эту смету.',
  'signatures': 'Подписи',
  'signNone': 'Без подписей',
  'signLines': 'Пустые линии',
  'signMine': 'С моей подписью',
  'stamp': 'Печать',
  'customerSignature': 'Подпись заказчика',
  'mySignature': 'МОЯ ПОДПИСЬ',
  'myStamp': 'ПЕЧАТЬ',
  'draw': 'Нарисовать',
  'fromPhoto': 'Фото / галерея',
  'clear': 'Очистить',
  'undo': 'Шаг назад',
  'signHere': 'Распишитесь пальцем в рамке',
  'colorNavy': 'Тёмно-синий',
  'colorBlack': 'Чёрный',
  'colorOriginal': 'Как на фото',
  'signProtection': 'ЗАЩИТА ПОДПИСИ',
  'protNone': 'Без защиты',
  'protDevice': 'Отпечаток / PIN телефона',
  'protPin': 'PIN приложения',
  'setPin': 'Задайте PIN (4–6 цифр)',
  'enterPin': 'Введите PIN',
  'wrongPin': 'Неверный PIN',
  'authReason': 'Подтвердите вставку вашей подписи в смету',
  'authFailed': 'Подтверждение не пройдено',
  'noSignature': 'Сначала добавьте подпись в профиле',
  'signAtCustomer': 'Подписать у заказчика',
  'signedLabel': 'Подписано',
  'lockedBanner': 'Смета подписана заказчиком. Изменения — только в новой версии.',
  'newVersion': 'Новая версия',
  'processing': 'Обработка…',
  'cropFrame': 'Подрежьте рамкой: двигайте и масштабируйте двумя пальцами',
  'inkHint': 'Фон убран, подпись перекрашена. Выберите цвет:',
  'storedLocally': 'Подпись и печать хранятся только в приложении',
  'customerSigns': 'Заказчик расписывается',
  'customerSignedNow': 'Подписано заказчиком — смета согласована',
};

const _tg = <String, String>{
  'estimates': 'Сметаҳо',
  'catalog': 'Каталог',
  'clients': 'Мизоҷон',
  'profile': 'Профил',
  'save': 'Нигоҳ доштан',
  'cancel': 'Бекор',
  'delete': 'Нест кардан',
  'edit': 'Тағйир',
  'add': 'Илова',
  'ok': 'Тайёр',
  'rename': 'Иваз кардани ном',
  'nothingFound': 'Чизе ёфт нашуд',
  'deleteConfirm': 'Комилан нест карда шавад?',
  'required': 'Майдонро пур кунед',
  'invalidNumber': 'Рақами нодуруст',
  'all': 'Ҳама',
  'saved': 'Нигоҳ дошта шуд',
  'duplicate': 'Нусхаи смета',
  'st_draft': 'Сиёҳнавис',
  'st_sent': 'Фиристода шуд',
  'st_approved': 'Мувофиқа шуд',
  'st_inWork': 'Дар кор',
  'st_closed': 'Пӯшида',
  'kind_part': 'Қисм',
  'kind_work': 'Кор',
  'kind_extra': 'Хароҷоти иловагӣ',
  'myEstimates': 'Сметаҳои ман',
  'searchEstimates': 'Мизоҷ, суроға, №',
  'newEstimate': 'Сметаи нав',
  'emptyEstimates': 'Ҳоло смета нест.\n«Сметаи нав»-ро пахш кунед.',
  'addRoom': '+ Ҳуҷра',
  'roomName': 'Номи ҳуҷра',
  'addLine': 'Илова кардани мавқеъ',
  'legendPart': 'Қисм',
  'legendService': 'Хизмат (кор)',
  'workSuffix': 'кор',
  'materials': 'Маводҳо',
  'work': 'Кор',
  'extrasShort': 'Илов.',
  'extras': 'Хароҷоти иловагӣ',
  'total': 'Ҳамагӣ',
  'totalsAndPdf': 'Ҷамъбаст ва PDF',
  'client': 'Фармоишгар',
  'clientPhone': 'Телефон',
  'object': 'Объект',
  'address': 'Суроға',
  'date': 'Сана',
  'headerEdit': 'Фармоишгар ва объект',
  'emptyRoom': 'Дар ҳуҷра ҳоло холӣ аст',
  'pickClient': 'Аз мизоҷон интихоб кардан',
  'workTerm': 'Мӯҳлати корҳо',
  'workTermHint': '4–5 рӯзи корӣ',
  'statusLabel': 'Ҳолат',
  'qty': 'Миқдор',
  'name': 'Ном',
  'description': 'Тавсиф',
  'unit': 'Воҳ.',
  'addTitle': 'Илова кардани мавқеъ',
  'searchHint': 'Ном, тамға, андоза…',
  'partPrice': 'Нархи қисм',
  'servicePrice': 'Нархи хизмат',
  'priceOld': 'нарх аз 30 рӯз кӯҳна аст — аниқ кунед',
  'savesToCatalog': 'нархи нав дар каталог нигоҳ дошта мешавад',
  'addToEstimate': 'Ба смета илова кардан',
  'createOwn': 'Мавқеи худро сохтан',
  'partWord': 'қисм',
  'serviceWord': 'хизмат',
  'works': 'Корҳо',
  'totalsTitle': 'Ҷамъбаст ва фиристодан',
  'docKind': 'Намуди ҳуҷҷат',
  'doc_full': 'Қисмҳо + хизматҳо',
  'doc_partsOnly': 'Танҳо қисмҳо',
  'docSub_full': 'бо пардохти кор',
  'docSub_partsOnly': 'бе пардохти хизматҳо',
  'discount': 'Тахфиф',
  'toPay': 'Барои пардохт',
  'advance': 'Пешпардохт',
  'remainder': 'Боқимонда пас аз кор',
  'docWithLogo': 'Ҳуҷҷат бо логотип',
  'docWithLogoSub': 'A4 · ҷадвал аз рӯи ҳуҷраҳо · қисм ва хизмат алоҳида · имзоҳо',
  'openPreview': 'Кушодани намоиш',
  'taxiSeparate': 'Такси дар сатри алоҳида',
  'taxiSeparateHint': 'Хомӯш — такси ба ҳуҷҷат дохил намешавад',
  'viewDocument': 'Дидани ҳуҷҷат',
  'checkFirst': 'Аввал ҳуҷҷатро санҷед, баъд боргирӣ кунед ё фиристед',
  'previewTitle': 'Намоиши ҳуҷҷат',
  'allRight': 'Ҳама дуруст? Боргирӣ кунед ё фиристед',
  'download': 'Боргирӣ',
  'send': 'Фиристодан',
  'downloadAs': 'Боргирӣ ҳамчун',
  'profileTitle': 'Профил ва ҳуҷҷат',
  'profileSub': 'Ин маълумот ба сарлавҳаи смета дохил мешавад',
  'logo': 'Логотип',
  'logoHint': 'PNG ё JPG, беҳтар мураббаъ, аз 500×500',
  'replace': 'Иваз кардан',
  'remove': 'Тоза кардан',
  'about': 'ДАР БОРАИ ШИРКАТ',
  'company': 'Номи ширкат',
  'slogan': 'Шиор',
  'services': 'Тавсифи хизматҳо',
  'masterName': 'Номи устод',
  'contacts': 'ТАМОС',
  'phone': 'Телефон',
  'messenger': 'Telegram / WhatsApp',
  'workshop': 'Суроға / устохона',
  'docSettings': 'ТАНЗИМОТИ ҲУҶҶАТ',
  'currency': 'Асъор',
  'currencyShort': 'Ихтисор',
  'priceDays': 'Мӯҳлати нархҳо, рӯз',
  'warranty': 'Кафолат, моҳ',
  'advanceDefault': 'Пешпардохт, %',
  'footer': 'Матн дар поёни ҳуҷҷат',
  'headerPreview': 'САРЛАВҲА ЧУНИН МЕНАМОЯД',
  'backup': 'НУСХАИ ЭҲТИЁТӢ',
  'backupCreate': 'Нусхаро ба файл нигоҳ доштан',
  'backupRestore': 'Аз файл барқарор кардан',
  'restoreWarning': 'Ҳамаи маълумоти ҷорӣ бо маълумоти файл иваз мешавад. Идома диҳем?',
  'restoreDone': 'Маълумот барқарор шуд',
  'backupError': 'Файл вайрон аст ё нусхаи Смета-мастер нест',
  'language': 'ЗАБОН',
  'theme': 'МАВЗӮЪ',
  'themeSystem': 'Мисли система',
  'themeLight': 'Равшан',
  'themeDark': 'Торик',
  'crop': 'Буридан',
  'noCrop': 'Бе буридан',
  'cropHint': 'Логотипро бо ду ангушт ҳаракат ва калон кунед',
  'perUnit': 'Ҳамагӣ барои воҳид',
  'importExcel': 'Воридот аз Excel',
  'exportExcel': 'Содирот ба Excel',
  'newItem': 'Мавқеи нав',
  'category': 'Категория',
  'brand': 'Тамға',
  'model': 'Модел',
  'size': 'Андоза / диаметр',
  'purpose': 'Таъинот',
  'photo': 'Акс',
  'camera': 'Камера',
  'gallery': 'Галерея',
  'isTaxi': 'Ин такси аст',
  'type': 'Навъ',
  'priceDate': 'Санаи нарх',
  'newClient': 'Мизоҷи нав',
  'note': 'Эзоҳ',
  'noEstimatesYet': 'Мизоҷ ҳоло смета надорад',
  'pdf_full': 'СМЕТА',
  'pdf_partsOnly': 'СМЕТА БАРОИ ҚИСМҲО',
  'pdfFrom': 'аз',
  'customer': 'Фармоишгар',
  'tel': 'Тел.',
  'colName': 'Номгӯй ва тавсиф',
  'colUnit': 'Воҳ.',
  'colQty': 'Миқдор',
  'colPart': 'Нархи қисм',
  'colService': 'Нархи хизмат',
  'colSum': 'Маблағ',
  'roomTotal': 'Ҳамагӣ',
  'conditions': 'Шартҳо',
  'totalToPay': 'ҲАМАГӢ БАРОИ ПАРДОХТ',
  'totalParts': 'ҲАМАГӢ БАРОИ ҚИСМҲО',
  'workNotIncluded': 'Арзиши корҳо дохил нест',
  'master': 'Устод',
  'signature': 'имзо',
  'fileWord': 'Смета',
  'continued': 'идома',
  'extrasSection': 'Хароҷоти иловагӣ',
  'condTemplate': 'ҚОЛАБИ ШАРТҲО',
  'condTemplateHint': 'Ивазкунӣ: {срок_цен}, {гарантия}, {аванс}, {срок_работ}. Бандҳоро кашида ҷой иваз кунед.',
  'addCondition': '+ Банд',
  'ownCondition': '+ Шарти худ (танҳо барои ин смета)',
  'condition': 'Шарт',
  'condTemplateNote': 'Бандҳо аз қолаби профил. Хомӯшкунӣ танҳо барои ин смета.',
  'signatures': 'Имзоҳо',
  'signNone': 'Бе имзо',
  'signLines': 'Хатҳои холӣ',
  'signMine': 'Бо имзои ман',
  'stamp': 'Мӯҳр',
  'customerSignature': 'Имзои фармоишгар',
  'mySignature': 'ИМЗОИ МАН',
  'myStamp': 'МӮҲР',
  'draw': 'Кашидан',
  'fromPhoto': 'Акс / галерея',
  'clear': 'Тоза кардан',
  'undo': 'Як қадам ақиб',
  'signHere': 'Дар чорчӯба бо ангушт имзо гузоред',
  'colorNavy': 'Кабуди торик',
  'colorBlack': 'Сиёҳ',
  'colorOriginal': 'Мисли акс',
  'signProtection': 'ҲИФЗИ ИМЗО',
  'protNone': 'Бе ҳифз',
  'protDevice': 'Изи ангушт / PIN-и телефон',
  'protPin': 'PIN-и барнома',
  'setPin': 'PIN гузоред (4–6 рақам)',
  'enterPin': 'PIN-ро ворид кунед',
  'wrongPin': 'PIN нодуруст',
  'authReason': 'Гузоштани имзои худро тасдиқ кунед',
  'authFailed': 'Тасдиқ нашуд',
  'noSignature': 'Аввал имзоро дар профил илова кунед',
  'signAtCustomer': 'Имзои фармоишгар',
  'signedLabel': 'Имзо шуд',
  'lockedBanner': 'Смета аз ҷониби фармоишгар имзо шуд. Тағйирот — танҳо дар версияи нав.',
  'newVersion': 'Версияи нав',
  'processing': 'Коркард…',
  'cropFrame': 'Бо чорчӯба буред: бо ду ангушт ҳаракат ва калон кунед',
  'inkHint': 'Замина тоза шуд. Рангро интихоб кунед:',
  'storedLocally': 'Имзо ва мӯҳр танҳо дар барнома нигоҳ дошта мешаванд',
  'customerSigns': 'Фармоишгар имзо мегузорад',
  'customerSignedNow': 'Фармоишгар имзо гузошт — смета мувофиқа шуд',
};
