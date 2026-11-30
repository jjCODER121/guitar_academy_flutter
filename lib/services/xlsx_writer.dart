import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

/// Минимальный генератор .xlsx (Office Open XML): текст, числа, формулы
/// с готовыми значениями, стили, ширина столбцов, объединения, одна картинка.
/// Пакет excel не умеет вставлять изображения, поэтому пишем XML сами.

/// Стили ячеек — индексы в styles.xml (см. _stylesXml).
class XStyle {
  static const normal = 0;
  static const bold = 1;
  static const title = 2; // крупный жирный синий
  static const muted = 3; // серый мелкий
  static const header = 4; // белый на тёмно-синем
  static const room = 5; // жирный синий на светло-сером
  static const money = 6; // #,##0.00 с нижней линией
  static const moneyBold = 7;
  static const qty = 8; // 0.### по центру
  static const cellText = 9; // текст с переносом и нижней линией
  static const totalBox = 10; // белый жирный на тёмно-синем
  static const totalBoxMoney = 11;
  static const center = 12;
  static const big = 13; // «СМЕТА»
  static const percent = 14; // число по центру
  static const mutedRight = 15;
}

class XCell {
  final String? text;
  final num? number;
  final String? formula;
  final List<XRun>? rich;
  final int style;
  const XCell.text(this.text, {this.style = XStyle.normal}) : number = null, formula = null, rich = null;
  const XCell.num(this.number, {this.style = XStyle.normal}) : text = null, formula = null, rich = null;

  /// [cached] — значение, посчитанное приложением: его покажут программы,
  /// которые сами формулы не пересчитывают (просмотр в Telegram и т. п.).
  const XCell.formula(this.formula, num cached, {this.style = XStyle.normal})
      : number = cached,
        text = null,
        rich = null;
  const XCell.rich(this.rich, {this.style = XStyle.cellText}) : text = null, number = null, formula = null;
}

class XRun {
  final String text;
  final bool bold;
  final double size;
  final String color; // ARGB
  const XRun(this.text, {this.bold = false, this.size = 10, this.color = 'FF1C2430'});
}

class XImage {
  final Uint8List bytes;
  final String ext; // png | jpeg
  final int widthPx, heightPx;
  final int col, row; // левый верхний угол (0-based)
  const XImage(this.bytes, this.ext, this.widthPx, this.heightPx, {this.col = 0, this.row = 0});
}

class XSheet {
  final String name;
  final Map<int, Map<int, XCell>> _cells = {};
  final Map<int, double> colWidths = {};
  final Map<int, double> rowHeights = {};
  final Set<int> hiddenCols = {};
  final List<String> merges = [];
  XImage? image;

  XSheet(this.name);

  void set(int col, int row, XCell c) => (_cells[row] ??= {})[col] = c;

  static String colName(int c) {
    var n = c + 1;
    var s = '';
    while (n > 0) {
      final m = (n - 1) % 26;
      s = String.fromCharCode(65 + m) + s;
      n = (n - 1) ~/ 26;
    }
    return s;
  }

  static String ref(int col, int row) => '${colName(col)}${row + 1}';
}

