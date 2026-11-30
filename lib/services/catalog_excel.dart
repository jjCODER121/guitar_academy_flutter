import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:excel/excel.dart' as xl;

import '../core/utils/money.dart';
import '../data/db/database.dart';
import '../domain/enums.dart';
import 'xlsx_writer.dart';

/// Импорт и экспорт прайса каталога в Excel.
/// Столбцы: ID | Тип | Категория | Название | Марка | Модель | Размер |
/// Назначение | Ед. | Цена детали | Цена услуги | Дата цены
class CatalogExcel {
  static const headers = [
    'ID', 'Тип', 'Категория', 'Название', 'Марка', 'Модель', 'Размер', //
    'Назначение', 'Ед.', 'Цена детали', 'Цена услуги', 'Дата цены',
  ];

  static const _kindNames = {ItemKind.part: 'Деталь', ItemKind.work: 'Работа', ItemKind.extra: 'Доп. расход'};

  static Uint8List export(List<CatalogItem> items, List<CatalogCategory> cats) {
    final names = {for (final c in cats) c.id: c.nameRu};
    final sh = XSheet('Каталог');
    for (var c = 0; c < headers.length; c++) {
      sh.set(c, 0, XCell.text(headers[c], style: XStyle.header));
    }
    sh.colWidths.addAll({0: 6, 1: 11, 2: 18, 3: 36, 4: 14, 5: 14, 6: 12, 7: 30, 8: 7, 9: 12, 10: 12, 11: 12});
    var r = 1;
    for (final i in items) {
      sh.set(0, r, XCell.num(i.id));
      sh.set(1, r, XCell.text(_kindNames[i.kind]!));
      sh.set(2, r, XCell.text(names[i.categoryId] ?? ''));
      sh.set(3, r, XCell.text(i.name));
      sh.set(4, r, XCell.text(i.brand));
      sh.set(5, r, XCell.text(i.model));
      sh.set(6, r, XCell.text(i.size));
      sh.set(7, r, XCell.text(i.purpose));
      sh.set(8, r, XCell.text(i.unit));
      sh.set(9, r, XCell.num(Money.toMajor(i.partPrice), style: XStyle.money));
      sh.set(10, r, XCell.num(Money.toMajor(i.servicePrice), style: XStyle.money));
      sh.set(11, r, XCell.text(i.priceDate == null ? '' : formatDate(i.priceDate!)));
      r++;
    }
    return XlsxWriter.build(sh);
  }

  /// Разбирает файл и возвращает готовые к сохранению позиции.
  /// Позиция с существующим ID обновляется, без ID — добавляется.
  static List<ImportRow> parse(Uint8List bytes) {
    final book = xl.Excel.decodeBytes(bytes);
    final table = book.tables.values.first;
    final rows = table.rows;
    if (rows.isEmpty) return const [];

    String cell(List<xl.Data?> row, int i) {
      if (i >= row.length || row[i] == null) return '';
      final v = row[i]!.value;
      return switch (v) {
        null => '',
        xl.TextCellValue() => v.value.toString(),
        xl.IntCellValue() => v.value.toString(),
        xl.DoubleCellValue() => v.value.toString(),
        _ => v.toString(),
      };
    }

    // Колонки ищем по заголовкам — порядок можно менять.
    final head = [for (var i = 0; i < rows.first.length; i++) cell(rows.first, i).trim().toLowerCase()];
    int col(String name) => head.indexOf(name.toLowerCase());
    final ci = {for (final h in headers) h: col(h)};
    if (ci['Название']! < 0) throw const FormatException('Нет столбца «Название»');

    String get(List<xl.Data?> row, String h) => ci[h]! < 0 ? '' : cell(row, ci[h]!).trim();

    final result = <ImportRow>[];
    for (final row in rows.skip(1)) {
      final name = get(row, 'Название');
      if (name.isEmpty) continue;
      final kindText = get(row, 'Тип').toLowerCase();
      final kind = kindText.startsWith('раб')
          ? ItemKind.work
          : (kindText.startsWith('доп') ? ItemKind.extra : ItemKind.part);
      result.add(ImportRow(
        id: int.tryParse(get(row, 'ID').split('.').first),
        category: get(row, 'Категория'),
        data: CatalogItemsCompanion(
          kind: Value(kind),
          name: Value(name),
          brand: Value(get(row, 'Марка')),
          model: Value(get(row, 'Модель')),
          size: Value(get(row, 'Размер')),
          purpose: Value(get(row, 'Назначение')),
          unit: Value(get(row, 'Ед.').isEmpty ? 'шт' : get(row, 'Ед.')),
          partPrice: Value(Money.parse(get(row, 'Цена детали')) ?? 0),
          servicePrice: Value(Money.parse(get(row, 'Цена услуги')) ?? 0),
          priceDate: Value(DateTime.now()),
        ),
      ));
    }
    return result;
  }
}

class ImportRow {
  final int? id;
  final String category;
  final CatalogItemsCompanion data;
  const ImportRow({required this.id, required this.category, required this.data});
}
