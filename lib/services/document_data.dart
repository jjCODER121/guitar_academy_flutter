import 'dart:typed_data';

import '../core/l10n/strings.dart';
import '../core/utils/money.dart';
import '../data/db/database.dart';
import '../data/repositories/repos.dart';
import '../domain/calc.dart';
import '../domain/conditions.dart';
import '../domain/enums.dart';
import 'media_store.dart';

class DocLine {
  final int no;
  final EstimateLine line;
  final LineAmounts amounts;
  const DocLine(this.no, this.line, this.amounts);
}

class DocRoom {
  final String name;
  final List<DocLine> lines;
  const DocRoom(this.name, this.lines);
  int get total => lines.fold(0, (a, l) => a + l.amounts.sum);
}

/// Всё для PDF и Excel, посчитанное один раз через [Calc].
class DocumentData {
  final Profile profile;
  final Estimate estimate;
  final DocKind kind;
  final List<DocRoom> rooms;
  final Totals totals;
  final Uint8List? logo;
  final String? logoExt;
  final S s;

  /// Включённые условия с подставленными значениями (пусто — блок не печатается).
  final List<String> conditions;

  /// Подписи: none | lines | mine.
  final String signMode;
  final bool showStamp;
  final bool showCustomer;
  final Uint8List? masterSign;
  final Uint8List? stamp;
  final Uint8List? customerSign;
  final DateTime? signedAt;

  DocumentData({
    this.conditions = const [],
    this.signMode = 'lines',
    this.showStamp = false,
    this.showCustomer = true,
    this.masterSign,
    this.stamp,
    this.customerSign,
    this.signedAt,
    required this.profile,
    required this.estimate,
    required this.kind,
    required this.rooms,
    required this.totals,
    required this.logo,
    required this.logoExt,
    required this.s,
  });

  bool get full => kind == DocKind.full;

  static Future<DocumentData> load({
    required AppDatabase db,
    required MediaStore media,
    required int estimateId,
    required DocKind kind,
    required S s,
  }) async {
    final repo = EstimatesRepo(db);
    final profile = await ProfileRepo(db).get();
    final e = (await repo.get(estimateId))!;
    final rooms = await repo.getRooms(estimateId);
    final lines = await repo.getLines(estimateId);
    Future<Uint8List?> read(String? name) async => (await media.file(name))?.readAsBytes();
    return assemble(
      profile: profile,
      estimate: e,
      rooms: rooms,
      lines: lines,
      kind: kind,
      logo: await read(profile.logoFile),
      s: s,
      masterSign: e.signMode == 'mine' ? await read(profile.signatureFile) : null,
      stamp: e.signMode != 'none' && e.showStamp ? await read(profile.stampFile) : null,
      customerSign: e.customerSign ? await read(e.customerSignFile) : null,
    );
  }

  /// Сборка документа из готовых данных (используется и в тестах).
  static DocumentData assemble({
    required Profile profile,
    required Estimate estimate,
    required List<Room> rooms,
    required List<EstimateLine> lines,
    required DocKind kind,
    required Uint8List? logo,
    required S s,
    Uint8List? masterSign,
    Uint8List? stamp,
    Uint8List? customerSign,
  }) {
    final opt = optionsOf(estimate, kind: kind);
    var no = 0;
    final docRooms = <DocRoom>[];
    bool visible(EstimateLine l) => Calc.isVisible(toCalc(l), opt);
    for (final r in rooms) {
      // Доп. расходы в комнатах не показываются — они собираются в свой раздел.
      final rl = lines.where((l) => l.roomId == r.id && l.kind != ItemKind.extra && visible(l));
      final dl = [for (final l in rl) DocLine(++no, l, Calc.line(toCalc(l), opt))];
      if (dl.isNotEmpty) docRooms.add(DocRoom(r.name, dl));
    }
    // Раздел «Дополнительные расходы» — автоматически и всегда последним.
    final extras = [for (final l in lines.where((l) => l.kind == ItemKind.extra && visible(l))) DocLine(++no, l, Calc.line(toCalc(l), opt))];
    if (extras.isNotEmpty) docRooms.add(DocRoom(s.extrasSection, extras));
    return DocumentData(
      profile: profile,
      estimate: estimate,
      kind: kind,
      rooms: docRooms,
      totals: Calc.totals(lines.map(toCalc), opt),
      logo: logo,
      logoExt: logo == null ? null : (logo.length > 2 && logo[0] == 0x89 ? 'png' : 'jpg'),
      s: s,
      conditions: Conditions.printable(
        Conditions.forEstimate(estimate.conditionsJson, Conditions.parseTemplate(profile.conditionsJson, s.defaultConditions)),
        CondValues(
          priceDays: profile.priceValidDays,
          warrantyMonths: profile.warrantyMonths,
          advancePercent: estimate.advancePercent,
          workTerm: estimate.workTerm,
        ),
      ),
      signMode: estimate.signMode,
      showStamp: estimate.signMode != 'none' && estimate.showStamp && stamp != null,
      showCustomer: estimate.customerSign,
      masterSign: estimate.signMode == 'mine' ? masterSign : null,
      stamp: stamp,
      customerSign: estimate.customerSign ? customerSign : null,
      signedAt: estimate.signedAt,
    );
  }

  /// Смета_24_Клиент_30-11-2026
  String fileBase() {
    final d = estimate.date;
    final date = '${d.day.toString().padLeft(2, '0')}-${d.month.toString().padLeft(2, '0')}-${d.year}';
    final client = estimate.clientName.trim();
    final parts = [s.fileWord, '${estimate.number}', if (client.isNotEmpty) client, date];
    return parts.join('_').replaceAll(RegExp(r'[\\/:*?"<>|]+'), '').replaceAll(RegExp(r'\s+'), '_');
  }

  String money(int d) => Money.format(d);
}
