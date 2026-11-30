import 'dart:typed_data';

import '../core/utils/money.dart';
import '../domain/enums.dart';
import 'document_data.dart';
import 'xlsx_writer.dart';

/// Смета в Excel: те же колонки, что в PDF, суммы — формулами.
/// Скрытые столбцы: сумма детали, сумма услуги и вид строки (P/W/E) —
/// из них формулы собирают «Материалы», «Работу» и «Доп. расходы».
class ExcelExport {
  static Uint8List build(DocumentData d) {
    final s = d.s;
    final p = d.profile;
    final e = d.estimate;
    final full = d.full;
    final sh = XSheet(s.fileWord);

    // Колонки
    const cNo = 0, cName = 1, cUnit = 2, cQty = 3, cPart = 4;
    const cServ = 5;
    final cSum = full ? 6 : 5;
    final hP = cSum + 1, hS = cSum + 2, hK = cSum + 3;
    String r(int c, int row) => XSheet.ref(c, row);

    sh.colWidths.addAll({cNo: 5, cName: 46, cUnit: 7, cQty: 8, cPart: 13, if (full) cServ: 13, cSum: 14});
    sh.hiddenCols.addAll({hP, hS, hK});

    var row = 0;

    // ---------- шапка: логотип слева, «СМЕТА» справа
    if (d.logo != null) {
      final size = imageSize(d.logo!) ?? (300, 300);
      const h = 90;
      final w = (size.$1 * h / size.$2).round().clamp(40, 260);
      sh.image = XImage(d.logo!, d.logoExt == 'png' ? 'png' : 'jpeg', w, h);
      for (var i = 0; i < 5; i++) {
        sh.rowHeights[i] = 19;
      }
    }
    sh.set(cSum, 0, XCell.text(s.pdfTitle(d.kind), style: XStyle.big));
    sh.set(cSum, 1, XCell.text('№ ${e.number} ${s.pdfFrom} ${formatDate(e.date)}', style: XStyle.mutedRight));
    row = d.logo != null ? 5 : 0;

    if (p.company.isNotEmpty) sh.set(cName, row++, XCell.text(p.company, style: XStyle.title));
    if (p.slogan.isNotEmpty) sh.set(cName, row++, XCell.text(p.slogan.toUpperCase(), style: XStyle.muted));
    if (p.services.isNotEmpty) sh.set(cName, row++, XCell.text(p.services));
    final contacts = [
      if (p.phone.isNotEmpty) '${s.tel}: ${p.phone}',
      if (p.messenger.isNotEmpty) 'Telegram: ${p.messenger}',
    ].join(' · ');
    if (contacts.isNotEmpty) sh.set(cName, row++, XCell.text(contacts));
    row++;

    // ---------- заказчик
    String v(String x) => x.trim().isEmpty ? '________________' : x;
    sh.set(cName, row, XCell.text('${s.customer}: ${v(e.clientName)}'));
    sh.set(cPart, row++, XCell.text('${s.clientPhone}: ${v(e.clientPhone)}'));
    sh.set(cName, row, XCell.text('${s.object}: ${v(e.objectName)}'));
    sh.set(cPart, row++, XCell.text('${s.address}: ${v(e.address)}'));
    row++;

    // ---------- заголовок таблицы
    final headers = <int, String>{
      cNo: s.colNo,
      cName: s.colName,
      cUnit: s.colUnit,
      cQty: s.colQty,
      cPart: s.colPart,
      if (full) cServ: s.colService,
      cSum: s.colSum,
    };
    headers.forEach((c, t) => sh.set(c, row, XCell.text(t, style: XStyle.header)));
    sh.rowHeights[row] = 28;
    row++;
    final first = row;

    // ---------- строки по комнатам
    for (final room in d.rooms) {
      for (var c = cNo; c <= cSum; c++) {
        sh.set(c, row, XCell.text(c == cName ? room.name : '', style: XStyle.room));
      }
      row++;
      final start = row;
      for (final l in room.lines) {
        final ln = l.line;
        sh.set(cNo, row, XCell.num(l.no, style: XStyle.center));
        sh.set(
            cName,
            row,
            XCell.rich([
              XRun(ln.name, bold: true),
              if (ln.description.isNotEmpty) XRun('\n${ln.description}', size: 8.5, color: 'FF6B7785'),
            ]));
        sh.set(cUnit, row, XCell.text(ln.unit, style: XStyle.center));
        sh.set(cQty, row, XCell.num(Qty.toDouble(ln.qtyMilli), style: XStyle.qty));
        sh.set(cPart, row, XCell.num(Money.toMajor(ln.partPrice), style: XStyle.money));
        if (full) sh.set(cServ, row, XCell.num(Money.toMajor(ln.kind == ItemKind.extra ? 0 : ln.servicePrice), style: XStyle.money));
        // Скрытые помощники — ровно те же округления, что в приложении.
        sh.set(hP, row, XCell.formula('ROUND(${r(cQty, row)}*${r(cPart, row)},2)', Money.toMajor(l.amounts.parts)));
        sh.set(
            hS,
            row,
            full && ln.kind != ItemKind.extra
                ? XCell.formula('ROUND(${r(cQty, row)}*${r(cServ, row)},2)', Money.toMajor(l.amounts.service))
                : const XCell.num(0));
        sh.set(hK, row, XCell.text(switch (ln.kind) { ItemKind.part => 'P', ItemKind.work => 'W', ItemKind.extra => 'E' }));
        sh.set(cSum, row, XCell.formula('${r(hP, row)}+${r(hS, row)}', Money.toMajor(l.amounts.sum), style: XStyle.moneyBold));
        sh.rowHeights[row] = ln.description.isEmpty ? 18 : 30;
        row++;
      }
      sh.set(cName, row, XCell.text(s.roomTotal(room.name), style: XStyle.muted));
      sh.set(cSum, row, XCell.formula('SUM(${r(cSum, start)}:${r(cSum, row - 1)})', Money.toMajor(room.total), style: XStyle.moneyBold));
      row++;
    }
    final last = row - 1;
    row++;

    // ---------- итоги
    final t = d.totals;
    String rng(int c) => '${r(c, first)}:${r(c, last)}';
    final labelCol = cSum - 2;
    int put(String label, String formula, int cached, {int style = XStyle.moneyBold}) {
      sh.set(labelCol, row, XCell.text(label, style: XStyle.bold));
      sh.merges.add('${r(labelCol, row)}:${r(cSum - 1, row)}');
      sh.set(cSum, row, XCell.formula(formula, Money.toMajor(cached), style: style));
      return row++;
    }

    final condStart = row;
    final mRow = put(s.materials, 'SUMIF(${rng(hK)},"<>E",${rng(hP)})', t.materials);
    final wRow = full ? put(s.work, 'SUMIF(${rng(hK)},"<>E",${rng(hS)})', t.work) : -1;
    final eRow = put(s.extras, 'SUMIF(${rng(hK)},"E",${rng(cSum)})', t.extras);

    int totalRow;
    if (full) {
      final dRow = row;
      sh.set(labelCol, row, XCell.text(s.discount, style: XStyle.bold));
      sh.merges.add('${r(labelCol, row)}:${r(cSum - 1, row)}');
      sh.set(cSum, row++, XCell.num(Money.toMajor(t.discount), style: XStyle.moneyBold));
      totalRow = row;
      sh.set(labelCol, row, XCell.text(s.totalToPay, style: XStyle.totalBox));
      sh.set(cSum - 1, row, const XCell.text('', style: XStyle.totalBox));
      sh.merges.add('${r(labelCol, row)}:${r(cSum - 1, row)}');
      sh.set(
          cSum,
          row++,
          XCell.formula('${r(cSum, mRow)}+${r(cSum, wRow)}+${r(cSum, eRow)}-${r(cSum, dRow)}', Money.toMajor(t.total),
              style: XStyle.totalBoxMoney));
      sh.rowHeights[totalRow] = 24;
      // Аванс: процент в отдельной ячейке — можно поменять в Excel.
      final aRow = row;
      sh.set(labelCol, row, XCell.text(s.advance, style: XStyle.bold));
      sh.set(cSum - 1, row, XCell.num(t.advancePercent, style: XStyle.percent));
      sh.set(cSum, row++, XCell.formula('ROUND(${r(cSum, totalRow)}*${r(cSum - 1, aRow)}/100,0)', Money.toMajor(t.advance),
          style: XStyle.moneyBold));
      sh.set(labelCol, row, XCell.text(s.remainder, style: XStyle.bold));
      sh.merges.add('${r(labelCol, row)}:${r(cSum - 1, row)}');
      sh.set(cSum, row++, XCell.formula('${r(cSum, totalRow)}-${r(cSum, aRow)}', Money.toMajor(t.remainder),
          style: XStyle.moneyBold));
    } else {
      totalRow = row;
      sh.set(labelCol, row, XCell.text(s.totalParts, style: XStyle.totalBox));
      sh.set(cSum - 1, row, const XCell.text('', style: XStyle.totalBox));
      sh.merges.add('${r(labelCol, row)}:${r(cSum - 1, row)}');
      sh.set(cSum, row++, XCell.formula('${r(cSum, mRow)}+${r(cSum, eRow)}', Money.toMajor(t.total), style: XStyle.totalBoxMoney));
      sh.rowHeights[totalRow] = 24;
      sh.set(labelCol, row++, XCell.text(s.workNotIncluded, style: XStyle.muted));
    }

    // ---------- условия (слева от итогов)
    var cr = condStart;
    sh.set(cName, cr++, XCell.text(s.conditions, style: XStyle.bold));
    for (final c in [
      s.condPrices(p.priceValidDays),
      if (e.workTerm.trim().isNotEmpty) s.condTerm(e.workTerm.trim()),
      if (full && p.warrantyMonths > 0) s.condWarranty(p.warrantyMonths),
      s.condCurrency(p.currency),
    ]) {
      sh.set(cName, cr++, XCell.text(c));
    }
    row = (row > cr ? row : cr) + 2;

    // ---------- подписи
    sh.set(cName, row, XCell.text('${s.master}: ____________ / ${s.signature}'));
    sh.set(cPart, row++, XCell.text('${s.customer}: ____________ / ${s.signature}'));
    if (p.footerText.trim().isNotEmpty) {
      row++;
      sh.set(cName, row, XCell.text(p.footerText, style: XStyle.muted));
    }

    return XlsxWriter.build(sh);
  }
}
