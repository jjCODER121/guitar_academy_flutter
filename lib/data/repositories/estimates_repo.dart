import 'package:drift/drift.dart';

import '../../domain/enums.dart';
import '../../domain/estimate_totals.dart';
import '../db/database.dart';

/// Строка списка смет с посчитанными итогами.
class EstimateListRow {
  final Estimate estimate;
  final EstimateTotals totals;
  final int itemCount;
  const EstimateListRow(this.estimate, this.totals, this.itemCount);
}

class EstimatesRepo {
  final AppDatabase db;
  EstimatesRepo(this.db);

  // ---------- Список ----------

  /// Все сметы с итогами. Итоги считаются в Dart теми же правилами
  /// округления, что и в документе, поэтому совпадают до дирама.
  Stream<List<EstimateListRow>> watchList() {
    final estimates = (db.select(db.estimates)..orderBy([(e) => OrderingTerm.desc(e.updatedAt)])).watch();
    return estimates.asyncMap((list) async {
      final items = await db.select(db.estimateItems).get();
      final byEstimate = <int, List<EstimateItem>>{};
      for (final i in items) {
        (byEstimate[i.estimateId] ??= []).add(i);
      }
      return list.map((e) {
        final its = byEstimate[e.id] ?? const <EstimateItem>[];
        return EstimateListRow(e, totalsFor(e, its), its.length);
      }).toList();
    });
  }

  static EstimateTotals totalsFor(Estimate e, List<EstimateItem> items) => EstimateTotals.calculate(
        lines: items.map((i) => TotalsLine(i.kind, i.priceDirams, i.qtyMilli)),
        discountMode: e.discountMode,
        discountValue: e.discountValue,
        advanceDirams: e.advanceDirams,
      );

  // ---------- Одна смета ----------

  Stream<Estimate?> watchEstimate(int id) =>
      (db.select(db.estimates)..where((e) => e.id.equals(id))).watchSingleOrNull();

  Future<Estimate?> getEstimate(int id) =>
      (db.select(db.estimates)..where((e) => e.id.equals(id))).getSingleOrNull();

  Stream<List<Room>> watchRooms(int estimateId) => (db.select(db.rooms)
        ..where((r) => r.estimateId.equals(estimateId))
        ..orderBy([(r) => OrderingTerm.asc(r.sort), (r) => OrderingTerm.asc(r.id)]))
      .watch();

  Future<List<Room>> getRooms(int estimateId) => (db.select(db.rooms)
        ..where((r) => r.estimateId.equals(estimateId))
        ..orderBy([(r) => OrderingTerm.asc(r.sort), (r) => OrderingTerm.asc(r.id)]))
      .get();

  Stream<List<EstimateItem>> watchItems(int estimateId) => (db.select(db.estimateItems)
        ..where((i) => i.estimateId.equals(estimateId))
        ..orderBy([(i) => OrderingTerm.asc(i.sort), (i) => OrderingTerm.asc(i.id)]))
      .watch();

  Future<List<EstimateItem>> getItems(int estimateId) => (db.select(db.estimateItems)
        ..where((i) => i.estimateId.equals(estimateId))
        ..orderBy([(i) => OrderingTerm.asc(i.sort), (i) => OrderingTerm.asc(i.id)]))
      .get();

  Future<int> create({
    required String number,
    required String currencySymbol,
    required String firstRoomName,
  }) {
    return db.transaction(() async {
      final id = await db.into(db.estimates).insert(EstimatesCompanion.insert(
            number: number,
            currencySymbol: Value(currencySymbol),
          ));
      await db.into(db.rooms).insert(RoomsCompanion.insert(estimateId: id, name: firstRoomName));
      return id;
    });
  }

  /// Автосохранение полей шапки. Любая правка обновляет updatedAt.
  Future<void> updateEstimate(int id, EstimatesCompanion data) =>
      (db.update(db.estimates)..where((e) => e.id.equals(id)))
          .write(data.copyWith(updatedAt: Value(DateTime.now())));

  Future<void> setStatus(int id, EstimateStatus status) =>
      updateEstimate(id, EstimatesCompanion(status: Value(status)));

  Future<void> _touch(int estimateId) => (db.update(db.estimates)..where((e) => e.id.equals(estimateId)))
      .write(EstimatesCompanion(updatedAt: Value(DateTime.now())));

  Future<void> deleteEstimate(int id) => (db.delete(db.estimates)..where((e) => e.id.equals(id))).go();

