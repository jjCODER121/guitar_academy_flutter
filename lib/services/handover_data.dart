import 'dart:typed_data';

import '../core/l10n/handover_strings.dart';
import '../core/l10n/strings.dart';
import '../data/db/database.dart';
import '../data/repositories/handover_repo.dart';
import '../data/repositories/repos.dart';
import '../domain/calc.dart';
import '../domain/enums.dart';
import '../domain/handover.dart';
import 'media_store.dart';

/// Документы сдачи объекта.
enum HDoc { act, materials, warranty, photos }

extension HDocX on HDoc {
  /// Буква в номере: 24-А, 24-М, 24-Г, 24-Ф.
  String letter(S s) => switch (this) {
        HDoc.act => 'А',
        HDoc.materials => 'М',
        HDoc.warranty => 'Г',
        HDoc.photos => 'Ф',
      };
  String tab(S s) => switch (this) {
        HDoc.act => s.h('docAct'),
        HDoc.materials => s.h('docMat'),
        HDoc.warranty => s.h('docWar'),
        HDoc.photos => s.h('docPhoto'),
      };
  String title(S s) => switch (this) {
        HDoc.act => s.h('pdfAct'),
        HDoc.materials => s.h('pdfMat'),
        HDoc.warranty => s.h('pdfWar'),
        HDoc.photos => s.h('pdfPhoto'),
      };
  String fileWord(S s) => switch (this) {
        HDoc.act => s.code == 'tg' ? 'Санад' : 'Акт',
        HDoc.materials => s.code == 'tg' ? 'Феҳрист' : 'Ведомость',
        HDoc.warranty => s.code == 'tg' ? 'Кафолат' : 'Гарантия',
        HDoc.photos => s.code == 'tg' ? 'Ҳисоботи_аксӣ' : 'Фотоотчёт',
      };
}

/// Строка документа сдачи: строка сметы + суммы по факту.
class HLine {
  final int no;
  final EstimateLine line;
  final LineAmounts amounts;
  const HLine(this.no, this.line, this.amounts);
  int get fact => factQty(line);
}

class HPhotoGroup {
  final PhotoGroup group;
  final List<Uint8List> images;
  const HPhotoGroup(this.group, this.images);
}

/// Всё для документов сдачи, посчитанное один раз.
class HandoverData {
  final Profile profile;
  final Estimate estimate;
  final S s;
  final List<EstimateLine> lines; // по порядку комнат, доп. расходы — в конце
  final List<Payment> payments;
  final HandoverSummary sum;
  final List<HPhotoGroup> photos;
  final Uint8List? logo;
  final Uint8List? masterSign;
  final Uint8List? stamp;
  final Uint8List? customerSign;

  HandoverData({
    required this.profile,
    required this.estimate,
    required this.s,
    required this.lines,
    required this.payments,
    required this.sum,
    this.photos = const [],
    this.logo,
    this.masterSign,
    this.stamp,
    this.customerSign,
  });

  DateTime get date => estimate.handoverAt ?? DateTime.now();
  CalcOptions get opt => optionsOf(estimate);
  bool get full => estimate.docKind == DocKind.full;
  String no(HDoc d) => handoverNo(estimate.number, d.letter(s));

  /// 1. Работы (оплата труда): строки с ценой услуги.
  List<HLine> get works {
    var n = 0;
    final out = <HLine>[];
    if (!full) return out;
    for (final l in lines) {
      final c = factCalc(l);
      if (l.kind == ItemKind.extra || !Calc.isVisible(c, opt) || l.servicePrice == 0) continue;
      out.add(HLine(++n, l, LineAmounts(0, Calc.line(c, opt).service)));
    }
    return out;
  }

  /// 2. Материалы и доп. расходы: строки с ценой детали (и материалы заказчика).
  List<HLine> get materials {
    var n = 0;
    final out = <HLine>[];
    for (final l in lines) {
      final c = factCalc(l);
      if (l.kind == ItemKind.work || !Calc.isVisible(c, opt) || l.partPrice == 0) continue;
      if (factQty(l) == 0 && !l.overEstimate) continue;
      out.add(HLine(++n, l, LineAmounts(Calc.line(c, opt).parts, 0)));
    }
    return out;
  }

  /// Гарантия: работы и оборудование, установленные по факту.
  List<HLine> get warranty {
    var n = 0;
    return [
      for (final l in lines)
        if (l.kind != ItemKind.extra && factQty(l) > 0 && warrantyOf(l, profile.warrantyMonths) > 0)
          HLine(++n, l, const LineAmounts(0, 0)),
    ];
  }

  List<String> get leftovers => decodeLeftovers(estimate.leftoversJson);
  List<HandedDoc> get handedDocs => decodeDocs(estimate.docsHandedJson).where((d) => d.on).toList();

  /// Акт_24-А_Клиент_15-12-2026
  String fileBase(HDoc? d) {
    final dt = date;
    final date2 = '${dt.day.toString().padLeft(2, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.year}';
    final word = d == null ? (s.code == 'tg' ? 'Супоридан' : 'Сдача_объекта') : d.fileWord(s);
    final num = d == null ? '${estimate.number}' : no(d);
    final client = estimate.clientName.trim();
    return [word, num, if (client.isNotEmpty) client, date2]
        .join('_')
        .replaceAll(RegExp(r'[\\/:*?"<>|]+'), '')
        .replaceAll(RegExp(r'\s+'), '_');
  }

  /// Строки по порядку документа: комнаты по порядку, доп. расходы последними.
  static List<EstimateLine> ordered(List<Room> rooms, List<EstimateLine> all) {
    final order = {for (var i = 0; i < rooms.length; i++) rooms[i].id: i};
    final list = [...all];
    int key(EstimateLine l) => l.kind == ItemKind.extra ? 1 << 20 : (order[l.roomId] ?? 999);
    list.sort((a, b) {
      final k = key(a).compareTo(key(b));
      if (k != 0) return k;
      final o = (a.overEstimate ? 1 : 0).compareTo(b.overEstimate ? 1 : 0);
      if (o != 0) return o;
      return a.sort.compareTo(b.sort);
    });
    return list;
  }

  static Future<HandoverData> load({
    required AppDatabase db,
    required MediaStore media,
    required int estimateId,
    required S s,
    bool withPhotos = true,
  }) async {
    final h = HandoverRepo(db);
    final e = (await EstimatesRepo(db).get(estimateId))!;
    final profile = await ProfileRepo(db).get();
    final rooms = await EstimatesRepo(db).getRooms(estimateId);
    final all = await h.getAllLines(estimateId);
    final pays = await h.getPayments(estimateId);
    Future<Uint8List?> read(String? name) async => (await media.file(name))?.readAsBytes();
    final groups = <HPhotoGroup>[];
    if (withPhotos) {
      final photos = await h.getPhotos(estimateId);
      for (final g in await h.getGroups(estimateId)) {
        final imgs = <Uint8List>[];
        for (final p in photos.where((p) => p.groupId == g.id)) {
          final b = await read(p.file);
          if (b != null) imgs.add(b);
        }
        groups.add(HPhotoGroup(g, imgs));
      }
    }
    return HandoverData(
      profile: profile,
      estimate: e,
      s: s,
      lines: ordered(rooms, all),
      payments: pays,
      sum: HandoverSummary.of(e, all, pays),
      photos: groups,
      logo: await read(profile.logoFile),
      masterSign: e.signMode == 'mine' ? await read(profile.signatureFile) : null,
      stamp: e.signMode != 'none' && e.showStamp ? await read(profile.stampFile) : null,
      customerSign: await read(e.handoverSignFile),
    );
  }
}
