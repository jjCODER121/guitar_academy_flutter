import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../core/l10n/strings.dart';
import '../core/utils/money.dart';
import '../data/db/database.dart';
import '../domain/enums.dart';
import 'document_data.dart';

/// PDF A4 по образцу: шапка с логотипом слева, блок заказчика,
/// таблица по комнатам (заголовок повторяется на каждой странице),
/// условия, итоги с тёмной плашкой, подписи.
/// Шрифт Inter встроен — кириллица и ҳ ҷ қ ӣ ӯ ғ печатаются правильно.
class PdfBuilder {
  static const navy = PdfColor.fromInt(0xFF13294B);
  static const grey = PdfColor.fromInt(0xFF6B7785);
  static const text = PdfColor.fromInt(0xFF1C2430);
  static const bg = PdfColor.fromInt(0xFFF3F5F8);
  static const roomBg = PdfColor.fromInt(0xFFE8ECF2);
  static const line = PdfColor.fromInt(0xFFE2E6EC);

  static pw.ThemeData? _theme;

  static Future<pw.ThemeData> loadTheme() async {
    if (_theme != null) return _theme!;
    Future<pw.Font> f(String w) async => pw.Font.ttf(await rootBundle.load('assets/fonts/Inter_$w.ttf'));
    _theme = pw.ThemeData.withFont(base: await f('400Regular'), bold: await f('700Bold'));
    return _theme!;
  }

  static Future<Uint8List> build(DocumentData d) async => (await buildWithReport(d)).bytes;

