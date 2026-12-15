import 'package:drift/drift.dart';

import '../../domain/enums.dart';

/// Профиль мастера — шапка и условия документа. Одна строка, id = 1.
@DataClassName('Profile')
class Profiles extends Table {
  IntColumn get id => integer()();

  /// Имя файла в папке media/ (не полный путь — переживает резервную копию).
  TextColumn get logoFile => text().nullable()();
  TextColumn get company => text().withDefault(const Constant(''))();
  TextColumn get slogan => text().withDefault(const Constant(''))();
  TextColumn get services => text().withDefault(const Constant(''))();
  TextColumn get masterName => text().withDefault(const Constant(''))();
  TextColumn get phone => text().withDefault(const Constant(''))();
  TextColumn get messenger => text().withDefault(const Constant(''))();
  TextColumn get address => text().withDefault(const Constant(''))();

  /// «сомони» — в условиях; короткое «сом.» — рядом с суммами.
  TextColumn get currency => text().withDefault(const Constant('сомони'))();
  TextColumn get currencyShort => text().withDefault(const Constant('сом.'))();
  IntColumn get priceValidDays => integer().withDefault(const Constant(7))();
  IntColumn get warrantyMonths => integer().withDefault(const Constant(12))();
  IntColumn get defaultAdvancePercent => integer().withDefault(const Constant(50))();
  TextColumn get footerText => text().withDefault(const Constant(''))();

  /// Шаблон условий: JSON-список строк. Пусто — условия по умолчанию.
  TextColumn get conditionsJson => text().withDefault(const Constant(''))();

  /// Подпись и печать мастера — PNG с прозрачностью в папке media/.
  TextColumn get signatureFile => text().nullable()();
  TextColumn get stampFile => text().nullable()();

  /// Защита вставки подписи: none | device (отпечаток или PIN телефона) | pin (PIN приложения).
  TextColumn get signLock => text().withDefault(const Constant('none'))();
  TextColumn get pinHash => text().withDefault(const Constant(''))();

  TextColumn get language => text().withDefault(const Constant('ru'))(); // ru | tg
  TextColumn get themeMode => text().withDefault(const Constant('system'))(); // system | light | dark
  IntColumn get nextEstimateNo => integer().withDefault(const Constant(1))();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('CatalogCategory')
class Categories extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get nameRu => text()();
  TextColumn get nameTg => text().withDefault(const Constant(''))();
  IntColumn get sort => integer().withDefault(const Constant(0))();
}

/// Позиция каталога: деталь, работа или доп. расход.
@DataClassName('CatalogItem')
class CatalogItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get kind => textEnum<ItemKind>()();
  TextColumn get name => text()();
  IntColumn get categoryId => integer().nullable().references(Categories, #id, onDelete: KeyAction.setNull)();
  TextColumn get brand => text().withDefault(const Constant(''))();
  TextColumn get model => text().withDefault(const Constant(''))();
  TextColumn get size => text().withDefault(const Constant(''))();
  TextColumn get purpose => text().withDefault(const Constant(''))();
  TextColumn get unit => text().withDefault(const Constant('шт'))();
  IntColumn get partPrice => integer().withDefault(const Constant(0))();
  IntColumn get servicePrice => integer().withDefault(const Constant(0))();
  DateTimeColumn get priceDate => dateTime().nullable()();
  TextColumn get photoFile => text().nullable()();

  /// Такси: можно скрыть из документа переключателем «Такси отдельной строкой».
  BoolColumn get isTaxi => boolean().withDefault(const Constant(false))();
  BoolColumn get isCustom => boolean().withDefault(const Constant(true))();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();
  IntColumn get useCount => integer().withDefault(const Constant(0))();
}

@DataClassName('Client')
class Clients extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get phone => text().withDefault(const Constant(''))();
  TextColumn get address => text().withDefault(const Constant(''))();
  TextColumn get note => text().withDefault(const Constant(''))();
}

