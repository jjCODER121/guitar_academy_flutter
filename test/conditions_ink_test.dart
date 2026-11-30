import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:smeta_master/core/l10n/strings.dart';
import 'package:smeta_master/domain/conditions.dart';
import 'package:smeta_master/services/ink_processing.dart';

void main() {
  const v = CondValues(priceDays: 7, warrantyMonths: 12, advancePercent: 50);

  group('Условия', () {
    test('по умолчанию — три пункта с подстановками', () {
      final items = Conditions.forEstimate(null, Conditions.parseTemplate('', S.forCode('ru').defaultConditions));
      expect(Conditions.printable(items, v), [
        'Цены действительны 7 дней',
        'Гарантия на работы: 12 месяцев',
        'Все суммы указаны в сомони',
      ]);
    });

    test('подстановка {аванс} и {срок_работ}', () {
      expect(Conditions.render('Аванс {аванс}% до начала работ', v), 'Аванс 50% до начала работ');
      expect(Conditions.render('Срок работ: {срок_работ}', v), isNull); // срок не указан — пункт скрыт
      expect(
        Conditions.render('Срок работ: {срок_работ}',
            const CondValues(priceDays: 7, warrantyMonths: 12, advancePercent: 50, workTerm: '3 дня')),
        'Срок работ: 3 дня',
      );
    });

    test('выключенный пункт и своё условие сметы; шаблон не меняется', () {
      final template = ['Пункт А', 'Пункт Б'];
      final items = Conditions.forEstimate(null, template);
      final edited = [items[0].copyWith(on: false), items[1], const CondItem('Своё', own: true)];
      final json = Conditions.encodeEstimate(edited);
      final back = Conditions.forEstimate(json, template);
      expect(Conditions.printable(back, v), ['Пункт Б', 'Своё']);
      expect(back.last.own, isTrue);
      expect(template, ['Пункт А', 'Пункт Б']);
    });

    test('шаблон: сохранение и порядок', () {
      final json = Conditions.encodeTemplate(['В', 'А', 'Б']);
      expect(Conditions.parseTemplate(json, const []), ['В', 'А', 'Б']);
    });
  });

  group('Подпись с фото', () {
    test('светлый фон → прозрачный, чернила → тёмно-синий, обрезка по границам', () async {
      // «Фото»: серо-белая бумага 400×200 с тёмной линией посередине.
      final photo = img.Image(width: 400, height: 200);
      img.fill(photo, color: img.ColorRgb8(235, 233, 228));
      img.drawLine(photo, x1: 100, y1: 100, x2: 300, y2: 110, color: img.ColorRgb8(30, 30, 40), thickness: 6);
      final out = img.decodePng(await processInk(img.encodePng(photo), InkColor.navy))!;

      expect(out.numChannels, 4);
      expect(out.width, lessThan(260)); // обрезано по подписи (+ поля)
      expect(out.height, lessThan(50));
      expect(out.getPixel(0, 0).a, 0); // угол прозрачный
      final mid = out.getPixel(out.width ~/ 2, out.height ~/ 2);
      expect(mid.a, greaterThan(200));
      expect([mid.r, mid.g, mid.b], [0x13, 0x29, 0x4B]);
    });
  });
}
