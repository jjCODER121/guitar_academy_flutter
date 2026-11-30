/// Статус сметы. Хранится в БД как текст (textEnum), поэтому
/// переименовывать значения нельзя — только добавлять новые.
enum EstimateStatus { draft, sent, approved, inWork, done, cancelled }

/// Вид позиции сметы.
enum ItemKind { material, work, expense }

/// Тип справочника для категорий.
enum CategoryKind { part, work }

/// Тип скидки сметы.
enum DiscountMode { none, percent, amount }