  /// Сборка PDF с отчётом о разбивке по страницам (для тестов).
  static Future<PdfReport> buildWithReport(DocumentData d) async {
    final theme = await loadTheme();
    final semi = pw.Font.ttf(await rootBundle.load('assets/fonts/Inter_600SemiBold.ttf'));
    final extra = pw.Font.ttf(await rootBundle.load('assets/fonts/Inter_800ExtraBold.ttf'));
    final doc = pw.Document(title: '${d.s.pdfTitle(d.kind)} № ${d.estimate.number}', author: d.profile.company);
    final logo = d.logo == null ? null : pw.MemoryImage(d.logo!);
    final flow = _Flow();
    final t = _TableKit(d, semi);

    doc.addPage(pw.MultiPage(
      pageTheme: pw.PageTheme(
        pageFormat: PdfPageFormat.a4,
        theme: theme,
        margin: const pw.EdgeInsets.fromLTRB(36, 26, 36, 24),
        // Непрозрачный белый фон: иначе в просмотре и тёмной теме страница «темнеет».
        buildBackground: (ctx) => pw.FullPage(ignoreMargins: true, child: pw.Container(color: PdfColors.white)),
      ),
      // Шапка страницы строится в момент создания новой страницы — ровно тогда,
      // когда очередной блок таблицы не поместился. Если таблица продолжается,
      // повторяем заголовок колонок, а если продолжается комната — «Комната (продолжение)».
      header: (ctx) {
        final p = ctx.pageNumber;
        final h = flow.headers.putIfAbsent(p, () => p == 1 ? const _PageHead(false, null) : flow.headForNewPage());
        if (!h.table) return pw.SizedBox();
        return pw.Column(children: [
          t.table([t.headRow()]),
          if (h.continuedRoom != null) t.table([t.roomRow('${h.continuedRoom} (${d.s.continued})')]),
        ]);
      },
      footer: (ctx) => pw.Column(children: [
        if (d.profile.footerText.trim().isNotEmpty && ctx.pageNumber == ctx.pagesCount)
          pw.Text(d.profile.footerText, style: const pw.TextStyle(fontSize: 7.5, color: grey), textAlign: pw.TextAlign.center),
        if (ctx.pagesCount > 1)
          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Text('${ctx.pageNumber} / ${ctx.pagesCount}', style: const pw.TextStyle(fontSize: 7, color: grey)),
          ),
      ]),
      build: (ctx) => [
        _header(d, logo, extra),
        pw.SizedBox(height: 10),
        _customer(d),
        pw.SizedBox(height: 10),
        ..._tableUnits(d, t, flow),
        // Отступы — внутри блоков, чтобы пустой отступ не открывал страницу.
        _Unit(
          flow: flow,
          info: const _UnitInfo(_UnitKind.totals, null),
          child: pw.Padding(padding: const pw.EdgeInsets.only(top: 12), child: _bottom(d, extra)),
        ),
        _Unit(
          flow: flow,
          info: const _UnitInfo(_UnitKind.signatures, null),
          child: pw.Padding(padding: const pw.EdgeInsets.only(top: 16), child: _signatures(d)),
        ),
      ],
    ));
    final bytes = await doc.save();
    return PdfReport(
      bytes,
      [for (final u in flow.units) (page: u.page, kind: u.info.kind.name, room: u.info.room, lines: u.info.lines)],
      {for (final e in flow.headers.entries) if (e.value.continuedRoom != null) e.key: e.value.continuedRoom!},
    );
  }

  // ---------------------------------------------------------------- шапка
  static pw.Widget _header(DocumentData d, pw.ImageProvider? logo, pw.Font extra) => headerBlock(
        p: d.profile,
        s: d.s,
        logo: logo,
        extra: extra,
        title: d.s.pdfTitle(d.kind),
        sub: '№ ${d.estimate.number} ${d.s.pdfFrom} ${formatDate(d.estimate.date)}',
        titleSize: d.full ? 22 : 17,
      );

  /// Шапка документа: логотип, компания, контакты; справа — название и номер.
  static pw.Widget headerBlock({
    required Profile p,
    required S s,
    required pw.ImageProvider? logo,
    required pw.Font extra,
    required String title,
    required String sub,
    double titleSize = 22,
    String? sub2,
  }) {
    final contacts = [
      if (p.phone.isNotEmpty) '${s.tel}: ${p.phone}',
      if (p.messenger.isNotEmpty) 'Telegram: ${p.messenger}',
    ].join(' · ');
    return pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 10),
      decoration: const pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: navy, width: 2.5))),
      child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.center, children: [
        if (logo != null)
          // 38 мм ≈ 108 pt по ширине; пропорции и прозрачность сохраняются.
          pw.Container(
            width: 104,
            constraints: const pw.BoxConstraints(maxHeight: 92),
            margin: const pw.EdgeInsets.only(right: 16),
            child: pw.Image(logo, fit: pw.BoxFit.contain),
          ),
        pw.Expanded(
          child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            if (p.company.isNotEmpty)
              pw.Text(p.company, style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold, color: navy)),
            if (p.slogan.isNotEmpty)
              pw.Padding(
                padding: const pw.EdgeInsets.only(top: 2),
                child: pw.Text(p.slogan.toUpperCase(), style: const pw.TextStyle(fontSize: 8, color: grey, letterSpacing: 1.2)),
              ),
            pw.SizedBox(height: 8),
            if (p.services.isNotEmpty) pw.Text(p.services, style: const pw.TextStyle(fontSize: 9, color: text)),
            if (contacts.isNotEmpty) pw.Text(contacts, style: const pw.TextStyle(fontSize: 9, color: text)),
            if (p.address.isNotEmpty) pw.Text(p.address, style: const pw.TextStyle(fontSize: 8.5, color: grey)),
          ]),
        ),
        pw.SizedBox(width: 10),
        pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
          pw.Text(title, style: pw.TextStyle(font: extra, fontSize: titleSize, color: navy)),
          pw.SizedBox(height: 4),
          pw.Text(sub, style: const pw.TextStyle(fontSize: 10, color: grey)),
          if (sub2 != null) pw.Text(sub2, style: const pw.TextStyle(fontSize: 8.5, color: grey)),
        ]),
      ]),
    );
  }

  // ---------------------------------------------------------------- заказчик
  static pw.Widget _customer(DocumentData d) => customerBlock(d.estimate, d.s);

  /// Блок заказчика; [more] — дополнительные пары «ключ: значение» (по две в строке).
  static pw.Widget customerBlock(Estimate e, S s, {List<(String, String)> more = const []}) {
    const blank = '______________________';
    pw.Widget kv(String k, String v) => pw.RichText(
          text: pw.TextSpan(children: [
            pw.TextSpan(text: '$k: ', style: const pw.TextStyle(color: grey)),
            pw.TextSpan(text: v.trim().isEmpty ? blank : v, style: const pw.TextStyle(color: text)),
          ], style: const pw.TextStyle(fontSize: 9)),
        );
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: const pw.BoxDecoration(color: bg, borderRadius: pw.BorderRadius.all(pw.Radius.circular(4))),
      child: pw.Column(children: [
        pw.Row(children: [pw.Expanded(child: kv(s.customer, e.clientName)), pw.Expanded(child: kv(s.clientPhone, e.clientPhone))]),
        pw.SizedBox(height: 5),
        pw.Row(children: [pw.Expanded(child: kv(s.object, e.objectName)), pw.Expanded(child: kv(s.address, e.address))]),
        for (var i = 0; i < more.length; i += 2) ...[
          pw.SizedBox(height: 5),
          pw.Row(children: [
            pw.Expanded(child: kv(more[i].$1, more[i].$2)),
            pw.Expanded(child: i + 1 < more.length ? kv(more[i + 1].$1, more[i + 1].$2) : pw.SizedBox()),
          ]),
        ],
      ]),
    );
  }

  // ---------------------------------------------------------------- таблица
  /// Таблица собирается из неразрывных блоков:
  /// * заголовок комнаты + первые 2 позиции (заголовок не остаётся внизу страницы один);
  /// * последняя позиция + «Итого: комната» (итог не уходит на новую страницу один);
  /// * остальные позиции — по одной.
  /// Первый блок вместе с заголовком колонок.
  static List<pw.Widget> _tableUnits(DocumentData d, _TableKit t, _Flow flow) {
    final units = <pw.Widget>[];
    var first = true;
    for (final room in d.rooms) {
      final rows = room.lines.map(t.lineRow).toList();
      final total = t.totalRow(room);
      final n = rows.length;
      // Сколько позиций идёт вместе с заголовком и сколько — вместе с итогом.
      final head = n <= 3 ? (n <= 2 ? n : 2) : 2;
      final startGroup = <pw.TableRow>[
        if (first) t.headRow(),
        t.roomRow(room.name),
        ...rows.take(head),
        if (n <= 2) total,
      ];
      units.add(_Unit(flow: flow, info: _UnitInfo(_UnitKind.roomStart, room.name, head), child: t.table(startGroup)));
      first = false;
      if (n > 2) {
        for (var i = head; i < n - 1; i++) {
          units.add(_Unit(flow: flow, info: _UnitInfo(_UnitKind.line, room.name, 1), child: t.table([rows[i]])));
        }
        units.add(_Unit(flow: flow, info: _UnitInfo(_UnitKind.roomEnd, room.name, 1), child: t.table([rows[n - 1], total])));
      }
    }
    return units;
  }

  // ---------------------------------------------------------------- условия и итоги
  static pw.Widget _bottom(DocumentData d, pw.Font extra) {
    final s = d.s;
    final p = d.profile;
    final t = d.totals;
    final cur = p.currencyShort;
    const st = pw.TextStyle(fontSize: 8.5, color: text);

    // Условия — из шаблона профиля и настроек сметы (с подстановками).
    final conditions = d.conditions;

    pw.Widget row(String l, String v, {bool bold = false}) => pw.Container(
          padding: const pw.EdgeInsets.symmetric(vertical: 3),
          decoration: const pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: line, width: 0.6))),
          child: pw.Row(children: [
            pw.Expanded(child: pw.Text(l, style: st)),
            pw.Text(v, style: pw.TextStyle(fontSize: 8.5, fontWeight: bold ? pw.FontWeight.bold : null, color: text)),
          ]),
        );

    final right = pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [
      row(s.materials, Money.format(t.materials), bold: true),
      if (d.full) row(s.work, Money.format(t.work), bold: true),
      row(s.extras, Money.format(t.extras), bold: true),
      if (d.full && t.discount > 0) row(s.discount, '−${Money.format(t.discount)}', bold: true),
      pw.SizedBox(height: 8),
      pw.Container(
        padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: const pw.BoxDecoration(color: navy, borderRadius: pw.BorderRadius.all(pw.Radius.circular(4))),
        child: pw.Row(children: [
          pw.Expanded(
            child: pw.Text(d.full ? s.totalToPay : s.totalParts,
                style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: PdfColors.white)),
          ),
          pw.Text('${Money.format(t.total)} $cur', style: pw.TextStyle(font: extra, fontSize: 12, color: PdfColors.white)),
        ]),
      ),
      pw.SizedBox(height: 4),
      if (d.full && t.advance > 0) ...[
        row(s.advanceN(t.advancePercent), Money.format(t.advance), bold: true),
        row(s.remainder, Money.format(t.remainder), bold: true),
      ],
      if (!d.full)
        pw.Padding(
          padding: const pw.EdgeInsets.only(top: 3),
          child: pw.Text(s.workNotIncluded, style: const pw.TextStyle(fontSize: 8, color: grey)),
        ),
    ]);

    // Все условия выключены — блок не печатается, итоги на всю ширину.
    if (conditions.isEmpty) return right;
    return pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
      pw.Expanded(
        child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Text(s.conditions, style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold, color: text)),
          pw.SizedBox(height: 3),
          for (final c in conditions)
            pw.Padding(padding: const pw.EdgeInsets.only(bottom: 2), child: pw.Text(c, style: const pw.TextStyle(fontSize: 8, color: text))),
        ]),
      ),
      pw.SizedBox(width: 24),
      pw.SizedBox(width: 225, child: right),
    ]);
  }

  /// Подписи на линиях «Мастер» и «Заказчик». Подпись ~15 мм (42 pt) стоит
  /// на линии над подписью-подсказкой и не наезжает на текст; печать — справа
  /// от подписи мастера. Блок целиком на одной странице.
  static pw.Widget _signatures(DocumentData d) {
    if (d.signMode == 'none') return pw.SizedBox();
    final p = d.profile;
    return signaturesBlock(
      s: d.s,
      mode: d.signMode,
      masterName: p.masterName.isNotEmpty ? p.masterName : p.company,
      masterSign: d.signMode == 'mine' ? d.masterSign : null,
      stamp: d.showStamp ? d.stamp : null,
      showCustomer: d.showCustomer,
      customerName: d.estimate.clientName,
      customerSign: d.customerSign,
      signedAt: d.signedAt,
    );
  }

  /// Подписи «Мастер» и «Заказчик» (общие для сметы и документов сдачи).
  static pw.Widget signaturesBlock({
    required S s,
    required String mode,
    required String masterName,
    Uint8List? masterSign,
    Uint8List? stamp,
    bool showCustomer = true,
    required String customerName,
    Uint8List? customerSign,
    DateTime? signedAt,
  }) {
    const signH = 42.0; // ≈ 15 мм
    const stampH = 68.0; // ≈ 24 мм
    final stampImg = stamp != null ? pw.MemoryImage(stamp) : null;
    // Высота поля над линией — под подпись (15 мм). Печать, как на бумаге,
    // заходит на линию и выступает вверх в пустой отступ над блоком — текст не задевает.
    final areaH = masterSign == null && customerSign == null ? 26.0 : signH + 4;
    const label = pw.TextStyle(fontSize: 8.5, color: text);
    const hint = pw.TextStyle(fontSize: 7, color: grey);

    pw.Widget column(String role, String who, Uint8List? sign, {pw.ImageProvider? stampImg, String? note}) => pw.Expanded(
          child: pw.Padding(
            padding: const pw.EdgeInsets.only(right: 24),
            child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
              pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
                pw.Padding(padding: const pw.EdgeInsets.only(bottom: 2), child: pw.Text('$role:', style: label)),
                pw.SizedBox(width: 6),
                pw.Expanded(
                  child: pw.Container(
                    height: areaH,
                    decoration: const pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: grey, width: 0.8))),
                    child: pw.Stack(overflow: pw.Overflow.visible, children: [
                      if (sign != null)
                        pw.Positioned(
                          left: 4,
                          bottom: 1,
                          child: pw.Container(
                            width: 130,
                            height: signH,
                            alignment: pw.Alignment.bottomLeft,
                            child: pw.Image(pw.MemoryImage(sign), fit: pw.BoxFit.contain),
                          ),
                        ),
                      if (stampImg != null)
                        pw.Positioned(
                          right: 0,
                          bottom: -8,
                          child: pw.Container(
                            width: stampH,
                            height: stampH,
                            child: pw.Image(stampImg, fit: pw.BoxFit.contain),
                          ),
                        ),
                    ]),
                  ),
                ),
              ]),
              pw.SizedBox(height: 2),
              pw.Padding(
                padding: const pw.EdgeInsets.only(left: 40),
                child: pw.Text(
                  [
                    [if (who.trim().isNotEmpty) who.trim(), '(${s.signature})'].join('  '),
                    if (note != null) note,
                  ].join('  ·  '),
                  style: hint,
                ),
              ),
            ]),
          ),
        );

    return pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
      column(s.master, masterName, mode == 'mine' ? masterSign : null, stampImg: stampImg),
      if (showCustomer)
        column(
          s.customer,
          customerName,
          customerSign,
          note: customerSign != null && signedAt != null ? '${s.signedLabel} ${formatDateTime(signedAt)}' : null,
        )
      else
        pw.Expanded(child: pw.SizedBox()),
    ]);
  }
}

