import 'package:drift/drift.dart';

import '../../domain/calc.dart';
import '../../domain/enums.dart';
import '../db/database.dart';

// ============================================================ Профиль

class ProfileRepo {
  final AppDatabase db;
  ProfileRepo(this.db);

  SimpleSelectStatement<$ProfilesTable, Profile> _q() => db.select(db.profiles)..where((p) => p.id.equals(1));

  Stream<Profile> watch() => _q().watchSingle();
  Future<Profile> get() => _q().getSingle();

  Future<void> update(ProfilesCompanion data) =>
      (db.update(db.profiles)..where((p) => p.id.equals(1))).write(data);

  /// Следующий номер сметы (24, 25, …).
  Future<int> takeNextNumber() => db.transaction(() async {
        final n = (await get()).nextEstimateNo;
        await update(ProfilesCompanion(nextEstimateNo: Value(n + 1)));
        return n;
      });
}

// ============================================================ Каталог

class CatalogRepo {
  final AppDatabase db;
  CatalogRepo(this.db);

  Stream<List<CatalogCategory>> watchCategories() =>
      (db.select(db.categories)..orderBy([(c) => OrderingTerm.asc(c.sort), (c) => OrderingTerm.asc(c.id)])).watch();

  Future<List<CatalogCategory>> getCategories() =>
      (db.select(db.categories)..orderBy([(c) => OrderingTerm.asc(c.sort)])).get();

  Future<int> addCategory(String name) =>
      db.into(db.categories).insert(CategoriesCompanion.insert(nameRu: name, sort: const Value(999)));

  Stream<List<CatalogItem>> watchItems() => (db.select(db.catalogItems)
        ..where((i) => i.archived.equals(false))
        ..orderBy([(i) => OrderingTerm.desc(i.useCount), (i) => OrderingTerm.asc(i.name)]))
      .watch();

  Future<List<CatalogItem>> getItems() =>
      (db.select(db.catalogItems)..where((i) => i.archived.equals(false))).get();

  Future<CatalogItem?> getItem(int id) =>
      (db.select(db.catalogItems)..where((i) => i.id.equals(id))).getSingleOrNull();

  Future<int> save(CatalogItemsCompanion data) async {
    if (data.id.present) {
      await (db.update(db.catalogItems)..where((i) => i.id.equals(data.id.value))).write(data);
      return data.id.value;
    }
    return db.into(db.catalogItems).insert(data);
  }

  /// Правка цены прямо в таблице каталога или при добавлении в смету.
  Future<void> updatePrices(int id, {int? part, int? service}) =>
      (db.update(db.catalogItems)..where((i) => i.id.equals(id))).write(CatalogItemsCompanion(
        partPrice: part == null ? const Value.absent() : Value(part),
        servicePrice: service == null ? const Value.absent() : Value(service),
        priceDate: Value(DateTime.now()),
      ));

  Future<void> delete(int id) => (db.delete(db.catalogItems)..where((i) => i.id.equals(id))).go();
}

// ============================================================ Клиенты

class ClientsRepo {
  final AppDatabase db;
  ClientsRepo(this.db);

  Stream<List<Client>> watchAll() =>
      (db.select(db.clients)..orderBy([(c) => OrderingTerm.asc(c.name)])).watch();

  Future<Client?> get(int id) => (db.select(db.clients)..where((c) => c.id.equals(id))).getSingleOrNull();

  Future<int> save(ClientsCompanion data) async {
    if (data.id.present) {
      await (db.update(db.clients)..where((c) => c.id.equals(data.id.value))).write(data);
      return data.id.value;
    }
    return db.into(db.clients).insert(data);
  }

  Future<void> delete(int id) => (db.delete(db.clients)..where((c) => c.id.equals(id))).go();
}

// ============================================================ Сметы

/// Строка списка «Мои сметы».
class EstimateSummary {
  final Estimate estimate;
  final Totals totals;
  final int lineCount;
  final int roomCount;
  const EstimateSummary(this.estimate, this.totals, this.lineCount, this.roomCount);
}

CalcLine toCalc(EstimateLine l) => CalcLine(
    kind: l.kind, qtyMilli: l.qtyMilli, partPrice: l.partPrice, servicePrice: l.servicePrice, isTaxi: l.isTaxi);

CalcOptions optionsOf(Estimate e, {DocKind? kind}) => CalcOptions(
      docKind: kind ?? e.docKind,
      discount: e.discount,
      advancePercent: e.advancePercent,
      taxiSeparate: e.taxiSeparate,
    );

Totals totalsOf(Estimate e, List<EstimateLine> lines, {DocKind? kind}) =>
    Calc.totals(lines.map(toCalc), optionsOf(e, kind: kind));

