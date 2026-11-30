import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/l10n/strings.dart';
import '../core/search/fuzzy_search.dart';
import '../data/db/database.dart';
import '../data/repositories/catalog_repo.dart';
import '../data/repositories/estimates_repo.dart';
import '../data/repositories/profile_repo.dart';
import '../data/repositories/works_repo.dart';
import '../domain/enums.dart';
import '../domain/estimate_totals.dart';
import '../services/backup_service.dart';
import '../services/media_store.dart';

// ---------- Инфраструктура ----------

/// Переопределяется в main() готовым экземпляром.
final databaseProvider = Provider<AppDatabase>((ref) => throw UnimplementedError());
final mediaStoreProvider = Provider<MediaStore>((ref) => throw UnimplementedError());

final profileRepoProvider = Provider((ref) => ProfileRepo(ref.watch(databaseProvider)));
final catalogRepoProvider = Provider((ref) => CatalogRepo(ref.watch(databaseProvider)));
final worksRepoProvider = Provider((ref) => WorksRepo(ref.watch(databaseProvider)));
final estimatesRepoProvider = Provider((ref) => EstimatesRepo(ref.watch(databaseProvider)));
final backupServiceProvider =
    Provider((ref) => BackupService(ref.watch(databaseProvider), ref.watch(mediaStoreProvider)));

// ---------- Профиль, язык, тема ----------

final profileProvider = StreamProvider<Profile>((ref) => ref.watch(profileRepoProvider).watch());

final stringsProvider = Provider<S>((ref) {
  final lang = ref.watch(profileProvider).valueOrNull?.language ?? 'ru';
  return S.forCode(lang);
});

final themeModeProvider = Provider<ThemeMode>((ref) {
  return switch (ref.watch(profileProvider).valueOrNull?.themeMode) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    _ => ThemeMode.system,
  };
});

/// Название категории на языке интерфейса.
extension CategoryName on CatalogCategory {
  String title(S s) => s.code == 'tg' && nameTg.isNotEmpty ? nameTg : nameRu;
}

// ---------- Справочники ----------

final partCategoriesProvider = StreamProvider<List<CatalogCategory>>(
    (ref) => ref.watch(catalogRepoProvider).watchCategories(CategoryKind.part));
final workCategoriesProvider = StreamProvider<List<CatalogCategory>>(
    (ref) => ref.watch(catalogRepoProvider).watchCategories(CategoryKind.work));

final partsProvider = StreamProvider<List<Part>>((ref) => ref.watch(catalogRepoProvider).watchParts());
final worksProvider = StreamProvider<List<Work>>((ref) => ref.watch(worksRepoProvider).watchWorks());

/// Единый элемент поиска для быстрого добавления.
sealed class Pickable {
  const Pickable();
}

class PickPart extends Pickable {
  final Part part;
  const PickPart(this.part);
}

class PickWork extends Pickable {
  final Work work;
  const PickWork(this.work);
}

/// Индекс поиска по деталям и работам (перестраивается при изменении справочников).
final searchIndexProvider = Provider<FuzzySearch<Pickable>>((ref) {
  final parts = ref.watch(partsProvider).valueOrNull ?? const <Part>[];
  final works = ref.watch(worksProvider).valueOrNull ?? const <Work>[];
  final cats = {
    for (final c in [
      ...?ref.watch(partCategoriesProvider).valueOrNull,
      ...?ref.watch(workCategoriesProvider).valueOrNull,
    ])
      c.id: '${c.nameRu} ${c.nameTg}'
  };
  return FuzzySearch<Pickable>([
    for (final p in parts)
      SearchEntry<Pickable>(
        value: PickPart(p),
        text: '${p.name} ${p.brand} ${p.model} ${p.size} ${p.purpose} ${cats[p.categoryId] ?? ''}',
        popularity: p.useCount,
      ),
    for (final w in works)
      SearchEntry<Pickable>(
        value: PickWork(w),
        text: '${w.name} ${cats[w.categoryId] ?? ''} работа',
        popularity: w.useCount,
      ),
  ]);
});

// ---------- Сметы ----------

final estimateListProvider =
    StreamProvider<List<EstimateListRow>>((ref) => ref.watch(estimatesRepoProvider).watchList());

final estimateProvider =
    StreamProvider.family<Estimate?, int>((ref, id) => ref.watch(estimatesRepoProvider).watchEstimate(id));
final roomsProvider =
    StreamProvider.family<List<Room>, int>((ref, id) => ref.watch(estimatesRepoProvider).watchRooms(id));
final itemsProvider =
    StreamProvider.family<List<EstimateItem>, int>((ref, id) => ref.watch(estimatesRepoProvider).watchItems(id));

/// Живые итоги открытой сметы.
final totalsProvider = Provider.family<EstimateTotals, int>((ref, id) {
  final e = ref.watch(estimateProvider(id)).valueOrNull;
  final items = ref.watch(itemsProvider(id)).valueOrNull;
  if (e == null || items == null) return EstimateTotals.zero;
  return EstimatesRepo.totalsFor(e, items);
});

/// Выбранная комната в открытой смете (куда добавляются позиции).
final selectedRoomProvider = StateProvider.family<int?, int>((ref, estimateId) => null);

/// Позиции, смахнутые пользователем, но ещё не исчезнувшие из потока БД.
final hiddenItemsProvider = StateProvider.family<Set<int>, int>((ref, estimateId) => <int>{});
