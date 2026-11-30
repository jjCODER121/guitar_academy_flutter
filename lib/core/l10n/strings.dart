import 'package:flutter/widgets.dart';

import '../../domain/enums.dart';

/// Строки интерфейса. Абстрактный класс + реализация на каждый язык:
/// компилятор не даст забыть перевод.
abstract class S {
  const S();

  static S forCode(String code) => code == 'tg' ? const _Tg() : const _Ru();

  static const supported = [Locale('ru'), Locale('tg')];

  /// 'ru' | 'tg'
  String get code;

  String get appTitle;
  String get estimates;
  String get catalog;
  String get works;
  String get more;
  String get profile;
  String get backup;

  // Общие
  String get save;
  String get cancel;
  String get delete;
  String get edit;
  String get add;
  String get rename;
  String get ok;
  String get search;
  String get searchHint;
  String get nothingFound;
  String get requiredField;
  String get invalidNumber;
  String get deleteConfirm;
  String get yes;
  String get no;
  String get all;

  // Смета
  String get newEstimate;
  String get estimateNo;
  String get client;
  String get clientName;
  String get clientPhone;
  String get objectAddress;
  String get estimateTitle;
  String get note;
  String get rooms;
  String get addRoom;
  String get roomName;
  String get commonRoom;
  String get material;
  String get work;
  String get expense;
  String get materials;
  String get worksSum;
  String get expenses;
  String get subtotal;
  String get discount;
  String get discountNone;
  String get discountPercent;
  String get discountAmount;
  String get advance;
  String get toPay;
  String get total;
  String get qty;
  String get price;
  String get unit;
  String get sum;
  String get name;
  String get details;
  String get status;
  String get emptyEstimates;
  String get emptyRoom;
  String get duplicate;
  String get autosaved;
  String get addExpense;
  String get addCustom;
  String get totalsAndPayment;
  String get estimateInfo;
  String get created;

  // Быстрое добавление
  String get quickAdd;
  String get frequent;
  String get suggestedWorks;
  String get added;
  String get addTo;

  // Каталог / работы
  String get category;
  String get brand;
  String get model;
  String get size;
  String get purpose;
  String get priceDate;
  String get photo;
  String get takePhoto;
  String get fromGallery;
  String get removePhoto;
  String get builtIn;
  String get custom;
  String get newPart;
  String get editPart;
  String get newWork;
  String get editWork;
  String get linkedDevices;
  String get linkCategory;
  String get linkPart;
  String get noLinks;
  String get usedIn;

  // Профиль
  String get masterName;
  String get company;
  String get phone;
  String get telegram;
  String get logo;
  String get currency;
  String get currencySymbol;
  String get language;
  String get theme;
  String get themeSystem;
  String get themeLight;
  String get themeDark;
  String get pdfFooter;
  String get pdfFooterHint;

  // Экспорт
  String get exportPdf;
  String get exportExcel;
  String get pdfTitle;
  String get date;
  String get contractor;
  String get customer;
  String get signature;
  String get itemsCount;

  // Резерв
  String get backupCreate;
  String get backupRestore;
  String get backupHint;
  String get restoreWarning;
  String get restoreDone;
  String get backupError;

  String statusLabel(EstimateStatus s);
  String kindLabel(ItemKind k);
}

