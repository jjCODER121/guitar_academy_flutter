import 'package:drift/drift.dart';

import '../db/database.dart';

/// Связь работы с устройством, с понятным названием для UI.
class WorkLinkView {
  final WorkLink link;
  final String title;
  const WorkLinkView(this.link, this.title);
}

class WorksRepo {
  final AppDatabase db;
  WorksRepo(this.db);

  Stream<List<Work>> watchWorks() => (db.select(db.works)
        ..where((w) => w.isArchived.equals(false))
        ..orderBy([(w) => OrderingTerm.desc(w.useCount), (w) => OrderingTerm.asc(w.name)]))
      .watch();

  Future<Work?> getWork(int id) => (db.select(db.works)..where((w) => w.id.equals(id))).getSingleOrNull();

  Future<int> saveWork(WorksCompanion data) async {
    if (data.id.present) {
      await (db.update(db.works)..where((w) => w.id.equals(data.id.value))).write(data);
      return data.id.value;
    }
    return db.into(db.works).insert(data);
  }

  Future<void> deleteWork(int id) => (db.delete(db.works)..where((w) => w.id.equals(id))).go();

  Future<void> bumpWorkUse(int id) =>
      db.customUpdate('UPDATE works SET use_count = use_count + 1 WHERE id = ?',
          variables: [Variable.withInt(id)], updates: {db.works});

  // ---------- Связи «устройство → работа» ----------

  Stream<List<WorkLinkView>> watchLinksForWork(int workId) {
    final q = db.select(db.workLinks).join([
      leftOuterJoin(db.parts, db.parts.id.equalsExp(db.workLinks.partId)),
      leftOuterJoin(db.categories, db.categories.id.equalsExp(db.workLinks.partCategoryId)),
    ])
      ..where(db.workLinks.workId.equals(workId));
    return q.watch().map((rows) => rows.map((r) {
          final link = r.readTable(db.workLinks);
          final part = r.readTableOrNull(db.parts);
          final cat = r.readTableOrNull(db.categories);
          final title = part != null
              ? [part.name, part.brand, part.size].where((s) => s.isNotEmpty).join(' · ')
              : '▣ ${cat?.nameRu ?? '?'}';
          return WorkLinkView(link, title);
        }).toList());
  }

  Future<void> linkToPart(int workId, int partId) => db.into(db.workLinks).insert(
      WorkLinksCompanion.insert(workId: workId, partId: Value(partId)),
      mode: InsertMode.insertOrIgnore);

  Future<void> linkToCategory(int workId, int categoryId) => db.into(db.workLinks).insert(
      WorkLinksCompanion.insert(workId: workId, partCategoryId: Value(categoryId)),
      mode: InsertMode.insertOrIgnore);

  Future<void> removeLink(int linkId) => (db.delete(db.workLinks)..where((l) => l.id.equals(linkId))).go();

  /// Работы, которые стоит предложить после добавления детали:
  /// сначала привязанные к самой детали, затем к её категории.
  Future<List<Work>> suggestedWorksForPart(Part part) async {
    final q = db.select(db.works).join([
      innerJoin(db.workLinks, db.workLinks.workId.equalsExp(db.works.id)),
    ])
      ..where(db.works.isArchived.equals(false) &
          (db.workLinks.partId.equals(part.id) |
              (part.categoryId == null
                  ? const Constant(false)
                  : db.workLinks.partCategoryId.equals(part.categoryId!))))
      ..orderBy([OrderingTerm.desc(db.workLinks.partId.isNotNull()), OrderingTerm.desc(db.works.useCount)]);
    final rows = await q.get();
    final seen = <int>{};
    final result = <Work>[];
    for (final r in rows) {
      final w = r.readTable(db.works);
      if (seen.add(w.id)) result.add(w);
    }
    return result.take(4).toList();
  }
}
