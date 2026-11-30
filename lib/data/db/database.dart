import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

// Нужен сгенерированному коду (конвертеры textEnum).
import '../../domain/enums.dart';
import '../seed/seeder.dart';
import 'tables.dart';

export 'tables.dart';

part 'database.g.dart';

@DriftDatabase(tables: [Profiles, Categories, CatalogItems, Clients, Estimates, Rooms, EstimateLines])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? driftDatabase(name: 'smeta_master_v2'));

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await customStatement('CREATE INDEX idx_lines_estimate ON estimate_lines (estimate_id)');
          await customStatement('CREATE INDEX idx_rooms_estimate ON rooms (estimate_id)');
          await Seeder(this).seedAll();
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
          await into(profiles).insert(const ProfilesCompanion(id: Value(1)), mode: InsertMode.insertOrIgnore);
        },
      );

  /// Таблицы в порядке, безопасном для вставки (родители раньше детей).
  List<TableInfo<Table, dynamic>> get tablesInInsertOrder =>
      [profiles, categories, catalogItems, clients, estimates, rooms, estimateLines];
}
