import 'package:drift/drift.dart';

import '../../domain/enums.dart';
import '../db/database.dart';
import 'seed_data.dart';

/// Наполняет пустую базу стартовым каталогом и прайсом работ.
class Seeder {
  final AppDatabase db;
  Seeder(this.db);

  static int _toDirams(num somoni) => (somoni * 100).round();

  Future<void> seedAll() async {
    final now = DateTime.now();
    await db.transaction(() async {
      final partCatIds = <String, int>{};
      var sort = 0;
      for (final c in seedPartCategories) {
        partCatIds[c.key] = await db.into(db.categories).insert(CategoriesCompanion.insert(
              kind: CategoryKind.part,
              nameRu: c.ru,
              nameTg: Value(c.tg),
              sort: Value(sort++),
            ));
      }
      final workCatIds = <String, int>{};
      sort = 0;
      for (final c in seedWorkCategories) {
        workCatIds[c.key] = await db.into(db.categories).insert(CategoriesCompanion.insert(
              kind: CategoryKind.work,
              nameRu: c.ru,
              nameTg: Value(c.tg),
              sort: Value(sort++),
            ));
      }

      // Детали
      final insertedParts = <({int id, String cat, String text})>[];
      for (final p in seedParts) {
        final id = await db.into(db.parts).insert(PartsCompanion.insert(
              name: p.name,
              categoryId: Value(partCatIds[p.cat]),
              brand: Value(p.brand),
              model: Value(p.model),
              size: Value(p.size),
              purpose: Value(p.purpose),
              unit: Value(p.unit),
              priceDirams: Value(_toDirams(p.price)),
              priceDate: Value(now),
              isCustom: const Value(false),
            ));
        insertedParts.add((id: id, cat: p.cat, text: '${p.name} ${p.size}'.toLowerCase()));
      }

      // Работы и связи
      for (final w in seedWorks) {
        final workId = await db.into(db.works).insert(WorksCompanion.insert(
              name: w.name,
              categoryId: Value(workCatIds[w.cat]),
              unit: Value(w.unit),
              priceDirams: Value(_toDirams(w.price)),
              isCustom: const Value(false),
            ));

        if (w.forPartWords.isEmpty) {
          // Связь на уровне категории: все детали категории.
          for (final catKey in w.forPartCats) {
            await db.into(db.workLinks).insert(WorkLinksCompanion.insert(
                  workId: workId,
                  partCategoryId: Value(partCatIds[catKey]),
                ));
          }
        } else {
          // Связь на уровне конкретных деталей по словам в названии.
          final words = w.forPartWords.map((e) => e.toLowerCase()).toList();
          for (final p in insertedParts) {
            if (w.forPartCats.isNotEmpty && !w.forPartCats.contains(p.cat)) continue;
            if (words.any(p.text.contains)) {
              await db.into(db.workLinks).insert(WorkLinksCompanion.insert(
                    workId: workId,
                    partId: Value(p.id),
                  ));
            }
          }
        }
      }
    });
  }
}
