import 'package:drift/drift.dart';

import '../../domain/enums.dart';
import '../db/database.dart';

class CatalogRepo {
  final AppDatabase db;
  CatalogRepo(this.db);

  // ---------- Категории ----------
  Stream<List<CatalogCategory>> watchCategories(CategoryKind kind) => (db.select(db.categories)
        ..where((c) => c.kind.equalsValue(kind))
        ..orderBy([(c) => OrderingTerm.asc(c.sort), (c) => OrderingTerm.asc(c.id)]))
      .watch();

  Future<int> addCategory(CategoryKind kind, String nameRu, {String nameTg = ''}) =>
      db.into(db.categories).insert(CategoriesCompanion.insert(kind: kind, nameRu: nameRu, nameTg: Value(nameTg), sort: const Value(999)));

  // ---------- Детали ----------
  Stream<List<Part>> watchParts() => (db.select(db.parts)
        ..where((p) => p.isArchived.equals(false))
        ..orderBy([(p) => OrderingTerm.desc(p.useCount), (p) => OrderingTerm.asc(p.name)]))
      .watch();

  Future<Part?> getPart(int id) => (db.select(db.parts)..where((p) => p.id.equals(id))).getSingleOrNull();

  Stream<Part?> watchPart(int id) => (db.select(db.parts)..where((p) => p.id.equals(id))).watchSingleOrNull();

  Future<int> savePart(PartsCompanion data) async {
    if (data.id.present) {
      await (db.update(db.parts)..where((p) => p.id.equals(data.id.value))).write(data);
      return data.id.value;
    }
    return db.into(db.parts).insert(data);
  }

  /// Удаление: позиции смет не страдают (там копии, ссылка обнулится).
  Future<void> deletePart(int id) => (db.delete(db.parts)..where((p) => p.id.equals(id))).go();

  Future<void> bumpPartUse(int id) =>
      db.customUpdate('UPDATE parts SET use_count = use_count + 1 WHERE id = ?',
          variables: [Variable.withInt(id)], updates: {db.parts});
}
