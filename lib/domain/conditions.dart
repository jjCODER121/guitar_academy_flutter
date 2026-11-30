import 'dart:convert';

/// Пункт условий сметы.
class CondItem {
  final String text;
  final bool on;

  /// true — своё условие только для этой сметы (не из шаблона).
  final bool own;
  const CondItem(this.text, {this.on = true, this.own = false});

  CondItem copyWith({String? text, bool? on}) => CondItem(text ?? this.text, on: on ?? this.on, own: own);

  Map<String, Object> toJson() => {'t': text, 'on': on, 'own': own};
  static CondItem fromJson(Map<String, dynamic> j) =>
      CondItem(j['t'] as String? ?? '', on: j['on'] as bool? ?? true, own: j['own'] as bool? ?? false);
}

/// Значения подстановок в тексте условий.
class CondValues {
  final int priceDays;
  final int warrantyMonths;
  final int advancePercent;
  final String workTerm;
  const CondValues({required this.priceDays, required this.warrantyMonths, required this.advancePercent, this.workTerm = ''});
}

class Conditions {
  Conditions._();

  /// Доступные подстановки (для подсказок в редакторе).
  static const placeholders = ['{срок_цен}', '{гарантия}', '{аванс}', '{срок_работ}'];

  /// Шаблон профиля: JSON-список строк; пусто → [defaults].
  static List<String> parseTemplate(String json, List<String> defaults) {
    if (json.trim().isEmpty) return defaults;
    try {
      return (jsonDecode(json) as List).map((e) => e.toString()).toList();
    } catch (_) {
      return defaults;
    }
  }

  static String encodeTemplate(List<String> items) => jsonEncode(items);

  /// Условия сметы: свой список, если мастер что-то менял, иначе шаблон (всё включено).
  static List<CondItem> forEstimate(String? estimateJson, List<String> template) {
    if (estimateJson != null && estimateJson.trim().isNotEmpty) {
      try {
        return (jsonDecode(estimateJson) as List).map((e) => CondItem.fromJson(e as Map<String, dynamic>)).toList();
      } catch (_) {}
    }
    return [for (final t in template) CondItem(t)];
  }

  static String encodeEstimate(List<CondItem> items) => jsonEncode([for (final i in items) i.toJson()]);

  /// Текст с подставленными значениями. null — пункт не печатается
  /// (например, «{срок_работ}», а срок в смете не указан).
  static String? render(String text, CondValues v) {
    if (text.contains('{срок_работ}') && v.workTerm.trim().isEmpty) return null;
    final out = text
        .replaceAll('{срок_цен}', '${v.priceDays}')
        .replaceAll('{гарантия}', '${v.warrantyMonths}')
        .replaceAll('{аванс}', '${v.advancePercent}')
        .replaceAll('{срок_работ}', v.workTerm.trim())
        .trim();
    return out.isEmpty ? null : out;
  }

  /// Включённые пункты, готовые для документа.
  static List<String> printable(List<CondItem> items, CondValues v) =>
      items.where((i) => i.on).map((i) => render(i.text, v)).whereType<String>().toList();
}
