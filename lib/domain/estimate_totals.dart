import '../core/utils/money.dart';
import 'enums.dart';

/// Минимальное описание строки для расчёта (не зависит от Drift — легко тестировать).
class TotalsLine {
  final ItemKind kind;
  final int priceDirams;
  final int qtyMilli;
  const TotalsLine(this.kind, this.priceDirams, this.qtyMilli);

  int get sum => Money.lineTotal(priceDirams, qtyMilli);
}

/// Итоги сметы. Все суммы — целые дирамы.
class EstimateTotals {
  final int materials;
  final int works;
  final int expenses;
  final int discount;
  final int advance;

  const EstimateTotals({
    required this.materials,
    required this.works,
    required this.expenses,
    required this.discount,
    required this.advance,
  });

  static const zero = EstimateTotals(materials: 0, works: 0, expenses: 0, discount: 0, advance: 0);

  int get subtotal => materials + works + expenses;
  int get total => subtotal - discount;
  int get toPay => total - advance;

  static EstimateTotals calculate({
    required Iterable<TotalsLine> lines,
    required DiscountMode discountMode,
    required int discountValue,
    required int advanceDirams,
  }) {
    var m = 0, w = 0, e = 0;
    for (final l in lines) {
      switch (l.kind) {
        case ItemKind.material:
          m += l.sum;
        case ItemKind.work:
          w += l.sum;
        case ItemKind.expense:
          e += l.sum;
      }
    }
    final sub = m + w + e;
    var disc = switch (discountMode) {
      DiscountMode.none => 0,
      DiscountMode.percent => Money.percentOf(sub, discountValue.clamp(0, 10000)),
      DiscountMode.amount => discountValue,
    };
    if (disc > sub) disc = sub;
    if (disc < 0) disc = 0;
    return EstimateTotals(materials: m, works: w, expenses: e, discount: disc, advance: advanceDirams);
  }
}
