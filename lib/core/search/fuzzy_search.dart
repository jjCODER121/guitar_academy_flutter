import 'dart:math' as math;

/// Нормализация текста для поиска: нижний регистр, ё→е, таджикские
/// буквы → ближайшие русские (ғ→г, қ→к, ҳ→х, ҷ→ч, ӣ→и, ӯ→у),
/// мусор → пробел. Дробь "1/2" сохраняется целиком.
String normalizeForSearch(String input) {
  final lower = input.toLowerCase();
  final buf = StringBuffer();
  for (final rune in lower.runes) {
    final ch = String.fromCharCode(rune);
    final mapped = _charMap[ch];
    if (mapped != null) {
      buf.write(mapped);
    } else if (_isWordChar(rune) || ch == '/') {
      buf.write(ch);
    } else {
      buf.write(' ');
    }
  }
  return buf
      .toString()
      // точка остаётся только внутри чисел: "1.5"
      .replaceAll(RegExp(r'(?<!\d)\.|\.(?!\d)'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

const _charMap = <String, String>{
  'ё': 'е',
  'й': 'и',
  'ъ': 'ь',
  'ғ': 'г',
  'қ': 'к',
  'ҳ': 'х',
  'ҷ': 'ч',
  'ӣ': 'и',
  'ӯ': 'у',
  '×': 'x',
  ',': '.',
};

bool _isWordChar(int r) =>
    (r >= 0x30 && r <= 0x39) || // 0-9
    (r >= 0x61 && r <= 0x7A) || // a-z
    (r >= 0x430 && r <= 0x44F) || // а-я
    r == 0x2E; // точка (1.5)

/// Если мастер забыл переключить раскладку: "cvtcbntkm" → "смеситель".
String switchLayoutEnToRu(String s) {
  const en = "qwertyuiop[]asdfghjkl;'zxcvbnm,.`";
  const ru = 'йцукенгшщзхъфывапролджэячсмитьбюё';
  final buf = StringBuffer();
  for (final ch in s.toLowerCase().split('')) {
    final i = en.indexOf(ch);
    buf.write(i >= 0 ? ru[i] : ch);
  }
  return buf.toString();
}

List<String> _tokens(String normalized) =>
    normalized.split(' ').where((t) => t.isNotEmpty).toList(growable: false);

/// Элемент индекса поиска.
class SearchEntry<T> {
  final T value;
  final List<String> tokens;
  final String normalized;
  final int popularity;

  SearchEntry({required this.value, required String text, this.popularity = 0})
      : normalized = normalizeForSearch(text),
        tokens = _tokens(normalizeForSearch(text));
}

class SearchHit<T> {
  final T value;
  final double score;
  const SearchHit(this.value, this.score);
}

/// Поиск по части слова и с опечатками.
/// Каждое слово запроса должно найтись в записи (точно, как начало слова,
/// как подстрока или с 1–2 опечатками в зависимости от длины).
class FuzzySearch<T> {
  final List<SearchEntry<T>> entries;
  FuzzySearch(this.entries);

  List<SearchHit<T>> search(String query, {int limit = 50}) {
    final q1 = _tokens(normalizeForSearch(query));
    if (q1.isEmpty) {
      final sorted = [...entries]..sort((a, b) => b.popularity.compareTo(a.popularity));
      return sorted.take(limit).map((e) => SearchHit(e.value, 0)).toList();
    }
    final hasLatinOnly = RegExp(r'^[a-z\s\[\];,.`]+$').hasMatch(query.toLowerCase().trim());
    final q2 = hasLatinOnly ? _tokens(normalizeForSearch(switchLayoutEnToRu(query))) : null;

    final hits = <SearchHit<T>>[];
    for (final e in entries) {
      var s = _scoreEntry(q1, e);
      if (q2 != null) s = math.max(s, _scoreEntry(q2, e) * 0.95);
      if (s > 0) {
        s += math.log(e.popularity + 1) * 0.4;
        hits.add(SearchHit(e.value, s));
      }
    }
    hits.sort((a, b) => b.score.compareTo(a.score));
    return hits.length > limit ? hits.sublist(0, limit) : hits;
  }

  static double _scoreEntry<T>(List<String> query, SearchEntry<T> e) {
    var total = 0.0;
    for (var qi = 0; qi < query.length; qi++) {
      final qt = query[qi];
      var best = 0.0;
      for (var ti = 0; ti < e.tokens.length; ti++) {
        final s = _tokenScore(qt, e.tokens[ti]);
        // Совпадение с первым словом названия ценнее.
        final w = ti == 0 ? 1.25 : 1.0;
        if (s * w > best) best = s * w;
        if (best >= 4) break;
      }
      if (best == 0) return 0; // каждое слово запроса обязательно
      total += best;
    }
    return total;
  }

  static double _tokenScore(String q, String t) {
    if (t == q) return 4;
    if (t.startsWith(q)) return 3 + q.length / (t.length * 2);
    if (q.length >= 3 && t.contains(q)) return 2;
    final allowed = q.length <= 3 ? 0 : (q.length <= 6 ? 1 : 2);
    if (allowed == 0) return 0;
    // Опечатка в начале слова: сравниваем с префиксами близкой длины.
    var bestDist = allowed + 1;
    for (var len = q.length - 1; len <= q.length + 1; len++) {
      if (len <= 0 || len > t.length) continue;
      final d = damerauLevenshtein(q, t.substring(0, len), maxDistance: allowed);
      if (d < bestDist) bestDist = d;
    }
    if (bestDist <= allowed) return 1.8 - bestDist * 0.3;
    return 0;
  }
}

/// Расстояние Дамерау–Левенштейна (OSA) с ранним выходом.
int damerauLevenshtein(String a, String b, {int maxDistance = 1 << 30}) {
  if ((a.length - b.length).abs() > maxDistance) return maxDistance + 1;
  final n = a.length, m = b.length;
  if (n == 0) return m;
  if (m == 0) return n;
  var prevPrev = List<int>.filled(m + 1, 0);
  var prev = List<int>.generate(m + 1, (j) => j);
  var cur = List<int>.filled(m + 1, 0);
  for (var i = 1; i <= n; i++) {
    cur[0] = i;
    var rowMin = cur[0];
    for (var j = 1; j <= m; j++) {
      final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
      var v = math.min(math.min(prev[j] + 1, cur[j - 1] + 1), prev[j - 1] + cost);
      if (i > 1 &&
          j > 1 &&
          a.codeUnitAt(i - 1) == b.codeUnitAt(j - 2) &&
          a.codeUnitAt(i - 2) == b.codeUnitAt(j - 1)) {
        v = math.min(v, prevPrev[j - 2] + 1);
      }
      cur[j] = v;
      if (v < rowMin) rowMin = v;
    }
    if (rowMin > maxDistance) return maxDistance + 1;
    final tmp = prevPrev;
    prevPrev = prev;
    prev = cur;
    cur = tmp;
  }
  return prev[m];
}