// ================================================================ разбивка по страницам

/// Отчёт о разбивке: на какой странице оказался каждый блок таблицы
/// и на каких страницах повторён заголовок «(продолжение)».
class PdfReport {
  final Uint8List bytes;
  final List<({int page, String kind, String? room, int lines})> units;
  final Map<int, String> continued;
  const PdfReport(this.bytes, this.units, this.continued);
}

enum _UnitKind { roomStart, line, roomEnd, totals, signatures }

class _UnitInfo {
  final _UnitKind kind;
  final String? room;
  final int lines; // сколько позиций внутри блока
  const _UnitInfo(this.kind, this.room, [this.lines = 0]);
  bool get inTable => kind == _UnitKind.roomStart || kind == _UnitKind.line || kind == _UnitKind.roomEnd;
}

class _PageHead {
  final bool table; // повторить заголовок колонок
  final String? continuedRoom; // «Комната (продолжение)»
  const _PageHead(this.table, this.continuedRoom);
}

class _PlacedUnit {
  final _UnitInfo info;
  int page = 0;
  _PlacedUnit(this.info);
}

/// Общее состояние раскладки: какой блок сейчас размещается.
class _Flow {
  final headers = <int, _PageHead>{};
  final units = <_PlacedUnit>[];
  _UnitInfo? current;