  /// Полная копия сметы (новый номер, статус «черновик»).
  Future<int> duplicate(int id, String newNumber) {
    return db.transaction(() async {
      final src = await getEstimate(id);
      if (src == null) throw StateError('Estimate $id not found');
      final newId = await db.into(db.estimates).insert(src
          .toCompanion(true)
          .copyWith(
            id: const Value.absent(),
            number: Value(newNumber),
            status: const Value(EstimateStatus.draft),
            advanceDirams: const Value(0),
            createdAt: Value(DateTime.now()),
            updatedAt: Value(DateTime.now()),
          ));
      final roomMap = <int, int>{};
      for (final r in await getRooms(id)) {
        roomMap[r.id] = await db.into(db.rooms).insert(
            r.toCompanion(true).copyWith(id: const Value.absent(), estimateId: Value(newId)));
      }
      for (final i in await getItems(id)) {
        await db.into(db.estimateItems).insert(i.toCompanion(true).copyWith(
              id: const Value.absent(),
              estimateId: Value(newId),
              roomId: Value(i.roomId == null ? null : roomMap[i.roomId!]),
            ));
      }
      return newId;
    });
  }

  // ---------- Комнаты ----------

  Future<int> addRoom(int estimateId, String name) async {
    final rooms = await getRooms(estimateId);
    final id = await db.into(db.rooms).insert(
        RoomsCompanion.insert(estimateId: estimateId, name: name, sort: Value(rooms.length)));
    await _touch(estimateId);
    return id;
  }

  Future<void> renameRoom(Room room, String name) async {
    await (db.update(db.rooms)..where((r) => r.id.equals(room.id))).write(RoomsCompanion(name: Value(name)));
    await _touch(room.estimateId);
  }

  Future<void> deleteRoom(Room room) async {
    await (db.delete(db.rooms)..where((r) => r.id.equals(room.id))).go();
    await _touch(room.estimateId);
  }

  // ---------- Позиции ----------

  Future<int> _nextSort(int estimateId) async {
    final maxSort = db.estimateItems.sort.max();
    final row = await (db.selectOnly(db.estimateItems)
          ..addColumns([maxSort])
          ..where(db.estimateItems.estimateId.equals(estimateId)))
        .getSingle();
    return (row.read(maxSort) ?? 0) + 1;
  }

  /// Копирует данные детали в смету (название, марка/модель/размер, цена).
  Future<int> addPart(int estimateId, int? roomId, Part part, {int qtyMilli = 1000}) async {
    final details = [part.brand, part.model, part.size].where((s) => s.trim().isNotEmpty).join(' ');
    final id = await db.into(db.estimateItems).insert(EstimateItemsCompanion.insert(
          estimateId: estimateId,
          roomId: Value(roomId),
          kind: ItemKind.material,
          sourcePartId: Value(part.id),
          name: part.name,
          details: Value(details),
          unit: Value(part.unit),
          qtyMilli: Value(qtyMilli),
          priceDirams: Value(part.priceDirams),
          sort: Value(await _nextSort(estimateId)),
        ));
    await db.customUpdate('UPDATE parts SET use_count = use_count + 1 WHERE id = ?',
        variables: [Variable.withInt(part.id)], updates: {db.parts});
    await _touch(estimateId);
    return id;
  }

  Future<int> addWork(int estimateId, int? roomId, Work work, {int qtyMilli = 1000}) async {
    final id = await db.into(db.estimateItems).insert(EstimateItemsCompanion.insert(
          estimateId: estimateId,
          roomId: Value(roomId),
          kind: ItemKind.work,
          sourceWorkId: Value(work.id),
          name: work.name,
          unit: Value(work.unit),
          qtyMilli: Value(qtyMilli),
          priceDirams: Value(work.priceDirams),
          sort: Value(await _nextSort(estimateId)),
        ));
    await db.customUpdate('UPDATE works SET use_count = use_count + 1 WHERE id = ?',
        variables: [Variable.withInt(work.id)], updates: {db.works});
    await _touch(estimateId);
    return id;
  }

  Future<int> addCustom(int estimateId, int? roomId,
      {required ItemKind kind, required String name, String unit = 'шт', int qtyMilli = 1000, int priceDirams = 0}) async {
    final id = await db.into(db.estimateItems).insert(EstimateItemsCompanion.insert(
          estimateId: estimateId,
          roomId: Value(roomId),
          kind: kind,
          name: name,
          unit: Value(unit),
          qtyMilli: Value(qtyMilli),
          priceDirams: Value(priceDirams),
          sort: Value(await _nextSort(estimateId)),
        ));
    await _touch(estimateId);
    return id;
  }

  Future<void> updateItem(EstimateItem item) async {
    await db.update(db.estimateItems).replace(item);
    await _touch(item.estimateId);
  }

  Future<void> setQty(EstimateItem item, int qtyMilli) => updateItem(item.copyWith(qtyMilli: qtyMilli < 0 ? 0 : qtyMilli));

  Future<void> deleteItem(EstimateItem item) async {
    await (db.delete(db.estimateItems)..where((i) => i.id.equals(item.id))).go();
    await _touch(item.estimateId);
  }

  /// Вернуть удалённую позицию (для «Отменить» в снекбаре).
  Future<void> restoreItem(EstimateItem item) async {
    await db.into(db.estimateItems).insert(item, mode: InsertMode.insertOrReplace);
    await _touch(item.estimateId);
  }
}
