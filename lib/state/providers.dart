import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/l10n/strings.dart';
import '../data/db/database.dart';
import '../data/repositories/repos.dart';
import '../domain/calc.dart';
import '../services/backup_service.dart';
import '../services/media_store.dart';

final databaseProvider = Provider<AppDatabase>((ref) => throw UnimplementedError());
final mediaProvider = Provider<MediaStore>((ref) => throw UnimplementedError());

final profileRepo = Provider((ref) => ProfileRepo(ref.watch(databaseProvider)));
final catalogRepo = Provider((ref) => CatalogRepo(ref.watch(databaseProvider)));
final clientsRepo = Provider((ref) => ClientsRepo(ref.watch(databaseProvider)));
final estimatesRepo = Provider((ref) => EstimatesRepo(ref.watch(databaseProvider)));
final backupService = Provider((ref) => BackupService(ref.watch(databaseProvider), ref.watch(mediaProvider)));

final profileProvider = StreamProvider<Profile>((ref) => ref.watch(profileRepo).watch());

final stringsProvider = Provider<S>((ref) => S.forCode(ref.watch(profileProvider).valueOrNull?.language ?? 'ru'));

final themeModeProvider = Provider<ThemeMode>((ref) => switch (ref.watch(profileProvider).valueOrNull?.themeMode) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    });

final categoriesProvider = StreamProvider<List<CatalogCategory>>((ref) => ref.watch(catalogRepo).watchCategories());
final catalogProvider = StreamProvider<List<CatalogItem>>((ref) => ref.watch(catalogRepo).watchItems());
final clientsProvider = StreamProvider<List<Client>>((ref) => ref.watch(clientsRepo).watchAll());
final summariesProvider = StreamProvider<List<EstimateSummary>>((ref) => ref.watch(estimatesRepo).watchSummaries());

final estimateProvider = StreamProvider.family<Estimate?, int>((ref, id) => ref.watch(estimatesRepo).watch(id));
final roomsProvider = StreamProvider.family<List<Room>, int>((ref, id) => ref.watch(estimatesRepo).watchRooms(id));
final linesProvider = StreamProvider.family<List<EstimateLine>, int>((ref, id) => ref.watch(estimatesRepo).watchLines(id));

/// Живые итоги сметы в её текущем виде документа.
final totalsProvider = Provider.family<Totals, int>((ref, id) {
  final e = ref.watch(estimateProvider(id)).valueOrNull;
  final lines = ref.watch(linesProvider(id)).valueOrNull;
  if (e == null || lines == null) return Totals.zero;
  return totalsOf(e, lines);
});

/// Открытая вкладка-комната в смете.
final selectedRoomProvider = StateProvider.family<int?, int>((ref, id) => null);

/// Строки, смахнутые свайпом, пока поток БД ещё не обновился.
final hiddenLinesProvider = StateProvider.family<Set<int>, int>((ref, id) => <int>{});

extension CategoryTitle on CatalogCategory {
  String title(S s) => s.code == 'tg' && nameTg.isNotEmpty ? nameTg : nameRu;
}
