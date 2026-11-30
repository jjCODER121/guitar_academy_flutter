/// Все денежные значения в приложении — целые дирамы (1 сомони = 100 дирам).
/// Количество — целые тысячные доли (qtyMilli: 1500 = 1,5 м).
/// Никаких double в расчётах: только при выводе на экран и в Excel.
class Money {
  Money._();

  /// Сумма строки: цена × количество, с банковским округлением до дирама.
  static int lineTotal(int priceDirams, int qtyMilli) {
    final raw = priceDirams * qtyMilli; // дирамы × 1000
    return _divRoundHalfEven(raw, 1000);
  }

  /// Процент в базисных пунктах (1250 = 12,50 %) от суммы.
  static int percentOf(int dirams, int basisPoints) {
    return _divRoundHalfEven(dirams * basisPoints, 10000);
  }

  static int _divRoundHalfEven(int value, int divisor) {
    final negative = value < 0;
    final v = value.abs();
    var q = v ~/ divisor;
    final r = v % divisor;
    final twice = r * 2;
    if (twice > divisor || (twice == divisor && q.isOdd)) q += 1;
    return negative ? -q : q;
  }

  /// 123456 → "1 234,56"
  static String format(int dirams, {bool withFraction = true}) {
    final negative = dirams < 0;
    final abs = dirams.abs();
    final whole = abs ~/ 100;
    final frac = abs % 100;
    final wholeStr = _groupThousands(whole.toString());
    final body = withFraction ? '$wholeStr,${frac.toString().padLeft(2, '0')}' : wholeStr;
    return negative ? '−$body' : body;
  }

  /// "1 234,56 смн"
  static String formatWithSymbol(int dirams, String symbol) => '${format(dirams)} $symbol';

  static String _groupThousands(String digits) {
    final buf = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final fromEnd = digits.length - i;
      buf.write(digits[i]);
      if (fromEnd > 1 && fromEnd % 3 == 1) buf.write(' ');
    }
    return buf.toString();
  }

  /// Разбор пользовательского ввода: "1 234,5" / "1234.50" / "12" → дирамы.
  /// Возвращает null, если ввод некорректен.
  static int? parse(String input) {
    final cleaned = input.replaceAll(RegExp(r'[\s ]'), '').replaceAll(',', '.');
    if (cleaned.isEmpty) return null;
    final m = RegExp(r'^(-?)(\d*)(?:\.(\d{0,2})\d*)?$').firstMatch(cleaned);
    if (m == null) return null;
    final sign = m.group(1) == '-' ? -1 : 1;
    final whole = int.tryParse(m.group(2)!.isEmpty ? '0' : m.group(2)!) ?? 0;
    final fracStr = (m.group(3) ?? '').padRight(2, '0');
    final frac = int.parse(fracStr.isEmpty ? '0' : fracStr);
    return sign * (whole * 100 + frac);
  }

  /// Для полей ввода: 150050 → "1500,5", 150000 → "1500"
  static String toInput(int dirams) {
    final whole = dirams ~/ 100;
    final frac = (dirams % 100).abs();
    if (frac == 0) return '$whole';
    final f = frac % 10 == 0 ? '${frac ~/ 10}' : frac.toString().padLeft(2, '0');
    return '$whole,$f';
  }

  /// Для Excel: дирамы → сомони (double только на выходе).
  static double toMajor(int dirams) => dirams / 100.0;
}

/// Количество в тысячных долях.
class Qty {
  Qty._();

  static const one = 1000;

  static String format(int qtyMilli) {
    final whole = qtyMilli ~/ 1000;
    final frac = (qtyMilli % 1000).abs();
    if (frac == 0) return '$whole';
    var f = frac.toString().padLeft(3, '0');
    while (f.endsWith('0')) {
      f = f.substring(0, f.length - 1);
    }
    return '$whole,$f';
  }

  static int? parse(String input) {
    final cleaned = input.replaceAll(RegExp(r'\s'), '').replaceAll(',', '.');
    if (cleaned.isEmpty) return null;
    final m = RegExp(r'^(\d*)(?:\.(\d{0,3})\d*)?$').firstMatch(cleaned);
    if (m == null) return null;
    final whole = int.tryParse(m.group(1)!.isEmpty ? '0' : m.group(1)!) ?? 0;
    final fracStr = (m.group(2) ?? '').padRight(3, '0');
    return whole * 1000 + int.parse(fracStr.isEmpty ? '0' : fracStr);
  }

  static double toDouble(int qtyMilli) => qtyMilli / 1000.0;
}
