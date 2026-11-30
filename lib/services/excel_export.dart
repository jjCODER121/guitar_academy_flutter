import 'dart:io';

import 'package:excel/excel.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../core/utils/money.dart';
import '../domain/enums.dart';
import 'estimate_document.dart';

/// Excel-смета с живыми формулами: сумма строки = Кол-во × Цена,
/// итоги комнат = СУММ, итоги по видам = СУММЕСЛИ по скрытому коду вида.
/// Заказчик может поменять количество — всё пересчитается.
class ExcelExport {
  Future<File> build(EstimateDocument doc) async {
    final s = doc.s;
    final e = doc.estimate;
    final excel = Excel.createExcel();
    const sheetName = 'Smeta';
    excel.rename('Sheet1', sheetName);
    final sh = excel[sheetName];

    final bold = CellStyle(bold: true);
    final title = CellStyle(bold: true, fontSize: 14);
    final header = CellStyle(
      bold: true,
      fontColorHex: ExcelColor.fromHexString('#FFFFFFFF'),
      backgroundColorHex: ExcelColor.fromHexString('#FF1B5A8C'),
      horizontalAlign: HorizontalAlign.Center,
    );
    final roomStyle = CellStyle(bold: true, backgroundColorHex: ExcelColor.fromHexString('#FFDDEBF7'));
    final money = CellStyle(numberFormat: NumFormat.standard_4, horizontalAlign: HorizontalAlign.Right);
    final moneyBold = CellStyle(bold: true, numberFormat: NumFormat.standard_4, horizontalAlign: HorizontalAlign.Right);

    var r = 0; // текущая строка (0-based)
    void set(int col, int row, CellValue v, [CellStyle? st]) {
      final cell = sh.cell(CellIndex.indexByColumnRow(columnIndex: col, rowIndex: row));
      cell.value = v;
      if (st != null) cell.cellStyle = st;
    }

    String a1(int col, int row) => CellIndex.indexByColumnRow(columnIndex: col, rowIndex: row).cellId;

    // Шапка
    final pr = doc.profile;
    set(0, r++, TextCellValue(pr.company.isNotEmpty ? pr.company : pr.masterName), title);
    final contacts = [pr.phone, if (pr.telegram.isNotEmpty) 'Telegram ${pr.telegram}'].where((x) => x.isNotEmpty).join(' · ');
    if (contacts.isNotEmpty) set(0, r++, TextCellValue(contacts));
    r++;
    set(0, r++, TextCellValue('${s.pdfTitle} № ${e.number}  (${s.date}: ${_date(e.createdAt)})'), title);
    if (e.title.isNotEmpty) set(0, r++, TextCellValue('${s.estimateTitle}: ${e.title}'));
    if (e.clientName.isNotEmpty || e.clientPhone.isNotEmpty) {
      set(0, r++, TextCellValue('${s.customer}: ${[e.clientName, e.clientPhone].where((x) => x.isNotEmpty).join(', ')}'));
    }
    if (e.objectAddress.isNotEmpty) set(0, r++, TextCellValue('${s.objectAddress}: ${e.objectAddress}'));
    r++;

    // Заголовок таблицы
    final headers = ['№', s.name, s.unit, s.qty, '${s.price}, ${doc.currency}', '${s.sum}, ${doc.currency}', 'K'];
    for (var c = 0; c < headers.length; c++) {
      set(c, r, TextCellValue(headers[c]), header);
    }
    r++;
    final firstDataRow = r;

    var n = 0;
    for (final b in doc.blocks) {
      set(0, r, TextCellValue(''), roomStyle);
      set(1, r, TextCellValue(b.name), roomStyle);
      for (var c = 2; c <= 5; c++) {
        set(c, r, TextCellValue(''), roomStyle);
      }
      r++;
      final start = r;
      for (final i in b.items) {
        n++;
        set(0, r, IntCellValue(n));
        set(1, r, TextCellValue(i.details.isEmpty ? i.name : '${i.name} (${i.details})'));
        set(2, r, TextCellValue(i.unit));
        set(3, r, DoubleCellValue(Qty.toDouble(i.qtyMilli)));
        set(4, r, DoubleCellValue(Money.toMajor(i.priceDirams)), money);
        set(5, r, FormulaCellValue('ROUND(${a1(3, r)}*${a1(4, r)},2)'), money);
        set(6, r, TextCellValue(_kindCode(i.kind)));
        r++;
      }
      final end = r - 1;
      set(1, r, TextCellValue('${s.total}: ${b.name}'), bold);
      set(5, r, FormulaCellValue('SUM(${a1(5, start)}:${a1(5, end)})'), moneyBold);
      r += 2;
    }
    final lastDataRow = r - 1;

    // Итоги
    String kindSum(String code) =>
        'SUMIF(${a1(6, firstDataRow)}:${a1(6, lastDataRow)},"$code",${a1(5, firstDataRow)}:${a1(5, lastDataRow)})';

    final matRow = r;
    set(4, r, TextCellValue(s.materials), bold);
    set(5, r++, FormulaCellValue(kindSum('M')), money);
    final workRow = r;
    set(4, r, TextCellValue(s.worksSum), bold);
    set(5, r++, FormulaCellValue(kindSum('W')), money);
    final expRow = r;
    set(4, r, TextCellValue(s.expenses), bold);
    set(5, r++, FormulaCellValue(kindSum('E')), money);
    final subRow = r;
    set(4, r, TextCellValue(s.subtotal), bold);
    set(5, r++, FormulaCellValue('${a1(5, matRow)}+${a1(5, workRow)}+${a1(5, expRow)}'), moneyBold);

    final discRow = r;
    if (e.discountMode == DiscountMode.percent) {
      set(2, r, TextCellValue('%'));
      set(3, r, DoubleCellValue(e.discountValue / 100.0));
      set(4, r, TextCellValue(s.discount), bold);
      set(5, r++, FormulaCellValue('ROUND(${a1(5, subRow)}*${a1(3, discRow)}/100,2)'), money);
    } else {
      set(4, r, TextCellValue(s.discount), bold);
      set(5, r++, DoubleCellValue(Money.toMajor(doc.totals.discount)), money);
    }
    final totalRow = r;
    set(4, r, TextCellValue(s.total), bold);
    set(5, r++, FormulaCellValue('${a1(5, subRow)}-${a1(5, discRow)}'), moneyBold);
    final advRow = r;
    set(4, r, TextCellValue(s.advance), bold);
    set(5, r++, DoubleCellValue(Money.toMajor(e.advanceDirams)), money);
    set(4, r, TextCellValue(s.toPay), CellStyle(bold: true, fontSize: 13));
    set(5, r++, FormulaCellValue('${a1(5, totalRow)}-${a1(5, advRow)}'),
        CellStyle(bold: true, fontSize: 13, numberFormat: NumFormat.standard_4, horizontalAlign: HorizontalAlign.Right));

    r += 2;
    set(1, r, TextCellValue('${s.contractor}: ____________ ${pr.masterName}'));
    set(4, r, TextCellValue('${s.customer}: ____________ ${e.clientName}'));

    sh.setColumnWidth(0, 6);
    sh.setColumnWidth(1, 48);
    sh.setColumnWidth(2, 8);
    sh.setColumnWidth(3, 10);
    sh.setColumnWidth(4, 18);
    sh.setColumnWidth(5, 16);
    sh.setColumnWidth(6, 3);

    final bytes = excel.encode();
    if (bytes == null) throw StateError('Excel encode failed');
    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, '${doc.fileBaseName()}.xlsx'));
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  static String _kindCode(ItemKind k) => switch (k) {
        ItemKind.material => 'M',
        ItemKind.work => 'W',
        ItemKind.expense => 'E',
      };

  static String _date(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';
}
