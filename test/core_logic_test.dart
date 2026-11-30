import 'package:flutter_test/flutter_test.dart';
import 'package:smeta_master/core/search/fuzzy_search.dart';
import 'package:smeta_master/core/utils/money.dart';
import 'package:smeta_master/domain/enums.dart';
import 'package:smeta_master/domain/estimate_totals.dart';

void main() {
  group('Money (дирамы)', () {
    test('parse', () {
      expect(Money.parse('12'), 1200);
      expect(Money.parse('12,5'), 1250);
      expect(Money.parse('1 234.56'), 123456);
      expect(Money.parse('0,07'), 7);
      expect(Money.parse('abc'), isNull);
    });
    test('format', () {
      expect(Money.format(123456), '1 234,56');
      expect(Money.format(5), '0,05');
      expect(Money.toInput(150050), '1500,5');
    });
    test('lineTotal: цена × дробное количество с округлением', () {
      expect(Money.lineTotal(700, 2500), 1750); // 7 смн × 2,5 м
      expect(Money.lineTotal(333, 1500), 500); // 499,5 → 500 (банковское к чётному)
      expect(Money.lineTotal(100, 1005), 100); // 100,5 → 100
    });
  });

  group('Qty', () {
    test('parse/format', () {
      expect(Qty.parse('2,5'), 2500);
      expect(Qty.parse('3'), 3000);
      expect(Qty.format(2500), '2,5');
      expect(Qty.format(1000), '1');
    });
  });

  group('Итоги сметы', () {
    const lines = [
      TotalsLine(ItemKind.material, 18000, 1000), // смеситель 180
      TotalsLine(ItemKind.material, 700, 10000), // труба 7 × 10 м
      TotalsLine(ItemKind.work, 8000, 1000), // установка 80
      TotalsLine(ItemKind.expense, 5000, 1000), // такси 50
    ];
    test('без скидки, с авансом', () {
      final t = EstimateTotals.calculate(lines: lines, discountMode: DiscountMode.none, discountValue: 0, advanceDirams: 10000);
      expect(t.materials, 25000);
      expect(t.works, 8000);
      expect(t.expenses, 5000);
      expect(t.total, 38000);
      expect(t.toPay, 28000);
    });
    test('скидка 10 %', () {
      final t = EstimateTotals.calculate(lines: lines, discountMode: DiscountMode.percent, discountValue: 1000, advanceDirams: 0);
      expect(t.discount, 3800);
      expect(t.total, 34200);
    });
    test('скидка суммой не больше итога', () {
      final t = EstimateTotals.calculate(lines: lines, discountMode: DiscountMode.amount, discountValue: 999999, advanceDirams: 0);
      expect(t.total, 0);
    });
  });

  group('Поиск с опечатками', () {
    final idx = FuzzySearch<String>([
      SearchEntry(value: 'mixer', text: 'Смеситель для кухни Frap 1/2"'),
      SearchEntry(value: 'pipe20', text: 'Труба ППР PN20 20 мм'),
      SearchEntry(value: 'toilet', text: 'Унитаз-компакт Santek'),
      SearchEntry(value: 'valve', text: 'Кран шаровой Valtec 1/2"'),
    ]);
    String? top(String q) {
      final r = idx.search(q);
      return r.isEmpty ? null : r.first.value;
    }

    test('часть слова', () => expect(top('смес'), 'mixer'));
    test('опечатка', () => expect(top('смиситель'), 'mixer'));
    test('перестановка букв', () => expect(top('унитза'), 'toilet'));
    test('несколько слов', () => expect(top('труба 20'), 'pipe20'));
    test('не та раскладка', () => expect(top('rhfy'), 'valve')); // «кран»
    test('таджикские буквы нормализуются', () => expect(normalizeForSearch('Қубур ҳаммом'), 'кубур хаммом'));
    test('мусор не находится', () => expect(top('холодильник'), isNull));
  });
}