/// Описание строки из полей каталога: «Pro Aqua, холодная и горячая вода».
String describe(CatalogItem i) {
  final brandModel = [i.brand, i.model].where((s) => s.trim().isNotEmpty).join(' ');
  final size = i.size.isNotEmpty && !i.name.contains(i.size) ? i.size : '';
  return [brandModel, size, i.purpose].where((s) => s.trim().isNotEmpty).join(', ');
}

class EstimatesRepo {
  final AppDatabase db;
  EstimatesRepo(this.db);

  Stream<List<EstimateSummary>> watchSummaries() {
    final q = db.select(db.estimates)..orderBy([(e) => OrderingTerm.desc(e.updatedAt)]);
    return q.watch().asyncMap((list) async {
      final lines = (await db.select(db.estimateLines).get()).where((l) => !l.overEstimate);
      final rooms = await db.select(db.rooms).get();
      final byEst = <int, List<EstimateLine>>{};
      for (final l in lines) {
        (byEst[l.estimateId] ??= []).add(l);
      }
      return [
        for (final e in list)
          EstimateSummary(
            e,
            totalsOf(e, byEst[e.id] ?? const []),
            (byEst[e.id] ?? const []).length,
            rooms.where((r) => r.estimateId == e.id).length,
          ),
      ];
    });
  }

  Stream<List<Estimate>> watchByClient(int clientId) => (db.select(db.estimates)
        ..where((e) => e.clientId.equals(clientId))
        ..orderBy([(e) => OrderingTerm.desc(e.date)]))
      .watch();

  Stream<Estimate?> watch(int id) => (db.select(db.estimates)..where((e) => e.id.equals(id))).watchSingleOrNull();
  Future<Estimate?> get(int id) => (db.select(db.estimates)..where((e) => e.id.equals(id))).getSingleOrNull();

  Stream<List<Room>> watchRooms(int id) => (db.select(db.rooms)
        ..where((r) => r.estimateId.equals(id))
        ..orderBy([(r) => OrderingTerm.asc(r.sort), (r) => OrderingTerm.asc(r.id)]))
      .watch();
  Future<List<Room>> getRooms(int id) => (db.select(db.rooms)
        ..where((r) => r.estimateId.equals(id))
        ..orderBy([(r) => OrderingTerm.asc(r.sort), (r) => OrderingTerm.asc(r.id)]))
      .get();

  /// Строки сметы (без работ «сверх сметы» — они только в акте).
  Stream<List<EstimateLine>> watchLines(int id) => (db.select(db.estimateLines)
        ..where((l) => l.estimateId.equals(id) & l.overEstimate.equals(false))
        ..orderBy([(l) => OrderingTerm.asc(l.sort), (l) => OrderingTerm.asc(l.id)]))
      .watch();
  Future<List<EstimateLine>> getLines(int id) => (db.select(db.estimateLines)
        ..where((l) => l.estimateId.equals(id) & l.overEstimate.equals(false))
        ..orderBy([(l) => OrderingTerm.asc(l.sort), (l) => OrderingTerm.asc(l.id)]))
      .get();

  Future<int> create({required int number, required int advancePercent, required String firstRoom}) =>
      db.transaction(() async {
        final id = await db.into(db.estimates).insert(EstimatesCompanion.insert(
              number: number,
              date: DateTime.now(),
              advancePercent: Value(advancePercent),
            ));
        await db.into(db.rooms).insert(RoomsCompanion.insert(estimateId: id, name: firstRoom));
        return id;
      });

  /// Любое изменение сразу пишется в базу и обновляет updatedAt.
  Future<void> update(int id, EstimatesCompanion data) => (db.update(db.estimates)..where((e) => e.id.equals(id)))
      .write(data.copyWith(updatedAt: Value(DateTime.now())));

  Future<void> _touch(int id) => update(id, const EstimatesCompanion());

  Future<void> delete(int id) => (db.delete(db.estimates)..where((e) => e.id.equals(id))).go();