  _PageHead headForNewPage() {
    final c = current;
    if (c == null || !c.inTable) return const _PageHead(false, null);
    return _PageHead(true, c.kind == _UnitKind.roomStart ? null : c.room);
  }
}

/// Неразрывный блок: целиком на странице или целиком на следующей.
/// При раскладке сообщает [_Flow], какой блок размещается и на какой странице.
class _Unit extends pw.SingleChildWidget {
  _Unit({required this.flow, required _UnitInfo info, required pw.Widget child})
      : placed = _PlacedUnit(info),
        super(child: child) {
    flow.units.add(placed);
  }

  final _Flow flow;
  final _PlacedUnit placed;

  @override
  bool get canSpan => false;

  @override
  bool get hasMoreWidgets => false;

  @override
  void layout(pw.Context context, pw.BoxConstraints constraints, {bool parentUsesSize = false}) {
    flow.current = placed.info;
    placed.page = context.pageNumber; // последняя раскладка = итоговая страница
    super.layout(context, constraints, parentUsesSize: parentUsesSize);
  }

  @override
  void paint(pw.Context context) {
    super.paint(context);
    paintChild(context);
  }
}

/// Строки таблицы с одинаковыми колонками — блоки складываются в одну таблицу.
class _TableKit {
  final DocumentData d;
  final pw.Font semi;
  _TableKit(this.d, this.semi);

