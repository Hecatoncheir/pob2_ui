import 'build_report.dart';

class ItemComparison {
  ItemComparison({
    required this.revision,
    required List<ItemComparisonRow> rows,
  }) : reason = null,
       warnings = const [],
       rows = List.unmodifiable(rows);

  ItemComparison.fromJson(JsonMap json)
    : revision = json['revision'] as int,
      reason = json['reason'] as String?,
      warnings = List.unmodifiable(jsonStrings(json['warnings'])),
      rows = List.unmodifiable(
        jsonRows(json['rows']).map(ItemComparisonRow.fromJson),
      );
  final int revision;
  final String? reason;
  final List<String> warnings;
  final List<ItemComparisonRow> rows;
}

class ItemComparisonRow {
  const ItemComparisonRow({
    required this.id,
    required this.label,
    this.actor = 'player',
    this.before,
    this.after,
    this.change,
    this.beforeValue,
    this.afterValue,
  });

  ItemComparisonRow.fromJson(JsonMap json)
    : id = json['id'] as String,
      label = resistanceLabels[json['id']] ?? json['label'] as String,
      actor = json['actor'] as String? ?? 'player',
      beforeValue = json['beforeValue'] as num?,
      afterValue = json['afterValue'] as num?,
      before = _value(json, 'beforeText'),
      after = _value(json, 'afterText'),
      change = _value(json, 'changeText');

  static String? _value(JsonMap json, String key) {
    final text = json[key] as String?;
    if (text == null || !resistanceLabels.containsKey(json['id'])) return text;
    return text.contains('%') ? text : '$text%';
  }

  final String id, label, actor;
  final String? before, after, change;
  final num? beforeValue, afterValue;

  double? get relativeChange {
    final a = beforeValue, b = afterValue;
    if (a == null || b == null || a == 0 || a == b) return null;
    return (b - a) / a.abs();
  }
}
