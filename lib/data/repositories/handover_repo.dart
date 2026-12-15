import 'package:drift/drift.dart';

import '../../domain/enums.dart';
import '../db/database.dart';

/// Данные сдачи объекта: факт, оплаты, фото, подпись под актом.
class HandoverRepo {
  final AppDatabase db;
  HandoverRepo(this.db);

  Future<void> _touch(int id) => (db.update(db.estimates)..where((e) => e.id.equals(id)))
      .write(EstimatesCompanion(updatedAt: Value(DateTime.now())));

  /// Все строки, включая работы сверх сметы.
  Stream<List<EstimateLine>> watchAllLines(int id) => (db.select(db.estimateLines)
        ..where((l) => l.estimateId.equals(id))
        ..orderBy([(l) => OrderingTerm.asc(l.sort), (l) => OrderingTerm.asc(l.id)]))
      .watch();
  Future<List<EstimateLine>> getAllLines(int id) => (db.select(db.estimateLines)
        ..where((l) => l.estimateId.equals(id))
        ..orderBy([(l) => OrderingTerm.asc(l.sort), (l) => OrderingTerm.asc(l.id)]))
      .get();

  Future<void> _line(EstimateLine l, EstimateLinesCompanion c) async {
    await (db.update(db.estimateLines)..where((x) => x.id.equals(l.id))).write(c);
    await _touch(l.estimateId);
  }

  Future<void> setFact(EstimateLine l, int qtyMilli) => _line(
        l,
        EstimateLinesCompanion(
          factQtyMilli: Value(qtyMilli < 0 ? 0 : qtyMilli),
          // У работы сверх сметы «по смете» нет — кол-во храним в самой строке.
          qtyMilli: l.overEstimate ? Value(qtyMilli < 0 ? 0 : qtyMilli) : const Value.absent(),
        ),
      );

  Future<void> setByCustomer(EstimateLine l, bool v) => _line(l, EstimateLinesCompanion(byCustomer: Value(v)));
  Future<void> setWarranty(EstimateLine l, int months) => _line(l, EstimateLinesCompanion(warrantyMonths: Value(months)));

  Future<void> deleteLine(EstimateLine l) async {
    await (db.delete(db.estimateLines)..where((x) => x.id.equals(l.id))).go();
    await _touch(l.estimateId);
  }

  // ---- начало сдачи и подпись
  Future<void> start(int id) async {
    final e = await (db.select(db.estimates)..where((x) => x.id.equals(id))).getSingle();
    if (e.handoverAt != null) return;
    await (db.update(db.estimates)..where((x) => x.id.equals(id))).write(EstimatesCompanion(
      handoverAt: Value(DateTime.now()),
      updatedAt: Value(DateTime.now()),
    ));
  }

  Future<void> setDate(int id, DateTime d) => (db.update(db.estimates)..where((x) => x.id.equals(id)))
      .write(EstimatesCompanion(handoverAt: Value(d), updatedAt: Value(DateTime.now())));

  Future<void> setJson(int id, {String? leftovers, String? docs}) => (db.update(db.estimates)..where((x) => x.id.equals(id)))
      .write(EstimatesCompanion(
        leftoversJson: leftovers == null ? const Value.absent() : Value(leftovers),
        docsHandedJson: docs == null ? const Value.absent() : Value(docs),
        updatedAt: Value(DateTime.now()),
      ));

  /// Заказчик подписал акт: статус «Закрыта».
  Future<void> sign(int id, String file) => (db.update(db.estimates)..where((x) => x.id.equals(id))).write(EstimatesCompanion(
        handoverSignFile: Value(file),
        handoverSignedAt: Value(DateTime.now()),
        status: const Value(EstimateStatus.closed),
        updatedAt: Value(DateTime.now()),
      ));

  Future<void> unsign(int id) => (db.update(db.estimates)..where((x) => x.id.equals(id))).write(EstimatesCompanion(
        handoverSignFile: const Value(null),
        handoverSignedAt: const Value(null),
        status: const Value(EstimateStatus.inWork),
        updatedAt: Value(DateTime.now()),
      ));

  // ---- оплаты
  Stream<List<Payment>> watchPayments(int id) => (db.select(db.payments)
        ..where((p) => p.estimateId.equals(id))
        ..orderBy([(p) => OrderingTerm.asc(p.date), (p) => OrderingTerm.asc(p.id)]))
      .watch();
  Future<List<Payment>> getPayments(int id) => (db.select(db.payments)
        ..where((p) => p.estimateId.equals(id))
        ..orderBy([(p) => OrderingTerm.asc(p.date), (p) => OrderingTerm.asc(p.id)]))
      .get();

