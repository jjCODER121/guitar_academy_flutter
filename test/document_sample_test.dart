import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:smeta_master/core/l10n/strings.dart';
import 'package:smeta_master/data/db/database.dart';
import 'package:smeta_master/domain/enums.dart';
import 'package:smeta_master/services/document_data.dart';
import 'package:smeta_master/services/excel_export.dart';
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
}
