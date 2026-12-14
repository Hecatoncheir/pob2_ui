import 'dart:typed_data';

import 'build_report.dart';
import 'original_tree_scene.dart';

typedef NodePowerOptions = ({String stat, int? distance, String allocation});
typedef NodePowerUpdate = ({double? progress, NodePowerReport? report});
typedef NodePowerState = ({
  List<JsonMap> metrics,
  NodePowerOptions options,
  double? progress,
  NodePowerReport? report,
  String? error,
  bool stale,
});

class NodePowerReport {
  NodePowerReport({
    required List<JsonMap> entries,
    required this.scene,
    required this.images,
  }) : entries = List.unmodifiable(entries);
  NodePowerReport.fromJson(JsonMap json, Map<String, Uint8List> images)
    : entries = List.unmodifiable(jsonRows(json['entries'])),
      scene = json['scene'] == null
          ? null
          : OriginalTreeScene.fromJson(jsonMap(json['scene'])),
      images = Map.unmodifiable(images);
  final List<JsonMap> entries;
  final OriginalTreeScene? scene;
  final Map<String, Uint8List> images;

  late final Map<int, double> heat = _heat(entries);
  late final List<JsonMap> byTotal = _sorted(entries, true);
  late final List<JsonMap> perPoint = _sorted(entries, false);

  NodePowerReport filtered(Set<int> allocated, String allocation) =>
      NodePowerReport(
        entries: entries
            .where(
              (entry) => switch (allocation) {
                'unallocated' => !allocated.contains(entry['id']),
                'allocated' => allocated.contains(entry['id']),
                _ => true,
              },
            )
            .toList(),
        scene: scene,
        images: images,
      );
}

double _perPoint(JsonMap row) {
  final value = row['pathPower'];
  return value is num && value.isFinite ? value.toDouble() : 0;
}

int _cost(JsonMap row) => row['pathDist'] as int? ?? 0;
double pathTotal(JsonMap row) =>
    _perPoint(row) * (_cost(row) > 0 ? _cost(row) : 1);

List<JsonMap> _sorted(List<JsonMap> entries, bool total) {
  final score = total ? pathTotal : _perPoint;
  int compare(JsonMap a, JsonMap b) {
    final byScore = score(b).compareTo(score(a));
    if (byScore != 0) return byScore;
    final cost = _cost(a).compareTo(_cost(b));
    if (cost != 0) return cost;
    return (a['id'] as int).compareTo(b['id'] as int);
  }

  return List.unmodifiable(entries.toList()..sort(compare));
}

Map<int, double> _heat(List<JsonMap> entries) {
  final values = <int, double>{};
  double peak = 0;
  for (final entry in entries) {
    final score = _perPoint(entry);
    if (score == 0) continue;
    values[entry['id'] as int] = score;
    if (score.abs() > peak) peak = score.abs();
  }
  return Map.unmodifiable(
    values.map((id, score) => MapEntry(id, score / peak)),
  );
}

String nodePowerLabel(JsonMap metric) {
  final id = '${metric['id']}';
  final label = statLabel(id);
  if (label != id) return label;
  return switch (id) {
    'OffenceDefence' => 'Урон / защита',
    'CombinedDPS' => 'Суммарный DPS',
    'TotalAttr' => 'Все характеристики',
    'TotalEHP' => 'Эффективное здоровье',
    'EffectiveMovementSpeedMod' => 'Скорость передвижения',
    _ => '${metric['label']}',
  };
}
