import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../core/l10n/handover_strings.dart';
import '../core/utils/money.dart';
import '../domain/handover.dart';
import 'handover_data.dart';
import 'pdf_builder.dart';

/// Документы сдачи объекта в фирменном стиле сметы:
/// акт сдачи-приёмки, ведомость материалов, гарантийный талон, фотоотчёт.
/// Несколько документов — один PDF, каждый с новой страницы.
class HandoverPdf {
  static const navy = PdfBuilder.navy;
  static const grey = PdfBuilder.grey;
  static const text = PdfBuilder.text;
  static const bg = PdfBuilder.bg;
  static const roomBg = PdfBuilder.roomBg;
  static const lineColor = PdfBuilder.line;
  static const overBg = PdfColor.fromInt(0xFFFDF0E2);
  static const orange = PdfColor.fromInt(0xFFA9561A);
  static const green = PdfColor.fromInt(0xFF17633F);
  static const greenBg = PdfColor.fromInt(0xFFE3F3EA);

  static Future<Uint8List> build(HandoverData d, List<HDoc> docs) async {
    final theme = await PdfBuilder.loadTheme();
    final semi = pw.Font.ttf(await rootBundle.load('assets/fonts/Inter_600SemiBold.ttf'));
    final extra = pw.Font.ttf(await rootBundle.load('assets/fonts/Inter_800ExtraBold.ttf'));
    final k = _Kit(d, semi, extra);
    final doc = pw.Document(
      title: docs.length == 1 ? '${docs.first.title(d.s)} № ${d.no(docs.first)}' : d.s.h('docsTitle'),
      author: d.profile.company,
    );
    for (final kind in docs) {
      doc.addPage(pw.MultiPage(
        pageTheme: pw.PageTheme(
          pageFormat: PdfPageFormat.a4,
          theme: theme,
          margin: const pw.EdgeInsets.fromLTRB(36, 26, 36, 24),
          buildBackground: (ctx) => pw.FullPage(ignoreMargins: true, child: pw.Container(color: PdfColors.white)),
        ),
        footer: (ctx) => pw.Row(children: [
          pw.Expanded(
            child: pw.Text(
              d.profile.footerText.trim().isNotEmpty ? d.profile.footerText : '${d.profile.company} · ${kind.title(d.s)} № ${d.no(kind)}',
              style: const pw.TextStyle(fontSize: 7, color: grey),
            ),
          ),
          pw.Text('${ctx.pageNumber} / ${ctx.pagesCount}', style: const pw.TextStyle(fontSize: 7, color: grey)),
        ]),
        build: (ctx) => switch (kind) {
          HDoc.act => k.act(),
          HDoc.materials => k.materialsDoc(),
          HDoc.warranty => k.warrantyDoc(),
          HDoc.photos => k.photosDoc(),
        },
      ));
    }
    return doc.save();
  }
}

class _Kit {
  final HandoverData d;
  final pw.Font semi;
  final pw.Font extra;
  _Kit(this.d, this.semi, this.extra);

  static const navy = HandoverPdf.navy;
  static const grey = HandoverPdf.grey;
  static const text = HandoverPdf.text;
  static const cell = pw.TextStyle(fontSize: 8, color: text);
  static const r = pw.Alignment.centerRight;
  static const ctr = pw.Alignment.center;

  String get cur => d.profile.currencyShort;
  String h(String k) => d.s.h(k);

  // ------------------------------------------------------------ общее
  List<pw.Widget> head(HDoc kind, {List<(String, String)> more = const []}) => [
        PdfBuilder.headerBlock(
          p: d.profile,
          s: d.s,
          logo: d.logo == null ? null : pw.MemoryImage(d.logo!),
          extra: extra,
          title: kind.title(d.s),
          sub: '№ ${d.no(kind)} ${d.s.pdfFrom} ${formatDate(d.date)}',
          sub2: '${h('pdfToEstimate')} ${d.estimate.number} ${d.s.pdfFrom} ${formatDate(d.estimate.date)}',
          titleSize: kind == HDoc.materials ? 15 : 17,
        ),
        pw.SizedBox(height: 10),
        PdfBuilder.customerBlock(d.estimate, d.s, more: more),
        pw.SizedBox(height: 12),
      ];