class _Ru extends S {
  const _Ru();
  @override String get code => 'ru';
  @override String get appTitle => 'Смета-мастер';
  @override String get estimates => 'Сметы';
  @override String get catalog => 'Каталог';
  @override String get works => 'Работы';
  @override String get more => 'Ещё';
  @override String get profile => 'Профиль мастера';
  @override String get backup => 'Резервная копия';
  @override String get save => 'Сохранить';
  @override String get cancel => 'Отмена';
  @override String get delete => 'Удалить';
  @override String get edit => 'Изменить';
  @override String get add => 'Добавить';
  @override String get rename => 'Переименовать';
  @override String get ok => 'OK';
  @override String get search => 'Поиск';
  @override String get searchHint => 'Смеситель, кран 20, унитаз…';
  @override String get nothingFound => 'Ничего не найдено';
  @override String get requiredField => 'Обязательное поле';
  @override String get invalidNumber => 'Неверное число';
  @override String get deleteConfirm => 'Удалить безвозвратно?';
  @override String get yes => 'Да';
  @override String get no => 'Нет';
  @override String get all => 'Все';
  @override String get newEstimate => 'Новая смета';
  @override String get estimateNo => 'Смета №';
  @override String get client => 'Клиент';
  @override String get clientName => 'Имя клиента';
  @override String get clientPhone => 'Телефон клиента';
  @override String get objectAddress => 'Адрес объекта';
  @override String get estimateTitle => 'Название (объект)';
  @override String get note => 'Примечание';
  @override String get rooms => 'Комнаты';
  @override String get addRoom => 'Комната';
  @override String get roomName => 'Название комнаты';
  @override String get commonRoom => 'Общее';
  @override String get material => 'Материал';
  @override String get work => 'Работа';
  @override String get expense => 'Расход';
  @override String get materials => 'Материалы';
  @override String get worksSum => 'Работы';
  @override String get expenses => 'Доп. расходы';
  @override String get subtotal => 'Итого без скидки';
  @override String get discount => 'Скидка';
  @override String get discountNone => 'Без скидки';
  @override String get discountPercent => 'Процент, %';
  @override String get discountAmount => 'Сумма';
  @override String get advance => 'Аванс';
  @override String get toPay => 'К оплате';
  @override String get total => 'Итого';
  @override String get qty => 'Кол-во';
  @override String get price => 'Цена';
  @override String get unit => 'Ед.';
  @override String get sum => 'Сумма';
  @override String get name => 'Наименование';
  @override String get details => 'Описание';
  @override String get status => 'Статус';
  @override String get emptyEstimates => 'Смет пока нет.\nНажмите «+», чтобы создать первую.';
  @override String get emptyRoom => 'Пусто. Нажмите «+», чтобы добавить.';
  @override String get duplicate => 'Копия сметы';
  @override String get autosaved => 'Сохранено';
  @override String get addExpense => 'Доп. расход';
  @override String get addCustom => 'Своя позиция';
  @override String get totalsAndPayment => 'Скидка и аванс';
  @override String get estimateInfo => 'Клиент и объект';
  @override String get created => 'Создана';
  @override String get quickAdd => 'Быстрое добавление';
  @override String get frequent => 'Частые';
  @override String get suggestedWorks => 'Добавить работу?';
  @override String get added => 'Добавлено';
  @override String get addTo => 'В комнату';
  @override String get category => 'Категория';
  @override String get brand => 'Марка';
  @override String get model => 'Модель';
  @override String get size => 'Размер';
  @override String get purpose => 'Назначение';
  @override String get priceDate => 'Дата цены';
  @override String get photo => 'Фото';
  @override String get takePhoto => 'Камера';
  @override String get fromGallery => 'Галерея';
  @override String get removePhoto => 'Убрать фото';
  @override String get builtIn => 'Встроенная';
  @override String get custom => 'Моя';
  @override String get newPart => 'Новая деталь';
  @override String get editPart => 'Деталь';
  @override String get newWork => 'Новая работа';
  @override String get editWork => 'Работа';
  @override String get linkedDevices => 'Связанные устройства';
  @override String get linkCategory => '+ Категория';
  @override String get linkPart => '+ Деталь';
  @override String get noLinks => 'Работа не предлагается автоматически';
  @override String get usedIn => 'Использована раз';
  @override String get masterName => 'Имя мастера';
  @override String get company => 'Фирма';
  @override String get phone => 'Телефон';
  @override String get telegram => 'Telegram';
  @override String get logo => 'Логотип';
  @override String get currency => 'Валюта (код)';
  @override String get currencySymbol => 'Обозначение валюты';
  @override String get language => 'Язык';
  @override String get theme => 'Тема';
  @override String get themeSystem => 'Как в системе';
  @override String get themeLight => 'Светлая';
  @override String get themeDark => 'Тёмная';
  @override String get pdfFooter => 'Текст внизу PDF';
  @override String get pdfFooterHint => 'Гарантия 12 месяцев на работы…';
  @override String get exportPdf => 'PDF';
  @override String get exportExcel => 'Excel';
  @override String get pdfTitle => 'СМЕТА';
  @override String get date => 'Дата';
  @override String get contractor => 'Исполнитель';
  @override String get customer => 'Заказчик';
  @override String get signature => 'подпись';
  @override String get itemsCount => 'позиций';
  @override String get backupCreate => 'Создать копию и поделиться';
  @override String get backupRestore => 'Восстановить из файла';
  @override String get backupHint =>
      'В копию входят профиль, каталог, прайс работ, все сметы, логотип и фото. '
      'Сохраните файл в Telegram «Избранное» или на флешку.';
  @override String get restoreWarning => 'Все текущие данные будут заменены данными из файла. Продолжить?';
  @override String get restoreDone => 'Данные восстановлены';
  @override String get backupError => 'Файл повреждён или не является копией Смета-мастера';
  @override
  String statusLabel(EstimateStatus s) => switch (s) {
        EstimateStatus.draft => 'Черновик',
        EstimateStatus.sent => 'Отправлена',
        EstimateStatus.approved => 'Согласована',
        EstimateStatus.inWork => 'В работе',
        EstimateStatus.done => 'Выполнена',
        EstimateStatus.cancelled => 'Отменена',
      };
  @override
  String kindLabel(ItemKind k) => switch (k) {
        ItemKind.material => material,
        ItemKind.work => work,
        ItemKind.expense => expense,
      };
}

