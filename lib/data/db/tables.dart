import 'package:drift/drift.dart';

import '../../domain/enums.dart';

/// Профиль мастера. Всегда одна строка с id = 1.
@DataClassName('Profile')
class Profiles extends Table {
  IntColumn get id => integer()();
  TextColumn get masterName => text().withDefault(const Constant(''))();
  TextColumn get company => text().withDefault(const Constant(''))();
  TextColumn get phone => text().withDefault(const Constant(''))();
  TextColumn get telegram => text().withDefault(const Constant(''))();

  /// Имя файла логотипа в каталоге media/ (не полный путь — переживает бэкап).
  TextColumn get logoFile => text().nullable()();
  TextColumn get currencyCode => text().withDefault(const Constant('TJS'))();
  TextColumn get currencySymbol => text().withDefault(const Constant('смн'))();

  /// 'ru' | 'tg'
  TextColumn get language => text().withDefault(const Constant('ru'))();

  /// 'system' | 'light' | 'dark'
  TextColumn get themeMode => text().withDefault(const Constant('system'))();

  /// Текст в подвале PDF (гарантия, условия).
  TextColumn get pdfFooter => text().withDefault(const Constant(''))();

  /// Счётчик для номеров смет.
  IntColumn get nextEstimateNo => integer().withDefault(const Constant(1))();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('CatalogCategory')
class Categories extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get kind => textEnum<CategoryKind>()();
  TextColumn get nameRu => text()();
  TextColumn get nameTg => text().withDefault(const Constant(''))();
  IntColumn get sort => integer().withDefault(const Constant(0))();
}

/// Каталог деталей (материалы).
@DataClassName('Part')
class Parts extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  IntColumn get categoryId => integer().nullable().references(Categories, #id)();
  TextColumn get brand => text().withDefault(const Constant(''))();
  TextColumn get model => text().withDefault(const Constant(''))();
  TextColumn get size => text().withDefault(const Constant(''))();
  TextColumn get purpose => text().withDefault(const Constant(''))();
  TextColumn get unit => text().withDefault(const Constant('шт'))();
  IntColumn get priceDirams => integer().withDefault(const Constant(0))();
  DateTimeColumn get priceDate => dateTime().nullable()();
  TextColumn get photoFile => text().nullable()();

  /// true — добавлено мастером, false — из встроенной базы.
  BoolColumn get isCustom => boolean().withDefault(const Constant(true))();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();

  /// Сколько раз добавляли в сметы — для сортировки «частые сверху».
  IntColumn get useCount => integer().withDefault(const Constant(0))();
}

/// Прайс работ мастера.
@DataClassName('Work')
class Works extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  IntColumn get categoryId => integer().nullable().references(Categories, #id)();
  TextColumn get unit => text().withDefault(const Constant('шт'))();
  IntColumn get priceDirams => integer().withDefault(const Constant(0))();
  TextColumn get note => text().withDefault(const Constant(''))();
  BoolColumn get isCustom => boolean().withDefault(const Constant(true))();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  IntColumn get useCount => integer().withDefault(const Constant(0))();
}

/// Связь «устройство → работа».
/// Можно привязать работу к конкретной детали (partId) или ко всей
/// категории деталей (partCategoryId) — например, все смесители →
/// «Установка смесителя».
@DataClassName('WorkLink')
class WorkLinks extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get workId => integer().references(Works, #id, onDelete: KeyAction.cascade)();
  IntColumn get partId => integer().nullable().references(Parts, #id, onDelete: KeyAction.cascade)();
  IntColumn get partCategoryId =>
      integer().nullable().references(Categories, #id, onDelete: KeyAction.cascade)();
}

@DataClassName('Client')
class Clients extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get phone => text().withDefault(const Constant(''))();
  TextColumn get address => text().withDefault(const Constant(''))();
  TextColumn get note => text().withDefault(const Constant(''))();
}

/// Смета — самостоятельный документ. Данные клиента и объекта
/// копируются в смету, чтобы правка карточки клиента не меняла документ.
@DataClassName('Estimate')
class Estimates extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get number => text()();
  TextColumn get title => text().withDefault(const Constant(''))();
  IntColumn get clientId =>
      integer().nullable().references(Clients, #id, onDelete: KeyAction.setNull)();
  TextColumn get clientName => text().withDefault(const Constant(''))();
  TextColumn get clientPhone => text().withDefault(const Constant(''))();
  TextColumn get objectAddress => text().withDefault(const Constant(''))();
  TextColumn get status => textEnum<EstimateStatus>().withDefault(const Constant('draft'))();
  TextColumn get discountMode =>
      textEnum<DiscountMode>().withDefault(const Constant('none'))();

  /// percent → базисные пункты (500 = 5 %), amount → дирамы.
  IntColumn get discountValue => integer().withDefault(const Constant(0))();
  IntColumn get advanceDirams => integer().withDefault(const Constant(0))();
  TextColumn get note => text().withDefault(const Constant(''))();

  /// Валюта на момент создания (копия).
  TextColumn get currencySymbol => text().withDefault(const Constant('смн'))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

@DataClassName('Room')
class Rooms extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get estimateId => integer().references(Estimates, #id, onDelete: KeyAction.cascade)();
  TextColumn get name => text()();
  IntColumn get sort => integer().withDefault(const Constant(0))();
}

/// Позиция сметы. Название, единица и цена — КОПИИ из справочника
/// на момент добавления. Ссылки sourcePartId/sourceWorkId нужны только
/// для статистики и подсказок; при удалении справочной позиции
/// они обнуляются, а смета остаётся неизменной.
@DataClassName('EstimateItem')
class EstimateItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get estimateId => integer().references(Estimates, #id, onDelete: KeyAction.cascade)();
  IntColumn get roomId => integer().nullable().references(Rooms, #id, onDelete: KeyAction.cascade)();
  TextColumn get kind => textEnum<ItemKind>()();
  IntColumn get sourcePartId =>
      integer().nullable().references(Parts, #id, onDelete: KeyAction.setNull)();
  IntColumn get sourceWorkId =>
      integer().nullable().references(Works, #id, onDelete: KeyAction.setNull)();
  TextColumn get name => text()();
  TextColumn get details => text().withDefault(const Constant(''))();
  TextColumn get unit => text().withDefault(const Constant('шт'))();
  IntColumn get qtyMilli => integer().withDefault(const Constant(1000))();
  IntColumn get priceDirams => integer().withDefault(const Constant(0))();
  IntColumn get sort => integer().withDefault(const Constant(0))();
}