  static const navy = PdfBuilder.navy;
  static const grey = PdfBuilder.grey;
  static const text = PdfBuilder.text;
  static const lineColor = PdfBuilder.line;

  bool get full => d.full;
  int get cols => full ? 7 : 6;
  static const cell = pw.TextStyle(fontSize: 8, color: text);
  static const r = pw.Alignment.centerRight;
  static const ctr = pw.Alignment.center;

  pw.Widget c(String t, {pw.TextStyle? st, pw.Alignment a = pw.Alignment.centerLeft}) => pw.Container(
        alignment: a,
        padding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 2.6),
        child: pw.Text(t, style: st ?? cell),
      );

  List<pw.Widget> blanks(int n) => List.generate(n, (_) => pw.SizedBox());

  pw.Widget table(List<pw.TableRow> rows) => pw.Table(
        columnWidths: full
            ? const {
                0: pw.FixedColumnWidth(22),
                1: pw.FlexColumnWidth(),
                2: pw.FixedColumnWidth(36),
                3: pw.FixedColumnWidth(40),
                4: pw.FixedColumnWidth(52),
                5: pw.FixedColumnWidth(52),
                6: pw.FixedColumnWidth(56),
              }
            : const {
                0: pw.FixedColumnWidth(22),
                1: pw.FlexColumnWidth(),
                2: pw.FixedColumnWidth(40),
                3: pw.FixedColumnWidth(44),
                4: pw.FixedColumnWidth(62),
                5: pw.FixedColumnWidth(66),
              },
        children: rows,
      );

  pw.TableRow headRow() {
    final s = d.s;
    final head = pw.TextStyle(font: semi, fontSize: 7.5, color: PdfColors.white);
    return pw.TableRow(
      decoration: const pw.BoxDecoration(color: navy),
      children: [
        c(s.colNo, st: head),
        c(s.colName, st: head),
        c(s.colUnit, st: head, a: ctr),
        c(s.colQty, st: head, a: ctr),
        c(s.colPart, st: head, a: r),
        if (full) c(s.colService, st: head, a: r),
        c(s.colSum, st: head, a: r),
      ],
    );
  }

  pw.TableRow roomRow(String name) => pw.TableRow(
        decoration: const pw.BoxDecoration(color: PdfBuilder.roomBg),
        children: [
          pw.SizedBox(),
          c(name, st: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold, color: navy)),
          ...blanks(cols - 2),
        ],
      );

  pw.TableRow lineRow(DocLine l) {
    final ln = l.line;
    // У доп. расходов цены услуги нет.
    final service = ln.kind == ItemKind.extra ? 0 : ln.servicePrice;
    return pw.TableRow(
      decoration: const pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: lineColor, width: 0.6))),
      verticalAlignment: pw.TableCellVerticalAlignment.middle,
      children: [
        c('${l.no}'),
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 2.6),
          child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.Text(ln.name, style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold, color: text)),
            if (ln.description.isNotEmpty) pw.Text(ln.description, style: const pw.TextStyle(fontSize: 7, color: grey)),
          ]),
        ),
        c(ln.unit, a: ctr),
        c(Qty.format(ln.qtyMilli), a: ctr),
        c(ln.partPrice == 0 ? '—' : Money.format(ln.partPrice), a: r),
        if (full) c(service == 0 ? '—' : Money.format(service), a: r),
        c(Money.format(l.amounts.sum), st: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold, color: text), a: r),
      ],
    );
  }

  pw.TableRow totalRow(DocRoom room) => pw.TableRow(
        decoration: const pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: lineColor, width: 0.6))),
        children: [
          pw.SizedBox(),
          c(d.s.roomTotal(room.name), st: pw.TextStyle(font: semi, fontSize: 8, color: grey)),
          ...blanks(cols - 3),
          c(Money.format(room.total), st: pw.TextStyle(font: semi, fontSize: 8, color: grey), a: r),
        ],
      );
}
