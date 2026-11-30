import 'package:flutter_test/flutter_test.dart';
import 'package:smeta_master/core/search/fuzzy_search.dart';
import 'package:smeta_master/core/utils/money.dart';
import 'package:smeta_master/domain/calc.dart';
import 'package:smeta_master/domain/enums.dart';

int s(num somoni) => (somoni * 100).round();
int q(num qty) => (qty * 1000).round();

CalcLine part(num qty, num partPrice, [num service = 0]) =>
    CalcLine(kind: ItemKind.part, qtyMilli: q(qty), partPrice: s(partPrice), servicePrice: s(service));
CalcLine work(num qty, num service) =>
    CalcLine(kind: ItemKind.work, qtyMilli: q(qty), partPrice: 0, servicePrice: s(service));
CalcLine extra(num qty, num price, {bool taxi = false}) =>
    CalcLine(kind: ItemKind.extra, qtyMilli: q(qty), partPrice: s(price), servicePrice: 0, isTaxi: taxi);

/// Смета № 24 из образца PDF.
final sample = [
  // Ванная
  part(14, 10, 15), // Труба ППР Ø20
  part(1, 120), // Фитинги
  part(3, 55, 20), // Шаровой кран
  part(1, 950, 120), // Смеситель для ванны
  part(1, 1850, 250), // Водонагреватель 80 л
  part(5, 85, 60), // Тёплый пол
  // Кухня
  part(1, 320, 100), // Смеситель для мойки
  part(1, 60, 40), // Сифон
  part(2, 25), // Гибкая подводка
  // Дополнительные расходы
  extra(2, 40, taxi: true), // Такси
  extra(1, 50), // Расходные материалы
];

void main() {
  group('Вид «Детали + услуги»', () {
    const opt = CalcOptions(docKind: DocKind.full, discount: 10000, advancePercent: 50);

    test('итоги совпадают с образцом', () {
      final t = Calc.totals(sample, opt);
      expect(t.materials, s(4080));
      expect(t.work, s(1080));
      expect(t.extras, s(130));
      expect(t.discount, s(100));
      expect(t.total, s(5190));
      expect(t.advance, s(2595));
      expect(t.remainder, s(2595));
    });

    test('сумма строки = кол-во × (деталь + услуга)', () {
      expect(Calc.line(sample[0], opt).sum, s(350));
      expect(Calc.line(sample[4], opt).sum, s(2100));
      expect(Calc.line(sample[5], opt).sum, s(725));
    });

    test('сумма строк по комнатам = итог до скидки', () {
      final sum = sample.fold<int>(0, (a, l) => a + Calc.line(l, opt).sum);
      final t = Calc.totals(sample, opt);
      expect(sum, t.materials + t.work + t.extras);
    });

    test('аванс округляется до целого сомони', () {
      // 41 555 × 30 % = 12 466,50 → 12 467; остаток 29 088
      final t = Calc.totals([part(1, 41555)], const CalcOptions(advancePercent: 30));
      expect(t.advance, s(12467));
      expect(t.remainder, s(29088));
      expect(t.advance % 100, 0);
    });

    test('у доп. расхода цена услуги не учитывается', () {
      const bad = CalcLine(kind: ItemKind.extra, qtyMilli: 1000, partPrice: 4000, servicePrice: 80000, isTaxi: true);
      final t = Calc.totals([bad], const CalcOptions(advancePercent: 0));
      expect(t.extras, s(40));
      expect(t.work, 0);
    });

    test('аванс 30 % и 0 %', () {
      final t30 = Calc.totals(sample, const CalcOptions(discount: 10000, advancePercent: 30));
      expect(t30.advance, s(1557));
      expect(t30.remainder, s(3633));
      final t0 = Calc.totals(sample, const CalcOptions(discount: 10000, advancePercent: 0));
      expect(t0.advance, 0);
      expect(t0.remainder, t0.total);
    });

    test('скидка не больше суммы', () {
      final t = Calc.totals([part(1, 100)], const CalcOptions(discount: 50000));
      expect(t.total, 0);
    });

    test('работа без детали входит в «Работа»', () {
      final t = Calc.totals([work(2, 30)], const CalcOptions(advancePercent: 0));
      expect(t.work, s(60));
      expect(t.materials, 0);
    });
  });

  group('Вид «Только детали»', () {
    const opt = CalcOptions(docKind: DocKind.partsOnly, discount: 10000, advancePercent: 50);

    test('цена услуги = 0, итого = материалы + доп., без аванса', () {
      final t = Calc.totals(sample, opt);
      expect(t.materials, s(4080));
      expect(t.work, 0);
      expect(t.extras, s(130));
      expect(t.total, s(4210));
      expect(t.advance, 0);
      expect(t.remainder, s(4210));
    });

    test('строка считается только по цене детали', () {
      expect(Calc.line(sample[0], opt).sum, s(140));
    });

    test('строки-работы не попадают в документ', () {
      expect(Calc.isVisible(work(1, 30), opt), isFalse);
      final t = Calc.totals([...sample, work(1, 300)], opt);
      expect(t.total, s(4210));
    });
  });

  group('Такси', () {
    test('выключено — такси не входит в документ', () {
      final t = Calc.totals(sample, const CalcOptions(discount: 10000, taxiSeparate: false));
      expect(t.extras, s(50));
      expect(t.total, s(5110));
    });
  });

  group('Деньги и количество', () {
    test('дробное количество', () {
      expect(Money.mul(s(85), q(4.5)), s(382.5));
      expect(Qty.parse('4,5'), 4500);
      expect(Qty.format(4500), '4,5');
    });
    test('округление от нуля, как ROUND в Excel', () {
      expect(Money.mul(333, 1500), 500); // 499,5 → 500
      expect(Money.mul(101, 500), 51); // 50,5 → 51
    });
    test('формат', () {
      expect(Money.format(s(1070)), '1 070');
      expect(Money.format(s(382.5)), '382,50');
      expect(Money.parse('1 234,5'), 123450);
    });
  });

  group('Поиск', () {
    final idx = FuzzySearch<String>([
      SearchEntry(value: 'kran', text: 'Шаровой кран 1/2″ Bugatti латунь'),
      SearchEntry(value: 'mixer', text: 'Смеситель для ванны Grohe'),
      SearchEntry(value: 'pipe', text: 'Труба ППР Ø20 PN20'),
    ]);
    test('«шароой крань» → Шаровой кран', () => expect(idx.search('шароой крань').first.value, 'kran'));
    test('часть слова', () => expect(idx.search('смес').first.value, 'mixer'));
    test('труба 20', () => expect(idx.search('труба 20').first.value, 'pipe'));
  });
}
