/// Деньги — только целые дирамы (1 сомони = 100 дирам).
/// Количество — целые тысячные (4,5 м² = 4500): десятичное и без ошибок double.
///
/// Округление везде «от нуля» (как ROUND в Excel), поэтому суммы
/// на экране, в PDF и в Excel совпадают до дирама.
class Money {
  Money._();

  /// Сумма = цена × количество, округлённая до дирама.
  static int mul(int priceDirams, int qtyMilli) => _divRound(priceDirams * qtyMilli, 1000);

  /// Процент от суммы: [percent] — целые проценты (50 = 50 %).
  static int percent(int dirams, int percent) => _divRound(dirams * percent, 100);

  /// Процент, округлённый до целых сомони (результат — в дирамах).
  static int percentWhole(int dirams, int percent) => _divRound(dirams * percent, 100 * 100) * 100;

  static int _divRound(int value, int divisor) {
    final neg = value < 0;
    final v = value.abs();
    var q = v ~/ divisor;
    if ((v % divisor) * 2 >= divisor) q += 1;
    return neg ? -q : q;
  }

  /// 107000 → "1 070"; 107050 → "1 070,50". Неразрывный пробел между тысячами.
  static String format(int dirams) {
    final neg = dirams < 0;
    final abs = dirams.abs();
    final whole = _group((abs ~/ 100).toString());
    final frac = abs % 100;
    final body = frac == 0 ? whole : '$whole,${frac.toString().padLeft(2, '0')}';
    return neg ? '−$body' : body;
  }

  static String _group(String d) {
    final b = StringBuffer();
    for (var i = 0; i < d.length; i++) {
      b.write(d[i]);
      final rest = d.length - i - 1;
      if (rest > 0 && rest % 3 == 0) b.write(' ');
    }
    return b.toString();
  }

  /// "1 234,5" / "1234.50" / "12" → дирамы; null, если ввод некорректен.
  static int? parse(String input) {
    final s = input.replaceAll(RegExp(r'[\s ]'), '').replaceAll(',', '.');
    if (s.isEmpty) return 0;
    final m = RegExp(r'^(\d*)(?:\.(\d{0,2}))?$').firstMatch(s);
    if (m == null) return null;
    final whole = int.tryParse(m.group(1)!.isEmpty ? '0' : m.group(1)!) ?? 0;
    final frac = int.parse((m.group(2) ?? '').padRight(2, '0'));
    return whole * 100 + frac;
  }

  /// Для полей ввода: 150050 → "1500,5", 150000 → "1500".
  static String toInput(int dirams) {
    final whole = dirams ~/ 100;
    final frac = dirams % 100;
    if (frac == 0) return '$whole';
    return frac % 10 == 0 ? '$whole,${frac ~/ 10}' : '$whole,${frac.toString().padLeft(2, '0')}';
  }

  static double toMajor(int dirams) => dirams / 100.0;
}

class Qty {
  Qty._();
  static const one = 1000;

  static String format(int milli) {
    final whole = milli ~/ 1000;
    final frac = milli % 1000;
    if (frac == 0) return '$whole';
    var f = frac.toString().padLeft(3, '0');
    while (f.endsWith('0')) {
      f = f.substring(0, f.length - 1);
    }
    return '$whole,$f';
  }

  static int? parse(String input) {
    final s = input.replaceAll(RegExp(r'\s'), '').replaceAll(',', '.');
    if (s.isEmpty) return null;
    final m = RegExp(r'^(\d*)(?:\.(\d{0,3}))?$').firstMatch(s);
    if (m == null) return null;
    final whole = int.tryParse(m.group(1)!.isEmpty ? '0' : m.group(1)!) ?? 0;
    return whole * 1000 + int.parse((m.group(2) ?? '').padRight(3, '0'));
  }

  static double toDouble(int milli) => milli / 1000.0;
}

String formatDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';

String formatDateTime(DateTime d) =>
    '${formatDate(d)} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