  Future<void> addPayment(int id, int amount, DateTime date, String method, String note) async {
    await db.into(db.payments).insert(PaymentsCompanion.insert(
          estimateId: id,
          amount: amount,
          date: date,
          method: Value(method),
          note: Value(note),
        ));
    await _touch(id);
  }

  Future<void> deletePayment(Payment p) async {
    await (db.delete(db.payments)..where((x) => x.id.equals(p.id))).go();
    await _touch(p.estimateId);
  }

  // ---- фото
  Stream<List<PhotoGroup>> watchGroups(int id) => (db.select(db.photoGroups)
        ..where((g) => g.estimateId.equals(id))
        ..orderBy([(g) => OrderingTerm.asc(g.sort), (g) => OrderingTerm.asc(g.id)]))
      .watch();
  Future<List<PhotoGroup>> getGroups(int id) => (db.select(db.photoGroups)
        ..where((g) => g.estimateId.equals(id))
        ..orderBy([(g) => OrderingTerm.asc(g.sort), (g) => OrderingTerm.asc(g.id)]))
      .get();

  Stream<PhotoGroup?> watchGroup(int gid) =>
      (db.select(db.photoGroups)..where((g) => g.id.equals(gid))).watchSingleOrNull();

  /// Все фото сметы (по группам).
  Stream<List<Photo>> watchPhotos(int id) {
    final q = db.select(db.photos).join([innerJoin(db.photoGroups, db.photoGroups.id.equalsExp(db.photos.groupId))])
      ..where(db.photoGroups.estimateId.equals(id))
      ..orderBy([OrderingTerm.asc(db.photos.sort), OrderingTerm.asc(db.photos.id)]);
    return q.watch().map((rows) => [for (final r in rows) r.readTable(db.photos)]);
  }

  Future<List<Photo>> getPhotos(int id) async {
    final q = db.select(db.photos).join([innerJoin(db.photoGroups, db.photoGroups.id.equalsExp(db.photos.groupId))])
      ..where(db.photoGroups.estimateId.equals(id))
      ..orderBy([OrderingTerm.asc(db.photos.sort), OrderingTerm.asc(db.photos.id)]);
    return [for (final r in await q.get()) r.readTable(db.photos)];
  }

  Future<int> addGroup(int id, String title) async {
    final n = (await getGroups(id)).length;
    final gid = await db.into(db.photoGroups).insert(PhotoGroupsCompanion.insert(
          estimateId: id,
          title: Value(title),
          sort: Value(n),
        ));
    await _touch(id);
    return gid;
  }

  Future<void> updateGroup(PhotoGroup g, {String? title, int? grid}) async {
    await (db.update(db.photoGroups)..where((x) => x.id.equals(g.id))).write(PhotoGroupsCompanion(
      title: title == null ? const Value.absent() : Value(title),
      grid: grid == null ? const Value.absent() : Value(grid),
    ));
    await _touch(g.estimateId);
  }

  Future<void> moveGroup(int estimateId, List<PhotoGroup> ordered) => db.transaction(() async {
        for (var i = 0; i < ordered.length; i++) {
          await (db.update(db.photoGroups)..where((x) => x.id.equals(ordered[i].id))).write(PhotoGroupsCompanion(sort: Value(i)));
        }
        await _touch(estimateId);
      });

  /// Удаляет группу; возвращает имена файлов её фото (их удаляет вызывающий).
  Future<List<String>> deleteGroup(PhotoGroup g) async {
    final files = [
      for (final p in await (db.select(db.photos)..where((x) => x.groupId.equals(g.id))).get()) p.file,
    ];
    await (db.delete(db.photoGroups)..where((x) => x.id.equals(g.id))).go();
    await _touch(g.estimateId);
    return files;
  }

  Future<void> addPhoto(PhotoGroup g, String file) async {
    final n = (await (db.select(db.photos)..where((x) => x.groupId.equals(g.id))).get()).length;
    await db.into(db.photos).insert(PhotosCompanion.insert(groupId: g.id, file: file, sort: Value(n)));
    await _touch(g.estimateId);
  }

  Future<void> deletePhoto(PhotoGroup g, Photo p) async {
    await (db.delete(db.photos)..where((x) => x.id.equals(p.id))).go();
    await _touch(g.estimateId);
  }
}
