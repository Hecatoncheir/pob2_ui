import 'dart:math' as math;

import 'build_charts.dart';
import 'build_report.dart';

typedef EffectSpan = ({double start, double end, double chance});
typedef ResourcePoint = ({double at, double value});

enum CombatResource {
  mana('Мана', 1),
  life('Здоровье', 3),
  shield('Энергощит', 4),
  power('Энергия', 1, 0),
  frenzy('Ярость', 2, 1),
  endurance('Выносливость', 3, 2);

  const CombatResource(this.label, this.color, [this.charge]);
  final String label;
  final int color;
  final int? charge;

  double? read(JsonMap event) {
    final index = charge;
    if (index == null) return (event[name] as num?)?.toDouble();
    final list = event['charges'];
    if (list is! List || list.length <= index) return null;
    return (list[index] as num?)?.toDouble();
  }
}

enum CombatCondition {
  freeze('Заморозка', 1),
  ignite('Поджог', 3),
  shock('Шок', 0),
  electrocute('Электризация', 4);

  const CombatCondition(this.label, this.color);
  final String label;
  final int color;
}

class CombatTimeline {
  CombatTimeline(JsonMap log)
    : events = jsonRows(log['events']),
      damage = (log['damage'] as List? ?? const []).whereType<num>().toList() {
    breakdown = _breakdown(log['damageByType']);
    final duration = log['seconds'] as num?;
    seconds = duration != null && duration.ceil() == damage.length
        ? duration.toDouble()
        : damage.length.toDouble();
    for (final e in events) {
      final i = bin(e['at'] as num);
      final kind = e['kind'] as String? ?? 'use';
      (counts[i] ??= {}).update(kind, (n) => n + 1, ifAbsent: () => 1);
    }
    for (final resource in CombatResource.values) {
      final points = _points(resource);
      if (points.isNotEmpty) resources[resource] = points;
    }
    for (final row in jsonRows(log['effects'])) {
      _effect(row);
    }
  }

  final counts = <int, Map<String, int>>{};
  final List<JsonMap> events;
  final List<num> damage;
  late final List<List<DamageShare>> breakdown;
  late final List<DamageShare> totalByType = _totalByType();
  final resources = <CombatResource, List<ResourcePoint>>{};
  final effects = <CombatCondition, List<EffectSpan>>{};
  late final double seconds;
  late final num peak = damage.fold<num>(0, math.max);
  late final bool probabilistic = effects.values
      .expand((e) => e)
      .any((e) => e.chance < 1);

  List<List<DamageShare>> _breakdown(dynamic value) {
    final rows = value is List ? value : const [];
    return [
      for (final (i, n) in damage.indexed)
        _split(n, i < rows.length ? jsonMap(rows[i]) : const {}),
    ];
  }

  List<DamageShare> _split(num total, JsonMap row) {
    if (total <= 0) return const [];
    final amounts = {
      for (final key in BuildCharts.elements.keys)
        if (row[key] case final num n when n.isFinite && n > 0) key: n,
    };
    final sum = amounts.values.fold<num>(0, (a, v) => a + v);
    // В старом или неполном отчёте тип урона может отсутствовать.
    if (sum > total * 1.000001) return BuildCharts.byType({'Other': total});
    if (sum < total * .999999) amounts['Other'] = total - sum;
    return BuildCharts.byType(amounts);
  }

  List<DamageShare> _totalByType() {
    final amounts = <String, num>{};
    for (final part in breakdown.expand((row) => row)) {
      amounts[part.id] = (amounts[part.id] ?? 0) + part.damage;
    }
    return BuildCharts.byType(amounts);
  }

  List<ResourcePoint> _points(CombatResource resource) {
    final points = [
      for (final event in events)
        if (resource.read(event) case final value?)
          (at: (event['at'] as num).toDouble(), value: value),
    ];
    if (resource.charge != null && points.every((p) => p.value == 0)) return [];
    return points;
  }

  void _effect(JsonMap row) {
    if (row case {
      'kind': final String kind,
      'start': final num start,
      'end': final num end,
      'chance': final num chance,
    }) {
      final effect = CombatCondition.values
          .where((v) => v.name == kind)
          .firstOrNull;
      if (effect == null || start < 0 || end <= start || chance <= 0) return;
      (effects[effect] ??= []).add((
        start: start.toDouble(),
        end: end.toDouble(),
        chance: chance.toDouble(),
      ));
    }
  }

  int bin(num time) => math.max(0, time.ceil() - 1);
  double end(int i) => math.min(i + 1.0, seconds);

  // В одной точке может быть несколько одновременных действий.
  // Показываем последний имеющийся снимок, не предсказывая восстановление.
  JsonMap? at(double time) {
    for (final e in events.reversed) {
      if ((e['at'] as num) <= time) return e;
    }
    return null;
  }

  Iterable<EffectSpan> active(CombatCondition kind, double time) =>
      effects[kind]!.where((e) => e.start <= time && time < e.end);
}