class _Tg extends S {
  const _Tg();
  @override String get code => 'tg';
  @override String get appTitle => 'Смета-мастер';
  @override String get estimates => 'Сметаҳо';
  @override String get catalog => 'Каталог';
  @override String get works => 'Корҳо';
  @override String get more => 'Боз';
  @override String get profile => 'Профили устод';
  @override String get backup => 'Нусхаи эҳтиётӣ';
  @override String get save => 'Нигоҳ доштан';
  @override String get cancel => 'Бекор';
  @override String get delete => 'Нест кардан';
  @override String get edit => 'Тағйир додан';
  @override String get add => 'Илова';
  @override String get rename => 'Иваз кардани ном';
  @override String get ok => 'OK';
  @override String get search => 'Ҷустуҷӯ';
  @override String get searchHint => 'Омехтакунак, кран 20, унитаз…';
  @override String get nothingFound => 'Чизе ёфт нашуд';
  @override String get requiredField => 'Майдони ҳатмӣ';
  @override String get invalidNumber => 'Рақами нодуруст';
  @override String get deleteConfirm => 'Комилан нест карда шавад?';
  @override String get yes => 'Ҳа';
  @override String get no => 'Не';
  @override String get all => 'Ҳама';
  @override String get newEstimate => 'Сметаи нав';
  @override String get estimateNo => 'Смета №';
  @override String get client => 'Мизоҷ';
  @override String get clientName => 'Номи мизоҷ';
  @override String get clientPhone => 'Телефони мизоҷ';
  @override String get objectAddress => 'Суроғаи объект';
  @override String get estimateTitle => 'Ном (объект)';
  @override String get note => 'Эзоҳ';
  @override String get rooms => 'Ҳуҷраҳо';
  @override String get addRoom => 'Ҳуҷра';
  @override String get roomName => 'Номи ҳуҷра';
  @override String get commonRoom => 'Умумӣ';
  @override String get material => 'Мавод';
  @override String get work => 'Кор';
  @override String get expense => 'Харочот';
  @override String get materials => 'Маводҳо';
  @override String get worksSum => 'Корҳо';
  @override String get expenses => 'Харочоти иловагӣ';
  @override String get subtotal => 'Ҳамагӣ бе тахфиф';
  @override String get discount => 'Тахфиф';
  @override String get discountNone => 'Бе тахфиф';
  @override String get discountPercent => 'Фоиз, %';
  @override String get discountAmount => 'Маблағ';
  @override String get advance => 'Пешпардохт';
  @override String get toPay => 'Барои пардохт';
  @override String get total => 'Ҳамагӣ';
  @override String get qty => 'Миқдор';
  @override String get price => 'Нарх';
  @override String get unit => 'Воҳ.';
  @override String get sum => 'Маблағ';
  @override String get name => 'Номгӯй';
  @override String get details => 'Тавсиф';
  @override String get status => 'Ҳолат';
  @override String get emptyEstimates => 'Ҳоло смета нест.\nБарои сохтан «+»-ро пахш кунед.';
  @override String get emptyRoom => 'Холӣ. Барои илова «+»-ро пахш кунед.';
  @override String get duplicate => 'Нусхаи смета';
  @override String get autosaved => 'Нигоҳ дошта шуд';
  @override String get addExpense => 'Харочоти иловагӣ';
  @override String get addCustom => 'Мавқеи худӣ';
  @override String get totalsAndPayment => 'Тахфиф ва пешпардохт';
  @override String get estimateInfo => 'Мизоҷ ва объект';
  @override String get created => 'Сохта шуд';
  @override String get quickAdd => 'Иловаи зуд';
  @override String get frequent => 'Серистифода';
  @override String get suggestedWorks => 'Кор илова шавад?';
  @override String get added => 'Илова шуд';
  @override String get addTo => 'Ба ҳуҷра';
  @override String get category => 'Категория';
  @override String get brand => 'Тамға';
  @override String get model => 'Модел';
  @override String get size => 'Андоза';
  @override String get purpose => 'Таъинот';
  @override String get priceDate => 'Санаи нарх';
  @override String get photo => 'Акс';
  @override String get takePhoto => 'Камера';
  @override String get fromGallery => 'Галерея';
  @override String get removePhoto => 'Тоза кардани акс';
  @override String get builtIn => 'Дарунсохт';
  @override String get custom => 'Худам';
  @override String get newPart => 'Қисми нав';
  @override String get editPart => 'Қисм';
  @override String get newWork => 'Кори нав';
  @override String get editWork => 'Кор';
  @override String get linkedDevices => 'Дастгоҳҳои алоқаманд';
  @override String get linkCategory => '+ Категория';
  @override String get linkPart => '+ Қисм';
  @override String get noLinks => 'Кор худкор пешниҳод намешавад';
  @override String get usedIn => 'Истифода шуд';
  @override String get masterName => 'Номи устод';
  @override String get company => 'Ширкат';
  @override String get phone => 'Телефон';
  @override String get telegram => 'Telegram';
  @override String get logo => 'Логотип';
  @override String get currency => 'Асъор (рамз)';
  @override String get currencySymbol => 'Аломати асъор';
  @override String get language => 'Забон';
  @override String get theme => 'Мавзӯъ';
  @override String get themeSystem => 'Мисли система';
  @override String get themeLight => 'Равшан';
  @override String get themeDark => 'Торик';
  @override String get pdfFooter => 'Матн дар поёни PDF';
  @override String get pdfFooterHint => 'Кафолат ба корҳо 12 моҳ…';
  @override String get exportPdf => 'PDF';
  @override String get exportExcel => 'Excel';
  @override String get pdfTitle => 'СМЕТА';
  @override String get date => 'Сана';
  @override String get contractor => 'Иҷрокунанда';
  @override String get customer => 'Фармоишгар';
  @override String get signature => 'имзо';
  @override String get itemsCount => 'мавқеъ';
  @override String get backupCreate => 'Сохтани нусха ва фиристодан';
  @override String get backupRestore => 'Барқарор кардан аз файл';
  @override String get backupHint =>
      'Ба нусха профил, каталог, нархномаи корҳо, ҳамаи сметаҳо, логотип ва аксҳо дохил мешаванд. '
      'Файлро дар Telegram «Избранное» ё флешка нигоҳ доред.';
  @override String get restoreWarning => 'Ҳамаи маълумоти ҷорӣ бо маълумоти файл иваз мешавад. Идома диҳем?';
  @override String get restoreDone => 'Маълумот барқарор шуд';
  @override String get backupError => 'Файл вайрон аст ё нусхаи Смета-мастер нест';
  @override
  String statusLabel(EstimateStatus s) => switch (s) {
        EstimateStatus.draft => 'Сиёҳнавис',
        EstimateStatus.sent => 'Фиристода шуд',
        EstimateStatus.approved => 'Мувофиқа шуд',
        EstimateStatus.inWork => 'Дар кор',
        EstimateStatus.done => 'Иҷро шуд',
        EstimateStatus.cancelled => 'Бекор шуд',
      };
  @override
  String kindLabel(ItemKind k) => switch (k) {
        ItemKind.material => material,
        ItemKind.work => work,
        ItemKind.expense => expense,
      };
}
