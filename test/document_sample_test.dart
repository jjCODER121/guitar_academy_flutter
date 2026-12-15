import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:drift/drift.dart' show Value;

import 'package:flutter_test/flutter_test.dart';
import 'package:smeta_master/core/l10n/strings.dart';
import 'package:smeta_master/data/db/database.dart';
import 'package:smeta_master/domain/conditions.dart';
import 'package:smeta_master/domain/enums.dart';
import 'package:smeta_master/services/document_data.dart';
import 'package:smeta_master/services/excel_export.dart';
import 'package:smeta_master/domain/handover.dart';
import 'package:smeta_master/services/handover_data.dart';
import 'package:smeta_master/services/handover_pdf.dart';
import 'package:image/image.dart' as img;
import 'package:smeta_master/services/pdf_builder.dart';

/// Собирает смету № 24 из образца и сохраняет PDF и Excel обоих видов
/// в build/samples — для визуальной сверки с образцом.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  int s(num v) => (v * 100).round();
  int q(num v) => (v * 1000).round();

  final profile = Profile(
    id: 1,
    logoFile: 'logo.png',
    company: 'СантехЮнит',
    slogan: 'Гарантия и надёжность',
    services: 'Сантехника · отопление · тёплый пол',
    masterName: 'Мастер',
    phone: '+992 __ ___ __ __',
    messenger: '@__________',
    address: '',
    currency: 'сомони',
    currencyShort: 'сом.',
    priceValidDays: 7,
    warrantyMonths: 12,
    defaultAdvancePercent: 50,
    footerText: 'Пример сметы · цены условные · СантехЮнит',
    conditionsJson: '',
    signatureFile: null,
    stampFile: null,
    signLock: 'none',
    pinHash: '',
    language: 'ru',
    themeMode: 'system',
    nextEstimateNo: 25,
  );

  Estimate est(DocKind k) => Estimate(
        id: 1,
        number: 24,
        date: DateTime(2026, 11, 30),
        clientId: null,
        clientName: '',
        clientPhone: '',
        objectName: 'квартира, ванная + кухня',
        address: '',
        status: EstimateStatus.draft,
        discount: s(100),
        advancePercent: 50,
        docKind: k,
        taxiSeparate: true,
        workTerm: '4–5 рабочих дней',
        conditionsJson: null,
        signMode: 'lines',
        showStamp: false,
        customerSign: true,
        customerSignFile: null,
        signedAt: null,
        locked: false,
        leftoversJson: '',
        docsHandedJson: '',
        updatedAt: DateTime(2026, 11, 30),
      );

  final rooms = [
    const Room(id: 1, estimateId: 1, name: 'Ванная', sort: 0),
    const Room(id: 2, estimateId: 1, name: 'Кухня', sort: 1),
    const Room(id: 3, estimateId: 1, name: 'Дополнительные расходы', sort: 2),
  ];

  var id = 0;
  EstimateLine l(int room, String name, String desc, String unit, num qty, num part, num service,
          {ItemKind kind = ItemKind.part, bool taxi = false}) =>
      EstimateLine(
        id: ++id,
        estimateId: 1,
        roomId: room,
        catalogItemId: null,
        kind: kind,
        name: name,
        description: desc,
        unit: unit,
        qtyMilli: q(qty),
        partPrice: s(part),
        servicePrice: s(service),
        isTaxi: taxi,
        sort: id,
        overEstimate: false,
        byCustomer: false,
      );

  final lines = [
    l(1, 'Труба ППР Ø20 PN20', 'Pro Aqua, холодная и горячая вода', 'м', 14, 10, 15),
    l(1, 'Фитинги ППР Ø20', 'уголки 90°, муфты, тройники', 'компл', 1, 120, 0),
    l(1, 'Шаровой кран 1/2″', 'Bugatti, латунь, ручка-рычаг', 'шт', 3, 55, 20),
    l(1, 'Смеситель для ванны', 'Grohe Eurosmart, однорычажный, с душем', 'шт', 1, 950, 120),
    l(1, 'Водонагреватель 80 л', 'Thermex ERS 80 V, 1,5 кВт, вертикальный', 'шт', 1, 1850, 250),
    l(1, 'Тёплый пол водяной', 'труба PEX Ø16, шаг 15 см', 'м²', 5, 85, 60),
    l(2, 'Смеситель для мойки', 'Frap, высокий излив', 'шт', 1, 320, 100),
    l(2, 'Сифон для мойки', 'с переливом, 1 1/2″', 'шт', 1, 60, 40),
    l(2, 'Гибкая подводка', 'нерж. оплётка, 60 см', 'шт', 2, 25, 0),
    l(3, 'Такси до базара и обратно', 'закупка материалов', 'рейс', 2, 40, 0, kind: ItemKind.extra, taxi: true),
    l(3, 'Расходные материалы', 'лента ФУМ, крепёж, герметик', 'компл', 1, 50, 0, kind: ItemKind.extra),
  ];

  test('образец: PDF и Excel обоих видов', () async {
    final logo = await File('test/fixtures/logo.png').readAsBytes();
    final out = Directory('build/samples')..createSync(recursive: true);
    for (final lang in ['ru', 'tg']) {
      for (final k in DocKind.values) {
        final d = DocumentData.assemble(
          profile: profile,
          estimate: est(k),
          rooms: rooms,
          lines: lines,
          kind: k,
          logo: logo,
          s: S.forCode(lang),
        );
        if (k == DocKind.full) {
          expect(d.totals.total, s(5190));
          expect(d.totals.advance, s(2595));
        } else {
          expect(d.totals.total, s(4210));
        }
        final name = '${lang}_${k.name}';
        File('${out.path}/$name.pdf').writeAsBytesSync(await PdfBuilder.build(d));
        File('${out.path}/$name.xlsx').writeAsBytesSync(ExcelExport.build(d));
        if (lang == 'ru' && k == DocKind.full) {
          expect(d.fileBase(), 'Смета_24_30-11-2026');
        }
      }
    }
  });

  test('«Дополнительные расходы» — отдельный раздел, всегда последний', () {
    final mixed = [
      ...lines,
      // такси лежит в «Ванной», деталь — в комнате с названием «Дополнительные расходы»
      l(1, 'Доставка', '', 'рейс', 1, 60, 0, kind: ItemKind.extra),
      l(3, 'Ванна акриловая', 'Triton', 'шт', 1, 2400, 350),
    ];
    final d = DocumentData.assemble(
        profile: profile, estimate: est(DocKind.full), rooms: rooms, lines: mixed, kind: DocKind.full, logo: null, s: S.forCode('ru'));
    expect(d.rooms.last.name, 'Дополнительные расходы');
    expect(d.rooms.last.lines.every((x) => x.line.kind == ItemKind.extra), isTrue);
    expect(d.rooms.last.total, d.totals.extras);
    final roomWithBath = d.rooms.firstWhere((r) => r.lines.any((x) => x.line.name == 'Ванна акриловая'));
    expect(roomWithBath, isNot(d.rooms.last));
  });

  test('разбивка: 26 позиций, 5 комнат — нет висячих заголовков, есть «(продолжение)»', () async {
    final names = ['Ванная', 'Кухня', 'Туалет', 'Котельная', 'Двор'];
    final rs = [for (var i = 0; i < 5; i++) Room(id: 10 + i, estimateId: 1, name: names[i], sort: i)];
    var continuations = 0;
    final out = Directory('build/samples')..createSync(recursive: true);
    // Несколько вариантов длины, чтобы разрыв пришёлся в разные места комнат.
    for (final total in [26, 28, 30, 33]) {
      final ls = [
        for (var i = 0; i < total; i++)
          l(10 + (i * 5 ~/ total), 'Позиция ${i + 1}', 'описание позиции ${i + 1}', 'шт', 1 + i % 3, 50 + i, 20),
      ];
      final d = DocumentData.assemble(
          profile: profile, estimate: est(DocKind.full), rooms: rs, lines: ls, kind: DocKind.full, logo: null, s: S.forCode('ru'));
      final r = await PdfBuilder.buildWithReport(d);
      if (total == 26) File('${out.path}/long_26.pdf').writeAsBytesSync(r.bytes);

      // Заголовок комнаты всегда в одном блоке хотя бы с одной позицией,
      // строка «Итого: комната» — вместе с последней позицией.
      for (final u in r.units.where((u) => u.kind == 'roomStart' || u.kind == 'roomEnd')) {
        expect(u.lines, greaterThan(0));
      }
      // Комната, перешедшая на новую страницу, начинается там с «(продолжение)».
      for (final name in names) {
        final pages = r.units.where((u) => u.room == name).map((u) => u.page).toSet().toList()..sort();
        for (final p in pages.skip(1)) {
          expect(r.continued[p], name, reason: '$total позиций: страница $p должна начинаться с «$name (продолжение)»');
          continuations++;
        }
      }
      // На странице с «(продолжение)» первым идёт блок этой же комнаты, а не новая комната.
      for (final e in r.continued.entries) {
        final first = r.units.firstWhere((u) => u.page == e.key);
        expect(first.room, e.value);
        expect(first.kind, isNot('roomStart'));
      }
    }
    expect(continuations, greaterThan(0), reason: 'хотя бы в одном варианте комната должна переходить на новую страницу');
  });

  test('подписи: моя подпись + печать + подпись заказчика; Excel без картинок подписи', () async {
    final logo = await File('test/fixtures/logo.png').readAsBytes();
    final sign = await File('test/fixtures/sign.png').readAsBytes();
    final stamp = await File('test/fixtures/stamp.png').readAsBytes();
    final e = est(DocKind.full).copyWith(
      signMode: 'mine',
      showStamp: true,
      customerSign: true,
      signedAt: Value(DateTime(2026, 11, 30, 15, 40)),
      locked: true,
    );
    final d = DocumentData.assemble(
      profile: profile,
      estimate: e,
      rooms: rooms,
      lines: lines,
      kind: DocKind.full,
      logo: logo,
      s: S.forCode('ru'),
      masterSign: sign,
      stamp: stamp,
      customerSign: sign,
    );
    expect(d.showStamp, isTrue);
    expect(d.masterSign, isNotNull);
    final r = await PdfBuilder.buildWithReport(d);
    final out = Directory('build/samples')..createSync(recursive: true);
    File('${out.path}/signed.pdf').writeAsBytesSync(r.bytes);
    // Блок подписей целиком на одной странице (он неразрывный) и после итогов.
    final sig = r.units.firstWhere((u) => u.kind == 'signatures');
    final tot = r.units.firstWhere((u) => u.kind == 'totals');
    expect(sig.page, greaterThanOrEqualTo(tot.page));

    // В Excel только логотип — ни подписи, ни печати.
    final xlsx = ExcelExport.build(d);
    final names = ZipDecoder().decodeBytes(xlsx).files.map((f) => f.name).where((n) => n.startsWith('xl/media/')).toList();
    expect(names, hasLength(1));
  });

  test('«Пустые линии» без подписи мастера; «Без подписей» — блока нет', () async {
    final sign = await File('test/fixtures/sign.png').readAsBytes();
    final lines1 = DocumentData.assemble(
        profile: profile, estimate: est(DocKind.full), rooms: rooms, lines: lines, kind: DocKind.full, logo: null, s: S.forCode('ru'),
        masterSign: sign);
    expect(lines1.masterSign, isNull); // режим «Пустые линии» — подпись не вставляется
    final none = DocumentData.assemble(
        profile: profile,
        estimate: est(DocKind.full).copyWith(signMode: 'none', showStamp: true),
        rooms: rooms,
        lines: lines,
        kind: DocKind.full,
        logo: null,
        s: S.forCode('ru'));
    expect(none.showStamp, isFalse);
    await PdfBuilder.build(none);
  });

  test('условия: все выключены — блок не печатается, итоги на всю ширину', () async {
    final off = Conditions.encodeEstimate([for (final t in S.forCode('ru').defaultConditions) CondItem(t, on: false)]);
    final d = DocumentData.assemble(
        profile: profile,
        estimate: est(DocKind.full).copyWith(conditionsJson: Value(off)),
        rooms: rooms,
        lines: lines,
        kind: DocKind.full,
        logo: null,
        s: S.forCode('ru'));
    expect(d.conditions, isEmpty);
    File('build/samples/no_conditions.pdf').writeAsBytesSync(await PdfBuilder.build(d));
  });

  test('сдача объекта: факт, сверх сметы, оплаты; акт, ведомость, гарантия, фото', () async {
    final logo = await File('test/fixtures/logo.png').readAsBytes();
    final sign = await File('test/fixtures/sign.png').readAsBytes();
    final e = est(DocKind.full).copyWith(
      clientName: 'Рахимов А.',
      handoverAt: Value(DateTime(2026, 12, 15)),
      leftoversJson: encodeLeftovers(['Труба ППР — 0,8 м', 'Муфта Ø20 — 4 шт']),
      docsHandedJson: encodeDocs(const [HandedDoc('Паспорт и гарантия Thermex', true), HandedDoc('Чеки', false)]),
    );
    // Труба: по смете 14 м, по факту 16 м (+2 × 25 = +50). Перенос точки воды — сверх сметы, 80.
    final all = [
      for (final x in lines) x.name.startsWith('Труба ППР') ? x.copyWith(factQtyMilli: Value(q(16))) : x,
      l(1, 'Перенос точки воды', 'по просьбе заказчика', 'точка', 1, 0, 80, kind: ItemKind.work).copyWith(overEstimate: true),
      l(1, 'Унитаз-компакт', 'Cersanit', 'шт', 1, 900, 150).copyWith(byCustomer: true),
    ];
    final pays = [
      Payment(id: 1, estimateId: 1, amount: s(2595), date: DateTime(2026, 12, 1), method: 'cash', note: 'Аванс'),
      Payment(id: 2, estimateId: 1, amount: s(2875), date: DateTime(2026, 12, 15), method: 'transfer', note: ''),
    ];
    final sum = HandoverSummary.of(e, all, pays);
    expect(sum.estimate.total, s(5190 + 900 + 150));
    // унитаз купил заказчик — в акт входит только установка
    expect(sum.fact.total, s(5190 + 150 + 50 + 80));
    expect(sum.overSum, s(80));
    expect(sum.remaining, 0);
    expect(sum.fullyPaid, isTrue);

    // Фото: две группы с синтетическими картинками.
    Uint8List photo(int r, int g, int b) =>
        Uint8List.fromList(img.encodeJpg(img.Image(width: 400, height: 300)..clear(img.ColorRgb8(r, g, b))));
    final groups = [
      HPhotoGroup(const PhotoGroup(id: 1, estimateId: 1, title: 'Ванная — замена разводки', grid: 2, sort: 0),
          [photo(120, 130, 150), photo(80, 110, 160), photo(90, 140, 120)]),
      HPhotoGroup(const PhotoGroup(id: 2, estimateId: 1, title: 'Трубы до закрытия стены', grid: 4, sort: 1),
          [for (var i = 0; i < 4; i++) photo(60 + i * 30, 100, 140)]),
      HPhotoGroup(const PhotoGroup(id: 3, estimateId: 1, title: 'Кухня — готовая работа', grid: 1, sort: 2), [photo(70, 120, 90)]),
    ];
    final d = HandoverData(
      profile: profile,
      estimate: e.copyWith(handoverSignedAt: Value(DateTime(2026, 12, 15, 17, 20))),
      s: S.forCode('ru'),
      lines: HandoverData.ordered(rooms, all),
      payments: pays,
      sum: sum,
      photos: groups,
      logo: logo,
      customerSign: sign,
    );
    expect(d.works.any((x) => x.line.overEstimate), isTrue);
    expect(d.materials.firstWhere((x) => x.line.name.startsWith('Труба')).amounts.parts, s(160));
    expect(d.no(HDoc.act), '24-А');
    expect(warrantyUntil(DateTime(2026, 12, 15), 12), DateTime(2027, 12, 15));
    expect(warrantyUntil(DateTime(2026, 1, 31), 1), DateTime(2026, 2, 28));
    final out = Directory('build/samples')..createSync(recursive: true);
    for (final k in HDoc.values) {
      File('${out.path}/handover_${k.name}.pdf').writeAsBytesSync(await HandoverPdf.build(d, [k]));
    }
    File('${out.path}/handover_all.pdf').writeAsBytesSync(await HandoverPdf.build(d, HDoc.values));
    expect(d.fileBase(HDoc.act), 'Акт_24-А_Рахимов_А._15-12-2026');
  });
}
