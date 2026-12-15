import 'dart:convert';

import '../data/db/database.dart';
import '../data/repositories/repos.dart';
import 'calc.dart';
import 'enums.dart';

/// Сдача объекта: факт против сметы, оплаты, гарантия.
/// Деньги считает тот же [Calc] — суммы в акте и на экране совпадают.

/// Фактическое количество строки (по умолчанию — как в смете).
int factQty(EstimateLine l) => l.factQtyMilli ?? l.qtyMilli;

/// Строка для расчёта по факту: материал заказчика в сумму не входит.
CalcLine factCalc(EstimateLine l) => CalcLine(
      kind: l.kind,
      qtyMilli: factQty(l),
      partPrice: l.byCustomer ? 0 : l.partPrice,
      servicePrice: l.servicePrice,
      isTaxi: l.isTaxi,
    );

/// Строка изменилась относительно сметы (кол-во или сверх сметы).
bool factChanged(EstimateLine l) => l.overEstimate || factQty(l) != l.qtyMilli;

class HandoverSummary {
  final Totals estimate; // по смете
  final Totals fact; // по факту
  final int paid;
  final int overSum; // сумма работ и деталей сверх сметы
  const HandoverSummary(this.estimate, this.fact, this.paid, this.overSum);

  int get diff => fact.total - estimate.total;
  int get remaining => fact.total - paid;
  bool get fullyPaid => fact.total > 0 && remaining <= 0;
  double get paidShare => fact.total <= 0 ? 0 : (paid / fact.total).clamp(0, 1).toDouble();

  static HandoverSummary of(Estimate e, List<EstimateLine> all, List<Payment> payments) {
    final opt = optionsOf(e);
    final est = Calc.totals(all.where((l) => !l.overEstimate).map(toCalc), opt);
    final fact = Calc.totals(all.map(factCalc), opt);
    var over = 0;
    for (final l in all.where((l) => l.overEstimate)) {
      if (Calc.isVisible(factCalc(l), opt)) over += Calc.line(factCalc(l), opt).sum;
    }
    return HandoverSummary(est, fact, payments.fold(0, (a, p) => a + p.amount), over);
  }
}

/// Гарантия строки в месяцах: своя или из профиля; у доп. расходов — нет.
int warrantyOf(EstimateLine l, int profileMonths) =>
    l.warrantyMonths ?? (l.kind == ItemKind.extra ? 0 : profileMonths);

/// Дата окончания гарантии.
DateTime warrantyUntil(DateTime from, int months) {
  final m = from.month - 1 + months;
  final y = from.year + m ~/ 12;
  final mm = m % 12 + 1;
  final lastDay = DateTime(y, mm + 1, 0).day;
  return DateTime(y, mm, from.day > lastDay ? lastDay : from.day);
}

/// Номер документа сдачи: 24-А (акт), 24-М (ведомость), 24-Г (гарантия), 24-Ф (фото).
String handoverNo(int estimateNo, String letter) => '$estimateNo-$letter';

// ---- JSON полей сметы

List<String> decodeLeftovers(String json) {
  if (json.trim().isEmpty) return [];
  try {
    return (jsonDecode(json) as List).map((x) => '$x').toList();
  } catch (_) {
    return [];
  }
}

String encodeLeftovers(List<String> items) => jsonEncode(items);

class HandedDoc {
  final String text;
  final bool on;
  const HandedDoc(this.text, this.on);
}

List<HandedDoc> decodeDocs(String json) {
  if (json.trim().isEmpty) return [];
  try {
    return [
      for (final x in jsonDecode(json) as List)
        HandedDoc('${(x as Map)['t'] ?? ''}', x['on'] != false),
    ];
  } catch (_) {
    return [];
  }
}

String encodeDocs(List<HandedDoc> items) => jsonEncode([for (final d in items) {'t': d.text, 'on': d.on}]);
