import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../core/utils/money.dart';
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

  static Future<pw.ThemeData> _loadTheme() async {
    if (_theme != null) return _theme!;
    Future<pw.Font> f(String w) async => pw.Font.ttf(await rootBundle.load('assets/fonts/Inter_$w.ttf'));
    _theme = pw.ThemeData.withFont(base: await f('400Regular'), bold: await f('700Bold'));
    return _theme!;
  }

  static Future<Uint8List> build(DocumentData d) async {
    final theme = await _loadTheme();
    final semi = pw.Font.ttf(await rootBundle.load('assets/fonts/Inter_600SemiBold.ttf'));
    final extra = pw.Font.ttf(await rootBundle.load('assets/fonts/Inter_800ExtraBold.ttf'));
    final doc = pw.Document(title: '${d.s.pdfTitle(d.kind)} № ${d.estimate.number}', author: d.profile.company);
    final logo = d.logo == null ? null : pw.MemoryImage(d.logo!);

    doc.addPage(pw.MultiPage(
      pageTheme: pw.PageTheme(
        pageFormat: PdfPageFormat.a4,
        theme: theme,
        margin: const pw.EdgeInsets.fromLTRB(36, 26, 36, 24),
        // Непрозрачный белый фон: иначе в просмотре и тёмной теме страница «темнеет».
        buildBackground: (ctx) => pw.FullPage(ignoreMargins: true, child: pw.Container(color: PdfColors.white)),
      ),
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
        _table(d, semi),
        pw.SizedBox(height: 12),
        _bottom(d, extra),
        pw.SizedBox(height: 22),
        _signatures(d),
      ],
    ));
    return doc.save();
  }

  // ---------------------------------------------------------------- шапка
  static pw.Widget _header(DocumentData d, pw.ImageProvider? logo, pw.Font extra) {
    final p = d.profile;
    final s = d.s;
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
          pw.Text(s.pdfTitle(d.kind), style: pw.TextStyle(font: extra, fontSize: d.full ? 22 : 17, color: navy)),
          pw.SizedBox(height: 4),
          pw.Text('№ ${d.estimate.number} ${s.pdfFrom} ${formatDate(d.estimate.date)}',
              style: const pw.TextStyle(fontSize: 10, color: grey)),
        ]),
      ]),
    );
  }

  // ---------------------------------------------------------------- заказчик
  static pw.Widget _customer(DocumentData d) {
    final e = d.estimate;
    final s = d.s;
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
      ]),
    );
  }

  // ---------------------------------------------------------------- таблица
  static pw.Widget _table(DocumentData d, pw.Font semi) {
    final s = d.s;
    final full = d.full;
    final head = pw.TextStyle(font: semi, fontSize: 7.5, color: PdfColors.white);
    const cell = pw.TextStyle(fontSize: 8, color: text);

    pw.Widget c(String t, {pw.TextStyle? st, pw.Alignment a = pw.Alignment.centerLeft}) => pw.Container(
          alignment: a,
          padding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 2.6),
          child: pw.Text(t, style: st ?? cell),
        );
    const r = pw.Alignment.centerRight;
    const ctr = pw.Alignment.center;
    final cols = full ? 7 : 6;
    List<pw.Widget> blanks(int n) => List.generate(n, (_) => pw.SizedBox());

    final rows = <pw.TableRow>[
      pw.TableRow(
        repeat: true,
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
      ),
    ];

    for (final room in d.rooms) {
      rows.add(pw.TableRow(
        decoration: const pw.BoxDecoration(color: roomBg),
        children: [
          pw.SizedBox(),
          c(room.name, st: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold, color: navy)),
          ...blanks(cols - 2),
        ],
      ));
      for (final l in room.lines) {
        final ln = l.line;
        rows.add(pw.TableRow(
          decoration: const pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: line, width: 0.6))),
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
            if (full) c(ln.servicePrice == 0 ? '—' : Money.format(ln.servicePrice), a: r),
            c(Money.format(l.amounts.sum), st: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold, color: text), a: r),
          ],
        ));
      }
      rows.add(pw.TableRow(
        decoration: const pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: line, width: 0.6))),
        children: [
          pw.SizedBox(),
          c(s.roomTotal(room.name), st: pw.TextStyle(font: semi, fontSize: 8, color: grey)),
          ...blanks(cols - 3),
          c(Money.format(room.total), st: pw.TextStyle(font: semi, fontSize: 8, color: grey), a: r),
        ],
      ));
    }

    return pw.Table(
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
  }

  // ---------------------------------------------------------------- условия и итоги
  static pw.Widget _bottom(DocumentData d, pw.Font extra) {
    final s = d.s;
    final p = d.profile;
    final t = d.totals;
    final cur = p.currencyShort;
    const st = pw.TextStyle(fontSize: 8.5, color: text);

    final conditions = <String>[
      s.condPrices(p.priceValidDays),
      if (d.estimate.workTerm.trim().isNotEmpty) s.condTerm(d.estimate.workTerm.trim()),
      if (d.full && p.warrantyMonths > 0) s.condWarranty(p.warrantyMonths),
      s.condCurrency(p.currency),
    ];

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

  static pw.Widget _signatures(DocumentData d) {
    final s = d.s;
    pw.Widget sign(String who) => pw.Expanded(
          child: pw.Container(
            margin: const pw.EdgeInsets.only(right: 40),
            padding: const pw.EdgeInsets.only(top: 6),
            decoration: const pw.BoxDecoration(border: pw.Border(top: pw.BorderSide(color: grey, width: 0.6))),
            child: pw.Text('$who: ____________ / ${s.signature}', style: const pw.TextStyle(fontSize: 8.5, color: text)),
          ),
        );
    return pw.Row(children: [sign(s.master), sign(s.customer)]);
  }
}
