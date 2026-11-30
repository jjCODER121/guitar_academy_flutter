import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

// Нужен сгенерированному коду (конвертеры textEnum).
import '../../domain/enums.dart';
import '../seed/seeder.dart';
import 'tables.dart';

export 'tables.dart';

part 'database.g.dart';

@DriftDatabase(tables: [
  Profiles,
  Categories,
  Parts,
  Works,
  WorkLinks,
  Clients,
  Estimates,
  Rooms,
  EstimateItems,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? driftDatabase(name: 'smeta_master'));

  /// Для тестов: in-memory БД.
  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await customStatement('CREATE INDEX idx_items_estimate ON estimate_items (estimate_id)');
          await customStatement('CREATE INDEX idx_rooms_estimate ON rooms (estimate_id)');
          await customStatement('CREATE INDEX idx_links_part ON work_links (part_id)');
          await customStatement('CREATE INDEX idx_links_cat ON work_links (part_category_id)');
          await Seeder(this).seedAll();
        },
        onUpgrade: (m, from, to) async {
          // Будущие миграции: if (from < 2) { await m.addColumn(...); }
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
          // Профиль должен существовать всегда.
          await into(profiles).insert(
            const ProfilesCompanion(id: Value(1)),
            mode: InsertMode.insertOrIgnore,
          );
        },
      );

  /// Список всех таблиц в порядке, безопасном для вставки (родители раньше детей).
  /// Используется резервным копированием.
  List<TableInfo<Table, dynamic>> get tablesInInsertOrder => [
        profiles,
        categories,
        parts,
        works,
        workLinks,
        clients,
        estimates,
        rooms,
        estimateItems,
      ];
}
