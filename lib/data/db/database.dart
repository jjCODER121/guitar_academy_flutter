import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/utils/platform.dart';

// Нужен сгенерированному коду (конвертеры textEnum).
import '../../domain/enums.dart';
import '../seed/seeder.dart';
import 'tables.dart';

export 'tables.dart';

part 'database.g.dart';

@DriftDatabase(tables: [Profiles, Categories, CatalogItems, Clients, Estimates, Rooms, EstimateLines, Payments, PhotoGroups, Photos])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(executor ??
            driftDatabase(
              name: 'smeta_master_v2',
              // На ПК — в AppData, а не в «Документах». На телефоне путь прежний.
              native: isDesktop ? const DriftNativeOptions(databaseDirectory: getApplicationSupportDirectory) : null,
            ));

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await customStatement('CREATE INDEX idx_lines_estimate ON estimate_lines (estimate_id)');
          await customStatement('CREATE INDEX idx_rooms_estimate ON rooms (estimate_id)');
          await Seeder(this).seedAll();
        },
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            // v2: управляемые условия и подписи.
            await m.addColumn(profiles, profiles.conditionsJson);
            await m.addColumn(profiles, profiles.signatureFile);
            await m.addColumn(profiles, profiles.stampFile);
            await m.addColumn(profiles, profiles.signLock);
            await m.addColumn(profiles, profiles.pinHash);
            await m.addColumn(estimates, estimates.conditionsJson);
            await m.addColumn(estimates, estimates.signMode);
            await m.addColumn(estimates, estimates.showStamp);
            await m.addColumn(estimates, estimates.customerSign);
            await m.addColumn(estimates, estimates.customerSignFile);
            await m.addColumn(estimates, estimates.signedAt);
            await m.addColumn(estimates, estimates.locked);
          }
          if (from < 3) {
            // v3: сдача объекта — факт, оплаты, материалы, гарантия, фото.
            await m.addColumn(estimates, estimates.handoverAt);
            await m.addColumn(estimates, estimates.handoverSignFile);
            await m.addColumn(estimates, estimates.handoverSignedAt);
            await m.addColumn(estimates, estimates.leftoversJson);
            await m.addColumn(estimates, estimates.docsHandedJson);
            await m.addColumn(estimateLines, estimateLines.factQtyMilli);
            await m.addColumn(estimateLines, estimateLines.overEstimate);
            await m.addColumn(estimateLines, estimateLines.byCustomer);
            await m.addColumn(estimateLines, estimateLines.warrantyMonths);
            await m.createTable(payments);
            await m.createTable(photoGroups);
            await m.createTable(photos);
          }
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
          await into(profiles).insert(const ProfilesCompanion(id: Value(1)), mode: InsertMode.insertOrIgnore);
        },
      );

  /// Таблицы в порядке, безопасном для вставки (родители раньше детей).
  List<TableInfo<Table, dynamic>> get tablesInInsertOrder =>
      [profiles, categories, catalogItems, clients, estimates, rooms, estimateLines, payments, photoGroups, photos];
}