  pw.Widget section(String title, {String? hint}) => pw.Padding(
        padding: const pw.EdgeInsets.only(top: 4, bottom: 5),
        child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
          pw.Expanded(child: pw.Text(title, style: pw.TextStyle(font: semi, fontSize: 10.5, color: navy))),
          if (hint != null) pw.Text(hint, style: const pw.TextStyle(fontSize: 7.5, color: grey)),
        ]),
      );

  pw.Widget c(String t, {pw.TextStyle? st, pw.Alignment a = pw.Alignment.centerLeft}) => pw.Container(
        alignment: a,
        padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 2.6),
        child: pw.Text(t, style: st ?? cell),
      );

  pw.TableRow headRow(List<(String, pw.Alignment)> cols) => pw.TableRow(
        decoration: const pw.BoxDecoration(color: navy),
        children: [for (final x in cols) c(x.$1, st: pw.TextStyle(font: semi, fontSize: 7.5, color: PdfColors.white), a: x.$2)],
      );

  pw.Widget nameCell(String name, String desc, {String? badge}) => pw.Container(
        padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 2.6),
        child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Text(name, style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold, color: text)),
          if (desc.isNotEmpty || badge != null)
            pw.RichText(
              text: pw.TextSpan(children: [
                if (badge != null)
                  pw.TextSpan(text: '$badge  ', style: pw.TextStyle(font: semi, fontSize: 7, color: HandoverPdf.orange)),
                if (desc.isNotEmpty) pw.TextSpan(text: desc, style: const pw.TextStyle(fontSize: 7, color: grey)),
              ]),
            ),
        ]),
      );

  pw.BoxDecoration rowDeco(bool over) => pw.BoxDecoration(
        color: over ? HandoverPdf.overBg : null,
        border: const pw.Border(bottom: pw.BorderSide(color: HandoverPdf.lineColor, width: 0.6)),
      );

  pw.TableRow totalRow(int cols, String label, String value) => pw.TableRow(children: [
        pw.SizedBox(),
        c(label, st: pw.TextStyle(font: semi, fontSize: 8, color: grey)),
        for (var i = 0; i < cols - 3; i++) pw.SizedBox(),
        c(value, st: pw.TextStyle(font: semi, fontSize: 8.5, color: text), a: r),
      ]);

  String qty(int milli) => Qty.format(milli);

  /// Таблица кусками: заголовок колонок — вместе с первой строкой,
  /// строка итога — вместе с последней (не остаются одни на странице).
  List<pw.Widget> chunked(Map<int, pw.TableColumnWidth> widths, pw.TableRow head, List<pw.TableRow> rows, [pw.TableRow? total]) {
    pw.Widget tb(List<pw.TableRow> r) => pw.Table(columnWidths: widths, children: r);
    if (rows.length <= 1) return [_Keep(tb([head, ...rows, if (total != null) total]))];
    return [
      _Keep(tb([head, rows.first])),
      for (final r in rows.sublist(1, rows.length - 1)) _Keep(tb([r])),
      _Keep(tb([rows.last, if (total != null) total])),
    ];
  }

  /// Таблица «По смете / Факт / Цена / Сумма».
  List<pw.Widget> factTable(List<HLine> rows, {required bool works, required String totalLabel, required int total}) {
    final cols = [
      (d.s.colNo, pw.Alignment.centerLeft),
      (d.s.colName, pw.Alignment.centerLeft),
      (d.s.colUnit, ctr),
      (h('colEst'), ctr),
      (h('colFact'), ctr),
      (h('colPrice'), r),
      (h('colSum'), r),
    ];
    return chunked(
      const {
        0: pw.FixedColumnWidth(20),
        1: pw.FlexColumnWidth(),
        2: pw.FixedColumnWidth(32),
        3: pw.FixedColumnWidth(44),
        4: pw.FixedColumnWidth(36),
        5: pw.FixedColumnWidth(50),
        6: pw.FixedColumnWidth(56),
      },
      headRow(cols),
      [for (final x in rows) _factRow(x, works)],
      totalRow(7, totalLabel, Money.format(total)),
    );
  }

  pw.TableRow _factRow(HLine x, bool works) {
    final l = x.line;
    final changed = !l.overEstimate && x.fact != l.qtyMilli;
    final byCust = !works && l.byCustomer;
    final price = works ? l.servicePrice : l.partPrice;
    final sum = works ? x.amounts.service : x.amounts.parts;
    return pw.TableRow(
      decoration: rowDeco(l.overEstimate || changed),
      verticalAlignment: pw.TableCellVerticalAlignment.middle,
      children: [
        c('${x.no}'),
        nameCell(
          l.name,
          byCust ? h('customerMaterial') : l.description,
          badge: l.overEstimate ? h('overBadge') : null,
        ),
        c(l.unit, a: ctr),
        c(l.overEstimate ? '—' : qty(l.qtyMilli), a: ctr),
        c(qty(x.fact),
            a: ctr,
            st: changed || l.overEstimate
                ? pw.TextStyle(font: semi, fontSize: 8, color: HandoverPdf.orange)
                : pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold, color: text)),
        c(byCust ? '—' : Money.format(price), a: r),
        c(byCust ? '—' : Money.format(sum), st: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold, color: text), a: r),
      ],
    );
  }

  pw.Widget signatures({bool showCustomer = true}) {
    final p = d.profile;
    final e = d.estimate;
    return _Keep(pw.Padding(
      padding: const pw.EdgeInsets.only(top: 18),
      child: PdfBuilder.signaturesBlock(
        s: d.s,
        // В документах сдачи линии подписей есть всегда.
        mode: e.signMode == 'mine' ? 'mine' : 'lines',
        masterName: p.masterName.isNotEmpty ? p.masterName : p.company,
        masterSign: d.masterSign,
        stamp: d.stamp,
        showCustomer: showCustomer,
        customerName: e.clientName,
        customerSign: d.customerSign,
        signedAt: e.handoverSignedAt,
      ),
    ));
  }

  pw.Widget kvRow(String l, String v, {bool bold = false, PdfColor? color}) => pw.Container(
        padding: const pw.EdgeInsets.symmetric(vertical: 3),
        decoration: const pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: HandoverPdf.lineColor, width: 0.6))),
        child: pw.Row(children: [
          pw.Expanded(child: pw.Text(l, style: pw.TextStyle(fontSize: 8.5, color: color ?? text))),
          pw.Text(v, style: pw.TextStyle(fontSize: 8.5, fontWeight: bold ? pw.FontWeight.bold : null, color: color ?? text)),
        ]),
      );

  // ------------------------------------------------------------ акт
  List<pw.Widget> act() {
    final e = d.estimate;
    final sum = d.sum;
    final t = sum.fact;
    final works = d.works;
    final mats = d.materials;
    final term = '${formatDate(e.date)} — ${formatDate(d.date)}';
    final out = <pw.Widget>[
      ...head(HDoc.act, more: [(h('pdfWorkTerm'), term), (h('handoverDate'), formatDate(d.date))]),
    ];
    if (works.isNotEmpty) {
      out
        ..add(section(h('pdfSec1')))
        ..addAll(factTable(works, works: true, totalLabel: h('worksTotal'), total: t.work))
        ..add(pw.SizedBox(height: 10));
    }
    if (mats.isNotEmpty) {
      out
        ..add(section(works.isEmpty ? h('pdfSec2').replaceFirst('2.', '1.') : h('pdfSec2'), hint: h('pdfSec2Hint')))
        ..addAll(factTable(mats, works: false, totalLabel: h('matTotal'), total: t.materials + t.extras))
        ..add(pw.SizedBox(height: 10));
    }

    final left = pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
      pw.Text('${h('actByEstimate')} ${e.number}: ${Money.format(sum.estimate.total)} $cur',
          style: const pw.TextStyle(fontSize: 8.5, color: text)),
      if (sum.diff != 0)
        pw.Text(
          '${sum.diff > 0 ? h('actOver') : h('difference')}: ${sum.diff > 0 ? '+' : '−'}${Money.format(sum.diff.abs())} $cur',
          style: pw.TextStyle(font: semi, fontSize: 8.5, color: HandoverPdf.orange),
        ),
      pw.SizedBox(height: 6),
      pw.Text(h('actStatement'), style: const pw.TextStyle(fontSize: 8, color: text)),
      pw.SizedBox(height: 6),
      if (d.warranty.isNotEmpty)
        pw.Text('${h('actWarrantyNote')} ${d.no(HDoc.warranty)}.', style: const pw.TextStyle(fontSize: 8, color: text)),
    ]);

    final right = pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [
      if (d.full) kvRow(h('actWorks'), Money.format(t.work), bold: true),
      kvRow(h('actMat'), Money.format(t.materials + t.extras), bold: true),
      if (t.discount > 0) kvRow(h('actDiscount'), '−${Money.format(t.discount)}', bold: true),
      pw.SizedBox(height: 6),
      pw.Container(
        padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: const pw.BoxDecoration(color: navy, borderRadius: pw.BorderRadius.all(pw.Radius.circular(4))),
        child: pw.Row(children: [
          pw.Expanded(
            child: pw.Text(h('actTotal'), style: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold, color: PdfColors.white)),
          ),
          pw.Text('${Money.format(t.total)} $cur', style: pw.TextStyle(font: extra, fontSize: 12, color: PdfColors.white)),
        ]),
      ),
      pw.SizedBox(height: 4),
      for (final p in d.payments)
        kvRow('${p.note.trim().isNotEmpty ? p.note.trim() : d.s.hMethod(p.method)} · ${formatDate(p.date)}', Money.format(p.amount)),
      pw.SizedBox(height: 5),
      if (sum.fullyPaid)
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(vertical: 5),
          alignment: pw.Alignment.center,
          decoration: const pw.BoxDecoration(color: HandoverPdf.greenBg, borderRadius: pw.BorderRadius.all(pw.Radius.circular(4))),
          child: pw.Text(
            sum.remaining < 0
                ? '${h('paidFull')} · ${h('overpaid').toLowerCase()} ${Money.format(-sum.remaining)}'
                : h('paidFull'),
            style: pw.TextStyle(font: semi, fontSize: 8.5, color: HandoverPdf.green),
          ),
        )
      else
        kvRow(h('leftToPay'), '${Money.format(sum.remaining)} $cur', bold: true),
    ]);

    out.add(_Keep(
      pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        section(works.isEmpty || mats.isEmpty ? h('pdfSec3').replaceFirst('3.', '2.') : h('pdfSec3')),
        pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Expanded(child: left),
          pw.SizedBox(width: 20),
          pw.SizedBox(width: 225, child: right),
        ]),
      ]),
    ));
    out.add(signatures());
    return out;
  }

  // ------------------------------------------------------------ ведомость
  List<pw.Widget> materialsDoc() {
    final mats = d.materials;
    final s = d.s;
    var total = 0;
    for (final x in mats) {
      total += x.amounts.parts;
    }
    final out = <pw.Widget>[...head(HDoc.materials, more: [(h('handoverDate'), formatDate(d.date))])];
    if (mats.isEmpty) {
      out.add(pw.Text(h('noMaterials'), style: const pw.TextStyle(fontSize: 9, color: grey)));
    } else {
      out.addAll(chunked(
        const {
          0: pw.FixedColumnWidth(20),
          1: pw.FlexColumnWidth(),
          2: pw.FixedColumnWidth(32),
          3: pw.FixedColumnWidth(40),
          4: pw.FixedColumnWidth(54),
          5: pw.FixedColumnWidth(50),
          6: pw.FixedColumnWidth(56),
        },
        headRow([
            (s.colNo, pw.Alignment.centerLeft),
            (s.colName, pw.Alignment.centerLeft),
            (s.colUnit, ctr),
            (s.colQty, ctr),
            (h('colWho'), ctr),
            (h('colPrice'), r),
            (h('colSum'), r),
          ]),
        [
          for (final x in mats)
            pw.TableRow(
              decoration: rowDeco(x.line.byCustomer),
              verticalAlignment: pw.TableCellVerticalAlignment.middle,
              children: [
                c('${x.no}'),
                nameCell(x.line.name, x.line.description, badge: x.line.overEstimate ? h('overBadge') : null),
                c(x.line.unit, a: ctr),
                c(qty(x.fact), a: ctr, st: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold, color: text)),
                c(x.line.byCustomer ? h('byCustomer') : h('byMaster'),
                    a: ctr,
                    st: pw.TextStyle(font: semi, fontSize: 7.5, color: x.line.byCustomer ? HandoverPdf.orange : navy)),
                c(x.line.byCustomer ? '—' : Money.format(x.line.partPrice), a: r),
                c(x.line.byCustomer ? '—' : Money.format(x.amounts.parts),
                    st: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold, color: text), a: r),
              ],
            ),
        ],
        totalRow(7, h('matTotal'), '${Money.format(total)} $cur'),
      ));
    }
    pw.Widget list(String title, List<String> items) => pw.Container(
          margin: const pw.EdgeInsets.only(top: 12),
          padding: const pw.EdgeInsets.all(10),
          decoration: const pw.BoxDecoration(color: HandoverPdf.bg, borderRadius: pw.BorderRadius.all(pw.Radius.circular(4))),
          child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.Text(title, style: pw.TextStyle(font: semi, fontSize: 9, color: navy)),
            pw.SizedBox(height: 4),
            for (var i = 0; i < items.length; i++)
              pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 2),
                child: pw.Text('${i + 1}. ${items[i]}', style: const pw.TextStyle(fontSize: 8.5, color: text)),
              ),
          ]),
        );
    final left = d.leftovers;
    final docs = d.handedDocs.map((x) => x.text).toList();
    if (left.isNotEmpty || docs.isNotEmpty) {
      out.add(pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        if (left.isNotEmpty) pw.Expanded(child: list(h('matLeftovers'), left)),
        if (left.isNotEmpty && docs.isNotEmpty) pw.SizedBox(width: 12),
        if (docs.isNotEmpty) pw.Expanded(child: list(h('matDocs'), docs)),
      ]));
    }
    out.add(pw.Padding(
      padding: const pw.EdgeInsets.only(top: 12),
      child: pw.Text(h('matReceived'), style: const pw.TextStyle(fontSize: 8.5, color: text)),
    ));
    out.add(signatures());
    return out;
  }

  // ------------------------------------------------------------ гарантия
  List<pw.Widget> warrantyDoc() {
    final s = d.s;
    final items = d.warranty;
    final p = d.profile;
    final out = <pw.Widget>[
      ...head(HDoc.warranty, more: [(h('handoverDate'), formatDate(d.date)), (h('docAct'), '№ ${d.no(HDoc.act)}')]),
    ];
    if (items.isEmpty) {
      out.add(pw.Text(h('noWarranty'), style: const pw.TextStyle(fontSize: 9, color: grey)));
    } else {
      out.addAll(chunked(
        const {
          0: pw.FixedColumnWidth(20),
          1: pw.FlexColumnWidth(),
          2: pw.FixedColumnWidth(80),
          3: pw.FixedColumnWidth(80),
        },
        headRow([(s.colNo, pw.Alignment.centerLeft), (h('warItem'), pw.Alignment.centerLeft), (h('colWarranty'), ctr), (h('colUntil'), ctr)]),
        [
          for (final x in items)
            pw.TableRow(
              decoration: rowDeco(false),
              verticalAlignment: pw.TableCellVerticalAlignment.middle,
              children: [
                c('${x.no}'),
                nameCell(x.line.name, x.line.description),
                c(s.hMonths(warrantyOf(x.line, p.warrantyMonths)), a: ctr, st: pw.TextStyle(font: semi, fontSize: 8, color: navy)),
                c(formatDate(warrantyUntil(d.date, warrantyOf(x.line, p.warrantyMonths))),
                    a: ctr, st: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold, color: text)),
              ],
            ),
        ],
      ));
    }
    out.add(pw.Container(
      margin: const pw.EdgeInsets.only(top: 14),
      padding: const pw.EdgeInsets.all(10),
      decoration: const pw.BoxDecoration(color: HandoverPdf.bg, borderRadius: pw.BorderRadius.all(pw.Radius.circular(4))),
      child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.Text(h('warTerms'), style: pw.TextStyle(font: semi, fontSize: 9, color: navy)),
        pw.SizedBox(height: 4),
        for (final k in ['warTerm1', 'warTerm2', 'warTerm3', 'warTerm4'])
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 2),
            child: pw.Text('•  ${h(k)}', style: const pw.TextStyle(fontSize: 8.5, color: text)),
          ),
        pw.SizedBox(height: 6),
        pw.RichText(
          text: pw.TextSpan(style: const pw.TextStyle(fontSize: 8.5, color: text), children: [
            pw.TextSpan(text: '${h('warCall')} '),
            pw.TextSpan(text: '№ ${d.no(HDoc.warranty)}', style: pw.TextStyle(font: semi, color: navy)),
            if (p.phone.isNotEmpty) pw.TextSpan(text: '  ·  ${s.tel}: ${p.phone}'),
          ]),
        ),
      ]),
    ));
    out.add(signatures());
    return out;
  }

  // ------------------------------------------------------------ фото
  List<pw.Widget> photosDoc() {
    const contentW = 595.28 - 72; // A4 минус поля
    const gap = 8.0;
    final out = <pw.Widget>[...head(HDoc.photos, more: [(h('handoverDate'), formatDate(d.date))])];
    final groups = d.photos.where((g) => g.images.isNotEmpty).toList();
    if (groups.isEmpty) {
      out.add(pw.Text(h('noPhotosPdf'), style: const pw.TextStyle(fontSize: 9, color: grey)));
    }
    for (final g in groups) {
      final n = g.group.grid.clamp(1, 4);
      final w = (contentW - gap * (n - 1)) / n;
      final hgt = n == 1 ? w * 0.62 : w * 0.75;
      final rows = <pw.Widget>[];
      for (var i = 0; i < g.images.length; i += n) {
        rows.add(pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: gap),
          child: pw.Row(children: [
            for (var j = 0; j < n; j++) ...[
              if (j > 0) pw.SizedBox(width: gap),
              if (i + j < g.images.length)
                pw.ClipRRect(
                  horizontalRadius: 4,
                  verticalRadius: 4,
                  child: pw.Container(
                    width: w,
                    height: hgt,
                    child: pw.Image(pw.MemoryImage(g.images[i + j]), fit: pw.BoxFit.cover),
                  ),
                )
              else
                pw.SizedBox(width: w, height: hgt),
            ],
          ]),
        ));
      }
      // Заголовок не остаётся внизу страницы один — идёт вместе с первым рядом.
      out.add(_Keep(
          pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.Container(
          margin: const pw.EdgeInsets.only(top: 6, bottom: 6),
          padding: const pw.EdgeInsets.only(bottom: 3),
          decoration: const pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: navy, width: 1))),
          child: pw.Row(children: [
            pw.Expanded(
              child: pw.Text(g.group.title.trim().isEmpty ? h('photoTitle') : g.group.title,
                  style: pw.TextStyle(font: semi, fontSize: 11, color: navy)),
            ),
            pw.Text(d.s.hPhotos(g.images.length), style: const pw.TextStyle(fontSize: 7.5, color: grey)),
          ]),
        ),
        rows.first,
      ])));
      out.addAll(rows.skip(1));
    }
    return out;
  }
}

/// Неразрывный блок: целиком на странице или целиком на следующей.
class _Keep extends pw.SingleChildWidget {
  _Keep(pw.Widget child) : super(child: child);

  @override
  bool get canSpan => false;

  @override
  bool get hasMoreWidgets => false;

  @override
  void paint(pw.Context context) {
    super.paint(context);
    paintChild(context);
  }
}
