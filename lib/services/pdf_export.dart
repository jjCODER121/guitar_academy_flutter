import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../core/utils/money.dart';
import '../domain/enums.dart';
import 'estimate_document.dart';
import 'media_store.dart';

/// PDF A4 со шрифтом Noto Sans — в нём есть все таджикские буквы
/// (Ғ ғ Ӣ ӣ Қ қ Ӯ ӯ Ҳ ҳ Ҷ ҷ), стандартные PDF-шрифты их не содержат.
class PdfExport {
  final MediaStore media;
  PdfExport(this.media);

  static const _blue = PdfColor.fromInt(0xFF1B5A8C);
  static const _blueLight = PdfColor.fromInt(0xFFDDEBF7);
  static const _grey = PdfColor.fromInt(0xFF666666);

  Future<File> build(EstimateDocument doc) async {
    final regular = pw.Font.ttf(await rootBundle.load('assets/fonts/NotoSans-Regular.ttf'));
    final bold = pw.Font.ttf(await rootBundle.load('assets/fonts/NotoSans-Bold.ttf'));
    final theme = pw.ThemeData.withFont(base: regular, bold: bold);

    final logoFile = await media.file(doc.profile.logoFile);
    final logo = logoFile == null ? null : pw.MemoryImage(await logoFile.readAsBytes());

    final s = doc.s;
    final e = doc.estimate;
    final date = _date(e.createdAt);

    final pdf = pw.Document(title: '${s.pdfTitle} ${e.number}', author: doc.profile.company);

    pdf.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(36, 32, 36, 36),
      theme: theme,
      header: (ctx) => ctx.pageNumber == 1 ? _header(doc, logo) : pw.SizedBox(),
      footer: (ctx) => pw.Container(
        alignment: pw.Alignment.centerRight,
        margin: const pw.EdgeInsets.only(top: 8),
        child: pw.Text('${e.number} · ${ctx.pageNumber}/${ctx.pagesCount}',
            style: const pw.TextStyle(fontSize: 8, color: _grey)),
      ),
      build: (ctx) => [
        pw.SizedBox(height: 10),
        pw.Center(
          child: pw.Text('${s.pdfTitle} № ${e.number}',
              style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold, color: _blue)),
        ),
        pw.Center(child: pw.Text('${s.date}: $date', style: const pw.TextStyle(fontSize: 10, color: _grey))),
        pw.SizedBox(height: 10),
        _infoTable(doc),
        pw.SizedBox(height: 12),
        for (final b in doc.blocks) ...[
          _roomTable(b, doc),
          pw.SizedBox(height: 10),
        ],
        _totals(doc),
        if (e.note.trim().isNotEmpty) ...[
          pw.SizedBox(height: 10),
          pw.Text('${s.note}: ${e.note}', style: const pw.TextStyle(fontSize: 10)),
        ],
        if (doc.profile.pdfFooter.trim().isNotEmpty) ...[
          pw.SizedBox(height: 8),
          pw.Text(doc.profile.pdfFooter, style: const pw.TextStyle(fontSize: 9, color: _grey)),
        ],
        pw.SizedBox(height: 28),
        _signatures(doc),
      ],
    ));

    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, '${doc.fileBaseName()}.pdf'));
    await file.writeAsBytes(await pdf.save(), flush: true);
    return file;
  }

  pw.Widget _header(EstimateDocument doc, pw.ImageProvider? logo) {
    final pr = doc.profile;
    final lines = <String>[
      if (pr.masterName.isNotEmpty && pr.company.isNotEmpty) pr.masterName,
      if (pr.phone.isNotEmpty) '${doc.s.phone}: ${pr.phone}',
      if (pr.telegram.isNotEmpty) 'Telegram: ${pr.telegram}',
    ];
    final title = pr.company.isNotEmpty ? pr.company : pr.masterName;
    return pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 8),
      decoration: const pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: _blue, width: 2))),
      child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.center, children: [
        if (logo != null)
          pw.Container(width: 56, height: 56, margin: const pw.EdgeInsets.only(right: 12), child: pw.Image(logo, fit: pw.BoxFit.contain)),
        pw.Expanded(
          child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.Text(title, style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold)),
            for (final l in lines) pw.Text(l, style: const pw.TextStyle(fontSize: 10)),
          ]),
        ),
      ]),
    );
  }

  pw.Widget _infoTable(EstimateDocument doc) {
    final s = doc.s;
    final e = doc.estimate;
    final rows = <List<String>>[
      if (e.title.isNotEmpty) [s.estimateTitle, e.title],
      if (e.clientName.isNotEmpty || e.clientPhone.isNotEmpty)
        [s.customer, [e.clientName, e.clientPhone].where((x) => x.isNotEmpty).join(', ')],
      if (e.objectAddress.isNotEmpty) [s.objectAddress, e.objectAddress],
    ];
    if (rows.isEmpty) return pw.SizedBox();
    return pw.Table(
      columnWidths: const {0: pw.FixedColumnWidth(110), 1: pw.FlexColumnWidth()},
      children: [
        for (final r in rows)
          pw.TableRow(children: [
            pw.Padding(padding: const pw.EdgeInsets.symmetric(vertical: 2), child: pw.Text(r[0], style: const pw.TextStyle(fontSize: 10, color: _grey))),
            pw.Padding(padding: const pw.EdgeInsets.symmetric(vertical: 2), child: pw.Text(r[1], style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold))),
          ]),
      ],
    );
  }

  pw.Widget _roomTable(RoomBlock b, EstimateDocument doc) {
    final s = doc.s;
    const cell = pw.TextStyle(fontSize: 9);
    final head = pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: PdfColors.white);
    pw.Widget c(String t, {pw.TextStyle? style, pw.Alignment align = pw.Alignment.centerLeft}) => pw.Container(
          alignment: align,
          padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 3),
          child: pw.Text(t, style: style ?? cell),
        );

    var sum = 0;
    final rows = <pw.TableRow>[];
    var n = 0;
    for (final i in b.items) {
      n++;
      final line = Money.lineTotal(i.priceDirams, i.qtyMilli);
      sum += line;
      rows.add(pw.TableRow(
        decoration: pw.BoxDecoration(color: n.isEven ? const PdfColor.fromInt(0xFFF5F8FA) : PdfColors.white),
        children: [
          c('$n', align: pw.Alignment.center),
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 3),
            child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
              pw.Text(i.name, style: cell),
              if (i.details.isNotEmpty) pw.Text(i.details, style: const pw.TextStyle(fontSize: 7.5, color: _grey)),
            ]),
          ),
          c(s.kindLabel(i.kind), style: const pw.TextStyle(fontSize: 7.5, color: _grey), align: pw.Alignment.center),
          c(i.unit, align: pw.Alignment.center),
          c(Qty.format(i.qtyMilli), align: pw.Alignment.centerRight),
          c(Money.format(i.priceDirams), align: pw.Alignment.centerRight),
          c(Money.format(line), align: pw.Alignment.centerRight),
        ],
      ));
    }

    return pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [
      pw.Container(
        color: _blueLight,
        padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: pw.Text(b.name, style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: _blue)),
      ),
      pw.Table(
        border: const pw.TableBorder(
          horizontalInside: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
          bottom: pw.BorderSide(color: PdfColors.grey400, width: 0.5),
        ),
        columnWidths: const {
          0: pw.FixedColumnWidth(22),
          1: pw.FlexColumnWidth(),
          2: pw.FixedColumnWidth(52),
          3: pw.FixedColumnWidth(32),
          4: pw.FixedColumnWidth(40),
          5: pw.FixedColumnWidth(58),
          6: pw.FixedColumnWidth(64),
        },
        children: [
          pw.TableRow(
            repeat: true,
            decoration: const pw.BoxDecoration(color: _blue),
            children: [
              c('№', style: head, align: pw.Alignment.center),
              c(s.name, style: head),
              c('', style: head),
              c(s.unit, style: head, align: pw.Alignment.center),
              c(s.qty, style: head, align: pw.Alignment.centerRight),
              c(s.price, style: head, align: pw.Alignment.centerRight),
              c(s.sum, style: head, align: pw.Alignment.centerRight),
            ],
          ),
          ...rows,
          pw.TableRow(children: [
            c(''),
            c('${s.total}: ${b.name}', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
            c(''),
            c(''),
            c(''),
            c(''),
            c(Money.format(sum), style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold), align: pw.Alignment.centerRight),
          ]),
        ],
      ),
    ]);
  }

  pw.Widget _totals(EstimateDocument doc) {
    final s = doc.s;
    final t = doc.totals;
    final cur = doc.currency;
    final e = doc.estimate;
    pw.Widget row(String label, int value, {bool strong = false, bool big = false}) => pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 2),
          child: pw.Row(children: [
            pw.Expanded(child: pw.Text(label, style: pw.TextStyle(fontSize: big ? 13 : 10, fontWeight: strong ? pw.FontWeight.bold : null))),
            pw.Text(Money.formatWithSymbol(value, cur),
                style: pw.TextStyle(fontSize: big ? 13 : 10, fontWeight: strong ? pw.FontWeight.bold : null, color: big ? _blue : null)),
          ]),
        );

    final discountLabel = e.discountMode == DiscountMode.percent
        ? '${s.discount} ${(e.discountValue / 100).toStringAsFixed(e.discountValue % 100 == 0 ? 0 : 2)}%'
        : s.discount;

    return pw.Row(children: [
      pw.Spacer(),
      pw.Container(
        width: 260,
        padding: const pw.EdgeInsets.all(8),
        decoration: pw.BoxDecoration(border: pw.Border.all(color: _blue, width: 1)),
        child: pw.Column(children: [
          if (t.materials != 0) row(s.materials, t.materials),
          if (t.works != 0) row(s.worksSum, t.works),
          if (t.expenses != 0) row(s.expenses, t.expenses),
          if (t.discount != 0) ...[
            pw.Divider(height: 6, color: PdfColors.grey400),
            row(s.subtotal, t.subtotal),
            row(discountLabel, -t.discount),
          ],
          pw.Divider(height: 6, color: PdfColors.grey400),
          row(s.total, t.total, strong: true),
          if (t.advance != 0) row(s.advance, -t.advance),
          if (t.advance != 0) row(s.toPay, t.toPay, strong: true, big: true),
        ]),
      ),
    ]);
  }

  pw.Widget _signatures(EstimateDocument doc) {
    final s = doc.s;
    final pr = doc.profile;
    final e = doc.estimate;
    pw.Widget sign(String role, String who) => pw.Expanded(
          child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.Text(role, style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 26),
            pw.Container(height: 0.8, color: PdfColors.black, margin: const pw.EdgeInsets.only(right: 24)),
            pw.Text('(${s.signature})', style: const pw.TextStyle(fontSize: 8, color: _grey)),
            if (who.isNotEmpty) pw.Text(who, style: const pw.TextStyle(fontSize: 9)),
          ]),
        );
    return pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
      sign(s.contractor, pr.masterName.isNotEmpty ? pr.masterName : pr.company),
      sign(s.customer, e.clientName),
    ]);
  }

  static String _date(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';
}