  Future<int> duplicate(int id, int newNumber) => db.transaction(() async {
        final src = (await get(id))!;
        final newId = await db.into(db.estimates).insert(src.toCompanion(true).copyWith(
              id: const Value.absent(),
              number: Value(newNumber),
              date: Value(DateTime.now()),
              status: const Value(EstimateStatus.draft),
              updatedAt: Value(DateTime.now()),
              // Новая версия — без подписи заказчика и не заблокирована.
              customerSignFile: const Value(null),
              signedAt: const Value(null),
              locked: const Value(false),
              // Сдача объекта в новой версии начинается заново.
              handoverAt: const Value(null),
              handoverSignFile: const Value(null),
              handoverSignedAt: const Value(null),
              leftoversJson: const Value(''),
              docsHandedJson: const Value(''),
            ));
        final map = <int, int>{};
        for (final r in await getRooms(id)) {
          map[r.id] = await db
              .into(db.rooms)
              .insert(r.toCompanion(true).copyWith(id: const Value.absent(), estimateId: Value(newId)));
        }
        for (final l in await getLines(id)) {
          await db.into(db.estimateLines).insert(l.toCompanion(true).copyWith(
                id: const Value.absent(),
                estimateId: Value(newId),
                roomId: Value(map[l.roomId]!),
                factQtyMilli: const Value(null),
                byCustomer: const Value(false),
              ));
        }
        return newId;
      });

  /// Заказчик расписался: подпись в смету, статус «Согласована», смета блокируется.
  Future<void> signByCustomer(int id, String signFile) => update(
        id,
        EstimatesCompanion(
          customerSignFile: Value(signFile),
          signedAt: Value(DateTime.now()),
          customerSign: const Value(true),
          status: const Value(EstimateStatus.approved),
          locked: const Value(true),
        ),
      );

  // ---- комнаты
  Future<int> addRoom(int estimateId, String name) async {
    final n = (await getRooms(estimateId)).length;
    final id = await db.into(db.rooms).insert(RoomsCompanion.insert(estimateId: estimateId, name: name, sort: Value(n)));
    await _touch(estimateId);
    return id;
  }

  Future<void> renameRoom(Room r, String name) async {
    await (db.update(db.rooms)..where((x) => x.id.equals(r.id))).write(RoomsCompanion(name: Value(name)));
    await _touch(r.estimateId);
  }

  Future<void> deleteRoom(Room r) async {
    await (db.delete(db.rooms)..where((x) => x.id.equals(r.id))).go();
    await _touch(r.estimateId);
  }

  // ---- строки
  Future<int> _nextSort(int estimateId) async {
    final mx = db.estimateLines.sort.max();
    final row = await (db.selectOnly(db.estimateLines)
          ..addColumns([mx])
          ..where(db.estimateLines.estimateId.equals(estimateId)))
        .getSingle();
    return (row.read(mx) ?? 0) + 1;
  }

  /// Добавить из каталога. Цены в строку копируются; если мастер изменил
  /// цену при добавлении — новая цена сохраняется и в каталог.
  Future<int> addFromCatalog({
    required int estimateId,
    required int roomId,
    required CatalogItem item,
    required int qtyMilli,
    required int partPrice,
    required int servicePrice,
    bool overEstimate = false,
  }) =>
      db.transaction(() async {
        // У доп. расходов цены услуги нет.
        if (item.kind == ItemKind.extra) servicePrice = 0;
        final id = await db.into(db.estimateLines).insert(EstimateLinesCompanion.insert(
              estimateId: estimateId,
              roomId: roomId,
              catalogItemId: Value(item.id),
              kind: item.kind,
              name: item.name,
              description: Value(describe(item)),
              unit: Value(item.unit),
              qtyMilli: Value(qtyMilli),
              partPrice: Value(partPrice),
              servicePrice: Value(servicePrice),
              isTaxi: Value(item.isTaxi),
              sort: Value(await _nextSort(estimateId)),
              overEstimate: Value(overEstimate),
            ));
        final priceChanged = partPrice != item.partPrice || servicePrice != item.servicePrice;
        await (db.update(db.catalogItems)..where((i) => i.id.equals(item.id))).write(CatalogItemsCompanion(
          useCount: Value(item.useCount + 1),
          partPrice: Value(partPrice),
          servicePrice: Value(servicePrice),
          priceDate: priceChanged ? Value(DateTime.now()) : const Value.absent(),
        ));
        await _touch(estimateId);
        return id;
      });

  Future<void> updateLine(EstimateLine l) async {
    await db.update(db.estimateLines).replace(l);
    await _touch(l.estimateId);
  }

  Future<void> deleteLine(EstimateLine l) async {
    await (db.delete(db.estimateLines)..where((x) => x.id.equals(l.id))).go();
    await _touch(l.estimateId);
  }

  Future<void> restoreLine(EstimateLine l) async {
    await db.into(db.estimateLines).insert(l, mode: InsertMode.insertOrReplace);
    await _touch(l.estimateId);
  }
}

/// Данные клиента копируются в смету.
EstimatesCompanion estimateForClient(Client c) => EstimatesCompanion(
      clientId: Value(c.id),
      clientName: Value(c.name),
      clientPhone: Value(c.phone),
      address: Value(c.address),
    );
