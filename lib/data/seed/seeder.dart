import 'package:drift/drift.dart';

import '../db/database.dart';
import 'seed_data.dart';

/// Заполняет пустую базу примерами при первом запуске.
class Seeder {
  final AppDatabase db;
  Seeder(this.db);

  static int _d(num somoni) => (somoni * 100).round();

  Future<void> seedAll() async {
    final now = DateTime.now();
    await db.transaction(() async {
      final ids = <String, int>{};
      var sort = 0;
      for (final c in seedCategories) {
        ids[c.key] = await db.into(db.categories).insert(
            CategoriesCompanion.insert(nameRu: c.ru, nameTg: Value(c.tg), sort: Value(sort++)));
      }
      for (final i in seedItems) {
        await db.into(db.catalogItems).insert(CatalogItemsCompanion.insert(
              kind: i.kind,
              name: i.name,
              categoryId: Value(ids[i.cat]),
              brand: Value(i.brand),
              model: Value(i.model),
              size: Value(i.size),
              purpose: Value(i.purpose),
              unit: Value(i.unit),
              partPrice: Value(_d(i.part)),
              servicePrice: Value(_d(i.service)),
              priceDate: Value(now),
              isTaxi: Value(i.taxi),
              isCustom: const Value(false),
            ));
      }
    });
  }
}
