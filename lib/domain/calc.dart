import '../core/utils/money.dart';
import 'enums.dart';

/// Строка для расчёта — без зависимостей от БД, чтобы легко тестировать.
class CalcLine {
  final ItemKind kind;
  final int qtyMilli;
  final int partPrice; // дирамы за единицу
  final int servicePrice; // дирамы за единицу
  final bool isTaxi;

  const CalcLine({
    required this.kind,
    required this.qtyMilli,
    required this.partPrice,
    required this.servicePrice,
    this.isTaxi = false,
  });
}

/// Настройки документа, влияющие на суммы.
class CalcOptions {
  final DocKind docKind;
  final int discount; // дирамы
  final int advancePercent; // 0..100
  final bool taxiSeparate;

  const CalcOptions({
    this.docKind = DocKind.full,
    this.discount = 0,
    this.advancePercent = 50,
    this.taxiSeparate = true,
  });
}

/// Суммы одной строки в данном виде документа.
class LineAmounts {
  final int parts; // кол-во × цена детали
  final int service; // кол-во × цена услуги (0 в «Только детали»)
  const LineAmounts(this.parts, this.service);
  int get sum => parts + service;
}

class Totals {
  final int materials;
  final int work;
  final int extras;
  final int discount;
  final int total;
  final int advancePercent;
  final int advance;
  final int remainder;

  const Totals({
    required this.materials,
    required this.work,
    required this.extras,
    required this.discount,
    required this.total,
    required this.advancePercent,
    required this.advance,
    required this.remainder,
  });

  static const zero = Totals(
      materials: 0, work: 0, extras: 0, discount: 0, total: 0, advancePercent: 0, advance: 0, remainder: 0);
}

/// Единственное место, где считаются деньги сметы.
/// Экран, PDF и Excel используют только его — суммы совпадают до дирама.
///
/// Правила (из ТЗ):
/// * Сумма строки = кол-во × (цена детали + цена услуги); каждая часть
///   округляется до дирама отдельно, поэтому Материалы + Работа = Σ строк.
/// * Материалы = Σ деталей; Работа = Σ услуг; Доп. расходы — строки вида extra.
/// * «Детали + услуги»: Итого = М + Р + Д − Скидка; Аванс = Итого × %, округлённый
///   до целого сомони; Остаток = Итого − Аванс.
/// * У доп. расходов цена услуги не учитывается.
/// * «Только детали»: цена услуги = 0, строки-работы не выводятся,
///   Итого = М + Д, без скидки и аванса.
/// * «Такси отдельной строкой» выключено: строки такси не входят в документ.
class Calc {
  Calc._();

  /// Попадает ли строка в документ этого вида.
  static bool isVisible(CalcLine l, CalcOptions o) {
    if (l.isTaxi && !o.taxiSeparate) return false;
    if (o.docKind == DocKind.partsOnly && l.kind == ItemKind.work) return false;
    return true;
  }

  static LineAmounts line(CalcLine l, CalcOptions o) {
    final parts = Money.mul(l.partPrice, l.qtyMilli);
    // У доп. расходов (такси, доставка, расходники) цены услуги нет.
    final hasService = o.docKind == DocKind.full && l.kind != ItemKind.extra;
    final service = hasService ? Money.mul(l.servicePrice, l.qtyMilli) : 0;
    return LineAmounts(parts, service);
  }

  static Totals totals(Iterable<CalcLine> lines, CalcOptions o) {
    var m = 0, w = 0, e = 0;
    for (final l in lines) {
      if (!isVisible(l, o)) continue;
      final a = line(l, o);
      if (l.kind == ItemKind.extra) {
        e += a.sum;
      } else {
        m += a.parts;
        w += a.service;
      }
    }
    if (o.docKind == DocKind.partsOnly) {
      final total = m + e;
      return Totals(
          materials: m, work: 0, extras: e, discount: 0, total: total, advancePercent: 0, advance: 0, remainder: total);
    }
    final gross = m + w + e;
    final disc = o.discount.clamp(0, gross);
    final total = gross - disc;
    final pct = o.advancePercent.clamp(0, 100);
    // Аванс — целые сомони; остаток = итого − аванс.
    final adv = Money.percentWhole(total, pct);
    return Totals(
      materials: m,
      work: w,
      extras: e,
      discount: disc,
      total: total,
      advancePercent: pct,
      advance: adv,
      remainder: total - adv,
    );
  }
}