@DataClassName('Estimate')
class Estimates extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get number => integer()();
  DateTimeColumn get date => dateTime()();
  IntColumn get clientId => integer().nullable().references(Clients, #id, onDelete: KeyAction.setNull)();

  /// Копии данных клиента на момент составления сметы.
  TextColumn get clientName => text().withDefault(const Constant(''))();
  TextColumn get clientPhone => text().withDefault(const Constant(''))();
  TextColumn get objectName => text().withDefault(const Constant(''))();
  TextColumn get address => text().withDefault(const Constant(''))();
  TextColumn get status => textEnum<EstimateStatus>().withDefault(const Constant('draft'))();
  IntColumn get discount => integer().withDefault(const Constant(0))();
  IntColumn get advancePercent => integer().withDefault(const Constant(50))();
  TextColumn get docKind => textEnum<DocKind>().withDefault(const Constant('full'))();
  BoolColumn get taxiSeparate => boolean().withDefault(const Constant(true))();
  TextColumn get workTerm => text().withDefault(const Constant(''))();

  /// Условия этой сметы: JSON [{t, on, own}]. null — берутся из шаблона профиля.
  TextColumn get conditionsJson => text().nullable()();

  /// Подписи: none | lines | mine.
  TextColumn get signMode => text().withDefault(const Constant('lines'))();
  BoolColumn get showStamp => boolean().withDefault(const Constant(false))();
  BoolColumn get customerSign => boolean().withDefault(const Constant(true))();
  TextColumn get customerSignFile => text().nullable()();
  DateTimeColumn get signedAt => dateTime().nullable()();

  /// Подписана заказчиком — изменения только через новую версию.
  BoolColumn get locked => boolean().withDefault(const Constant(false))();

  // ---- v3: сдача объекта
  /// Когда мастер нажал «Объект сдан» (дата акта). null — сдача не начата.
  DateTimeColumn get handoverAt => dateTime().nullable()();

  /// Подпись заказчика под актом, ведомостью и гарантийным талоном.
  TextColumn get handoverSignFile => text().nullable()();
  DateTimeColumn get handoverSignedAt => dateTime().nullable()();

  /// Остатки, переданные заказчику: JSON-список строк.
  TextColumn get leftoversJson => text().withDefault(const Constant(''))();

  /// Переданные документы: JSON [{t, on}].
  TextColumn get docsHandedJson => text().withDefault(const Constant(''))();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

@DataClassName('Room')
class Rooms extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get estimateId => integer().references(Estimates, #id, onDelete: KeyAction.cascade)();
  TextColumn get name => text()();
  IntColumn get sort => integer().withDefault(const Constant(0))();
}

/// Строка сметы: КОПИИ названия, описания и цен из каталога —
/// изменение каталога не меняет старые сметы.
@DataClassName('EstimateLine')
class EstimateLines extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get estimateId => integer().references(Estimates, #id, onDelete: KeyAction.cascade)();
  IntColumn get roomId => integer().references(Rooms, #id, onDelete: KeyAction.cascade)();
  IntColumn get catalogItemId =>
      integer().nullable().references(CatalogItems, #id, onDelete: KeyAction.setNull)();
  TextColumn get kind => textEnum<ItemKind>()();
  TextColumn get name => text()();
  TextColumn get description => text().withDefault(const Constant(''))();
  TextColumn get unit => text().withDefault(const Constant('шт'))();
  IntColumn get qtyMilli => integer().withDefault(const Constant(1000))();
  IntColumn get partPrice => integer().withDefault(const Constant(0))();
  IntColumn get servicePrice => integer().withDefault(const Constant(0))();
  BoolColumn get isTaxi => boolean().withDefault(const Constant(false))();
  IntColumn get sort => integer().withDefault(const Constant(0))();

  // ---- v3: сдача объекта
  /// Фактическое количество. null — как в смете.
  IntColumn get factQtyMilli => integer().nullable()();

  /// Работа/деталь сверх сметы: в смете не показывается, только в акте.
  BoolColumn get overEstimate => boolean().withDefault(const Constant(false))();

  /// Материал закупил заказчик — в сумму акта не входит.
  BoolColumn get byCustomer => boolean().withDefault(const Constant(false))();

  /// Гарантия по строке, мес. null — из профиля.
  IntColumn get warrantyMonths => integer().nullable()();
}

/// Оплата от заказчика (аванс, частичная, окончательная).
@DataClassName('Payment')
class Payments extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get estimateId => integer().references(Estimates, #id, onDelete: KeyAction.cascade)();
  IntColumn get amount => integer()(); // дирамы
  DateTimeColumn get date => dateTime()();
  TextColumn get method => text().withDefault(const Constant('cash'))(); // cash | transfer | card
  TextColumn get note => text().withDefault(const Constant(''))();
}

/// Группа фото фотоотчёта: заголовок над фото и сетка (1–4 в ряд).
@DataClassName('PhotoGroup')
class PhotoGroups extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get estimateId => integer().references(Estimates, #id, onDelete: KeyAction.cascade)();
  TextColumn get title => text().withDefault(const Constant(''))();
  IntColumn get grid => integer().withDefault(const Constant(2))();
  IntColumn get sort => integer().withDefault(const Constant(0))();
}

@DataClassName('Photo')
class Photos extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get groupId => integer().references(PhotoGroups, #id, onDelete: KeyAction.cascade)();
  TextColumn get file => text()();
  IntColumn get sort => integer().withDefault(const Constant(0))();
}
