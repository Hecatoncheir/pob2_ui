import '../domain/build_report.dart';

typedef McpMetric = ({String label, num? before, num value});

class McpActivityResult {
  const McpActivityResult({
    required this.build,
    this.message,
    this.metrics = const [],
    this.variants = const [],
  });

  final String? build, message;
  final List<McpMetric> metrics;
  final List<String> variants;

  static McpActivityResult? fromResult(
    JsonMap result,
    String? build, {
    JsonMap? editedReport,
  }) {
    final comparison = jsonMap(result['comparison']);
    final before = _statValues(comparison['before'] ?? result['before']);
    final after = _statValues(comparison['after'] ?? result['after']);
    final variants = _supportResults(jsonRows(result['entries']));
    final report = result['report'] ?? result['calculation'] ?? editedReport;
    final metrics = after.isEmpty
        ? _statValues(report ?? result)
        : _withBaseline(after, before);
    final message = _calculationMessage(
      jsonMap(comparison['after'] ?? result['after'] ?? report)['status'],
    );
    if (metrics.isEmpty && variants.isEmpty && message == null) return null;
    return McpActivityResult(
      build: build,
      message: message,
      metrics: metrics,
      variants: variants,
    );
  }
}

String? _calculationMessage(Object? status) => switch (status) {
  'partial' => 'Расчёт выполнен частично.',
  'unsupported' => 'Расчёт недоступен для этой сборки.',
  _ => null,
};

const _stats = {
  'DPS': ['TotalDPS', 'CombinedDPS', 'dps'],
  'Полный DPS': ['FullDPS'],
  'Здоровье': ['Life', 'life'],
  'Энергощит': ['EnergyShield', 'energy_shield'],
  'Мана': ['Mana', 'mana'],
};

List<McpMetric> _statValues(Object? value) {
  if (value is num) return [(label: 'DPS', before: null, value: value)];
  final result = jsonMap(value);
  final values = jsonMap(result['stats'] ?? result);
  return [
    for (final entry in _stats.entries)
      if (entry.value.map((key) => values[key]).whereType<num>().firstOrNull
          case final number?)
        (label: entry.key, before: null, value: number),
  ];
}

List<McpMetric> _withBaseline(List<McpMetric> after, List<McpMetric> before) {
  final previous = {for (final metric in before) metric.label: metric.value};
  return [
    for (final metric in after)
      (
        label: metric.label,
        before: previous[metric.label],
        value: metric.value,
      ),
  ];
}

List<String> _supportResults(List<JsonMap> entries) => [
  for (final entry in entries.take(8))
    if (entry case {'supportId': final String id, 'after': final num dps})
      '$id · DPS ${formatMcpMetric(dps)}',
];

String formatMcpMetric(num value) =>
    value.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
