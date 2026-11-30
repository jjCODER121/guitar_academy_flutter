import '../core/l10n/strings.dart';
import '../data/db/database.dart';
import '../data/repositories/estimates_repo.dart';
import '../domain/estimate_totals.dart';

/// Комната со своими позициями — готовые данные для экспорта.
class RoomBlock {
  final String name;
  final List<EstimateItem> items;
  const RoomBlock(this.name, this.items);
}

/// Всё, что нужно для печати сметы. Собирается один раз из БД.
class EstimateDocument {
  final Profile profile;
  final Estimate estimate;
  final List<RoomBlock> blocks;
  final EstimateTotals totals;
  final S s;

  EstimateDocument({required this.profile, required this.estimate, required this.blocks, required this.totals, required this.s});

  String get currency => estimate.currencySymbol;

  static Future<EstimateDocument> load(AppDatabase db, int estimateId, Profile profile, S s) async {
    final repo = EstimatesRepo(db);
    final e = (await repo.getEstimate(estimateId))!;
    final rooms = await repo.getRooms(estimateId);
    final items = await repo.getItems(estimateId);
    final blocks = <RoomBlock>[];
    final orphan = items.where((i) => i.roomId == null || !rooms.any((r) => r.id == i.roomId)).toList();
    if (orphan.isNotEmpty) blocks.add(RoomBlock(s.commonRoom, orphan));
    for (final r in rooms) {
      final its = items.where((i) => i.roomId == r.id).toList();
      if (its.isNotEmpty) blocks.add(RoomBlock(r.name, its));
    }
    return EstimateDocument(
      profile: profile,
      estimate: e,
      blocks: blocks,
      totals: EstimatesRepo.totalsFor(e, items),
      s: s,
    );
  }

  /// Безопасное имя файла: Smeta_2026-001_Иванов
  String fileBaseName() {
    final client = estimate.clientName.trim().isEmpty ? '' : '_${estimate.clientName.trim()}';
    return 'Smeta_${estimate.number}$client'.replaceAll(RegExp(r'[\\/:*?"<>|\s]+'), '_');
  }
}