class XlsxWriter {
  static Uint8List build(XSheet sheet) {
    final a = Archive();
    void add(String path, String xml) {
      final b = utf8.encode(xml);
      a.addFile(ArchiveFile(path, b.length, b));
    }

    final img = sheet.image;
    final imgExt = img == null ? null : (img.ext == 'jpg' ? 'jpeg' : img.ext);

    add('[Content_Types].xml', '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
<Default Extension="xml" ContentType="application/xml"/>
${imgExt == null ? '' : '<Default Extension="$imgExt" ContentType="image/$imgExt"/>'}
<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>
<Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>
<Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>
${img == null ? '' : '<Override PartName="/xl/drawings/drawing1.xml" ContentType="application/vnd.openxmlformats-officedocument.drawing+xml"/>'}
</Types>''');
    add('_rels/.rels', '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>
</Relationships>''');
    add('xl/workbook.xml', '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">
<sheets><sheet name="${_esc(sheet.name)}" sheetId="1" r:id="rId1"/></sheets>
<calcPr calcId="191029" fullCalcOnLoad="1"/>
</workbook>''');
    add('xl/_rels/workbook.xml.rels', '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/>
<Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>
</Relationships>''');
    add('xl/styles.xml', _stylesXml);
    add('xl/worksheets/sheet1.xml', _sheetXml(sheet));

    if (img != null) {
      add('xl/worksheets/_rels/sheet1.xml.rels', '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/drawing" Target="../drawings/drawing1.xml"/>
</Relationships>''');
      add('xl/drawings/_rels/drawing1.xml.rels', '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/image" Target="../media/image1.$imgExt"/>
</Relationships>''');
      const emu = 9525; // EMU на пиксель
      add('xl/drawings/drawing1.xml', '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<xdr:wsDr xmlns:xdr="http://schemas.openxmlformats.org/drawingml/2006/spreadsheetDrawing" xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">
<xdr:oneCellAnchor>
<xdr:from><xdr:col>${img.col}</xdr:col><xdr:colOff>38100</xdr:colOff><xdr:row>${img.row}</xdr:row><xdr:rowOff>38100</xdr:rowOff></xdr:from>
<xdr:ext cx="${img.widthPx * emu}" cy="${img.heightPx * emu}"/>
<xdr:pic>
<xdr:nvPicPr><xdr:cNvPr id="2" name="Logo"/><xdr:cNvPicPr><a:picLocks noChangeAspect="1"/></xdr:cNvPicPr></xdr:nvPicPr>
<xdr:blipFill><a:blip r:embed="rId1"/><a:stretch><a:fillRect/></a:stretch></xdr:blipFill>
<xdr:spPr><a:xfrm><a:off x="0" y="0"/><a:ext cx="${img.widthPx * emu}" cy="${img.heightPx * emu}"/></a:xfrm><a:prstGeom prst="rect"><a:avLst/></a:prstGeom></xdr:spPr>
</xdr:pic>
<xdr:clientData/>
</xdr:oneCellAnchor>
</xdr:wsDr>''');
      a.addFile(ArchiveFile('xl/media/image1.$imgExt', img.bytes.length, img.bytes));
    }

    return Uint8List.fromList(ZipEncoder().encode(a)!);
  }

  static String _sheetXml(XSheet s) {
    final b = StringBuffer('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n'
        '<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" '
        'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">');
    // Печать: вписать все столбцы в ширину листа A4.
    b.write('<sheetPr><pageSetUpPr fitToPage="1"/></sheetPr>');
    b.write('<sheetViews><sheetView workbookViewId="0" showGridLines="0"/></sheetViews>');
    b.write('<sheetFormatPr defaultRowHeight="15"/>');
    if (s.colWidths.isNotEmpty || s.hiddenCols.isNotEmpty) {
      b.write('<cols>');
      final cols = {...s.colWidths.keys, ...s.hiddenCols}.toList()..sort();
      for (final c in cols) {
        final w = s.colWidths[c] ?? 10;
        final hidden = s.hiddenCols.contains(c) ? ' hidden="1"' : '';
        b.write('<col min="${c + 1}" max="${c + 1}" width="$w" customWidth="1"$hidden/>');
      }
      b.write('</cols>');
    }
    b.write('<sheetData>');
    final rows = {...s._cells.keys, ...s.rowHeights.keys}.toList()..sort();
    for (final r in rows) {
      final h = s.rowHeights[r];
      b.write('<row r="${r + 1}"${h == null ? '' : ' ht="$h" customHeight="1"'}>');
      final cells = s._cells[r] ?? const {};
      for (final c in (cells.keys.toList()..sort())) {
        final cell = cells[c]!;
        final ref = XSheet.ref(c, r);
        final st = ' s="${cell.style}"';
        if (cell.formula != null) {
          b.write('<c r="$ref"$st><f>${_esc(cell.formula!)}</f><v>${_num(cell.number!)}</v></c>');
        } else if (cell.number != null) {
          b.write('<c r="$ref"$st><v>${_num(cell.number!)}</v></c>');
        } else if (cell.rich != null) {
          b.write('<c r="$ref"$st t="inlineStr"><is>');
          for (final run in cell.rich!) {
            b.write('<r><rPr>${run.bold ? '<b/>' : ''}<sz val="${run.size}"/><color rgb="${run.color}"/>'
                '<rFont val="Arial"/></rPr><t xml:space="preserve">${_esc(run.text)}</t></r>');
          }
          b.write('</is></c>');
        } else {
          b.write('<c r="$ref"$st t="inlineStr"><is><t xml:space="preserve">${_esc(cell.text ?? '')}</t></is></c>');
        }
      }
      b.write('</row>');
    }
    b.write('</sheetData>');
    if (s.merges.isNotEmpty) {
      b.write('<mergeCells count="${s.merges.length}">');
      for (final m in s.merges) {
        b.write('<mergeCell ref="$m"/>');
      }
      b.write('</mergeCells>');
    }
    b.write('<pageMargins left="0.5" right="0.5" top="0.6" bottom="0.6" header="0.3" footer="0.3"/>');
    b.write('<pageSetup paperSize="9" orientation="portrait" fitToWidth="1" fitToHeight="0"/>');
    if (s.image != null) b.write('<drawing r:id="rId1"/>');
    b.write('</worksheet>');
    return b.toString();
  }

  static String _num(num n) {
    if (n is int || n == n.roundToDouble()) return n.toInt().toString();
    return n.toStringAsFixed(3).replaceAll(RegExp(r'0+$'), '');
  }

  static String _esc(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      // Управляющие символы недопустимы в XML.
      .replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F]'), '');

  // Индексы cellXfs соответствуют XStyle.
  static const _stylesXml = '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
<numFmts count="2"><numFmt numFmtId="164" formatCode="#,##0.00"/><numFmt numFmtId="165" formatCode="0.###"/></numFmts>
<fonts count="8">
<font><sz val="10"/><color rgb="FF1C2430"/><name val="Arial"/></font>
<font><b/><sz val="10"/><color rgb="FF1C2430"/><name val="Arial"/></font>
<font><b/><sz val="15"/><color rgb="FF13294B"/><name val="Arial"/></font>
<font><sz val="9"/><color rgb="FF6B7785"/><name val="Arial"/></font>
<font><b/><sz val="9"/><color rgb="FFFFFFFF"/><name val="Arial"/></font>
<font><b/><sz val="10"/><color rgb="FF13294B"/><name val="Arial"/></font>
<font><b/><sz val="11"/><color rgb="FFFFFFFF"/><name val="Arial"/></font>
<font><b/><sz val="18"/><color rgb="FF13294B"/><name val="Arial"/></font>
</fonts>
<fills count="5">
<fill><patternFill patternType="none"/></fill>
<fill><patternFill patternType="gray125"/></fill>
<fill><patternFill patternType="solid"><fgColor rgb="FF13294B"/><bgColor indexed="64"/></patternFill></fill>
<fill><patternFill patternType="solid"><fgColor rgb="FFE8ECF2"/><bgColor indexed="64"/></patternFill></fill>
<fill><patternFill patternType="solid"><fgColor rgb="FFF3F5F8"/><bgColor indexed="64"/></patternFill></fill>
</fills>
<borders count="2">
<border><left/><right/><top/><bottom/><diagonal/></border>
<border><left/><right/><top/><bottom style="thin"><color rgb="FFE2E6EC"/></bottom><diagonal/></border>
</borders>
<cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>
<cellXfs count="16">
<xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/>
<xf numFmtId="0" fontId="1" fillId="0" borderId="0" xfId="0" applyFont="1"/>
<xf numFmtId="0" fontId="2" fillId="0" borderId="0" xfId="0" applyFont="1"/>
<xf numFmtId="0" fontId="3" fillId="0" borderId="0" xfId="0" applyFont="1"/>
<xf numFmtId="0" fontId="4" fillId="2" borderId="0" xfId="0" applyFont="1" applyFill="1" applyAlignment="1"><alignment horizontal="center" vertical="center" wrapText="1"/></xf>
<xf numFmtId="0" fontId="5" fillId="3" borderId="0" xfId="0" applyFont="1" applyFill="1"/>
<xf numFmtId="164" fontId="0" fillId="0" borderId="1" xfId="0" applyNumberFormat="1" applyBorder="1" applyAlignment="1"><alignment vertical="center"/></xf>
<xf numFmtId="164" fontId="1" fillId="0" borderId="1" xfId="0" applyNumberFormat="1" applyFont="1" applyBorder="1" applyAlignment="1"><alignment vertical="center"/></xf>
<xf numFmtId="165" fontId="0" fillId="0" borderId="1" xfId="0" applyNumberFormat="1" applyBorder="1" applyAlignment="1"><alignment horizontal="center" vertical="center"/></xf>
<xf numFmtId="0" fontId="0" fillId="0" borderId="1" xfId="0" applyBorder="1" applyAlignment="1"><alignment vertical="center" wrapText="1"/></xf>
<xf numFmtId="0" fontId="6" fillId="2" borderId="0" xfId="0" applyFont="1" applyFill="1" applyAlignment="1"><alignment vertical="center"/></xf>
<xf numFmtId="164" fontId="6" fillId="2" borderId="0" xfId="0" applyNumberFormat="1" applyFont="1" applyFill="1" applyAlignment="1"><alignment vertical="center"/></xf>
<xf numFmtId="0" fontId="0" fillId="0" borderId="1" xfId="0" applyBorder="1" applyAlignment="1"><alignment horizontal="center" vertical="center"/></xf>
<xf numFmtId="0" fontId="7" fillId="0" borderId="0" xfId="0" applyFont="1" applyAlignment="1"><alignment horizontal="right"/></xf>
<xf numFmtId="0" fontId="0" fillId="4" borderId="0" xfId="0" applyFill="1" applyAlignment="1"><alignment horizontal="center"/></xf>
<xf numFmtId="0" fontId="3" fillId="0" borderId="0" xfId="0" applyFont="1" applyAlignment="1"><alignment horizontal="right"/></xf>
</cellXfs>
<cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles>
</styleSheet>''';
}

/// Размеры картинки из заголовка PNG/JPEG (без декодирования).
(int, int)? imageSize(Uint8List b) {
  if (b.length > 24 && b[0] == 0x89 && b[1] == 0x50) {
    final bd = ByteData.sublistView(b);
    return (bd.getUint32(16), bd.getUint32(20));
  }
  if (b.length > 4 && b[0] == 0xFF && b[1] == 0xD8) {
    var i = 2;
    while (i + 9 < b.length) {
      if (b[i] != 0xFF) {
        i++;
        continue;
      }
      final marker = b[i + 1];
      final len = (b[i + 2] << 8) | b[i + 3];
      if (marker >= 0xC0 && marker <= 0xCF && marker != 0xC4 && marker != 0xC8 && marker != 0xCC) {
        final h = (b[i + 5] << 8) | b[i + 6];
        final w = (b[i + 7] << 8) | b[i + 8];
        return (w, h);
      }
      i += 2 + len;
    }
  }
  return null;
}
