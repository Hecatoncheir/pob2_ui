import 'build_report.dart';

typedef TradeChoice = ({String id, String label});

class TradeStat {
  TradeStat.fromJson(JsonMap json)
    : id = json['id'] as String,
      label = json['label'] as String,
      english = json['en'] as String? ?? '',
      type = json['type'] as String,
      numeric = json['numeric'] == true,
      options = List.unmodifiable(
        jsonRows(json['options'])
            .map((row) => (id: '${row['id']}', label: row['text'] as String)),
      );
  final String id, label, type, english;
  final bool numeric;
  final List<TradeChoice> options;
}

class TradeCatalog {
  TradeCatalog.fromJson(JsonMap json)
    : stats = List.unmodifiable(
        jsonRows(json['stats']).map(TradeStat.fromJson),
      ),
      itemFilters = List.unmodifiable(jsonRows(json['itemFilters'])),
      unmatched = List.unmodifiable(jsonStrings(json['unmatched'])),
      bases = List.unmodifiable(jsonStrings(json['bases'])),
      currencies = List.unmodifiable(
        jsonRows(json['currencies']).map(
          (row) => (id: row['id'] as String, label: row['label'] as String),
        ),
      ) {
    if (json['source'] != 'ggg-native')
      throw const FormatException('Ожидался торговый каталог');
  }
  final List<TradeStat> stats;
  final List<JsonMap> itemFilters;
  final List<String> bases, unmatched;

  List<TradeFilterDraft> fromItem() {
    final byId = {for (final stat in stats) stat.id: stat};
    return [
      for (final entry in itemFilters)
        if (byId[entry['id']] case final stat?)
          TradeFilterDraft(
            stat,
            min: entry['min']?.toString() ?? '',
            original: entry['text'] as String?,
          ),
    ];
  }

  final List<TradeChoice> currencies;
}

class TradeFilterDraft {
  const TradeFilterDraft(
    this.stat, {
    this.min = '',
    this.max = '',
    this.option,
    this.original,
    this.enabled = true,
  });
  final TradeStat stat;
  final String min, max;
  final String? option, original;
  final bool enabled;

  TradeFilterDraft copyWith({
    String? min,
    String? max,
    String? option,
    bool? enabled,
  }) => TradeFilterDraft(
    stat,
    min: min ?? this.min,
    max: max ?? this.max,
    option: option ?? this.option,
    enabled: enabled ?? this.enabled,
    original: original,
  );

  JsonMap toJson() => {
    'id': stat.id,
    if (min.trim().isNotEmpty) 'min': _number(min),
    if (max.trim().isNotEmpty) 'max': _number(max),
    if (option != null) 'option': option,
  };

  static num _number(String text) {
    final value = num.tryParse(text.trim().replaceAll(',', '.'));
    if (value == null || !value.isFinite)
      throw const FormatException('Введите корректное число');
    return value;
  }
}
