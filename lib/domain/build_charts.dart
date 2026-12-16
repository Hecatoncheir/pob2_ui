import 'dart:math' as math;

import 'build_report.dart';

enum PlanMetric {
  dps('FullDPS', 'DPS ротации'),
  health('EffectiveHitPool', 'Эфф. здоровье'),
  evade('EvadeChance', 'Уклонение');

  const PlanMetric(this.key, this.label);
  final String key, label;

  String value(num? n) => formatStat(n, suffix: this == evade ? ' %' : '');

  String change(num? now, num? before) {
    if (now == null || before == null) return '';
    final delta = now - before;
    if (this == evade) return '${signedStat(delta)} п. п.';
    if (before == 0) return signedStat(delta);
    return '${signedStat(delta * 100 / before.abs())} %';
  }
}

String signedStat(num n) {
  final v = (n * 10).round() / 10;
  return '${v > 0 ? '+' : ''}${formatStat(v, fractionDigits: v == v.round() ? 0 : 1)}';
}

typedef DamageShare = ({String id, String label, num damage, double fraction});

class Resistance {
  Resistance(String key, Map<String, num> stats)
    : element = key.replaceFirst('Resist', ''),
      label = resistanceStats[key]!,
      current = stats[key],
      maximum = stats['${key}Max'],
      uncapped = stats['${key}Uncapped'],
      penalty = stats['${key}Penalty'];
  final String element, label;
  final num? current, maximum, uncapped, penalty;
  num? get margin => switch ((uncapped, maximum)) {
    (final value?, final cap?) => value - cap,
    _ => null,
  };
}

/// Компактный срез отчёта. Плану не нужны дерево, вещи и журнал каждого боя.
class BuildCharts {
  BuildCharts(BuildReport report)
    : stats = report.auditStats,
      hasWarnings = report.warnings.isNotEmpty {
    skills = _skills(report.skillGroups);
  }

  final Map<String, num> stats;
  final bool hasWarnings;
  late final List<DamageShare> skills;
  late final resistances = [
    for (final key in resistanceStats.keys) Resistance(key, stats),
  ];

  num? get elementalPenalty {
    final penalties = resistances.take(3).map((r) => r.penalty).toSet();
    return penalties.length == 1 ? penalties.first : null;
  }

  static const elements = {
    'Physical': 'Физический',
    'Fire': 'Огонь',
    'Cold': 'Холод',
    'Lightning': 'Молния',
    'Chaos': 'Хаос',
  };

  late final List<DamageShare> hit = byType({
    for (final id in elements.keys) id: stats['${id}Average'] ?? 0,
  });

  static List<DamageShare> byType(Map<String, num> amounts) => _shares({
    for (final entry in {...elements, 'Other': 'Без разбивки'}.entries)
      if (amounts[entry.key] case final n? when n > 0)
        entry.key: (name: entry.value, damage: n),
  });

  List<DamageShare> _skills(Iterable<JsonMap> groups) {
    final total = stats['FullDPS'];
    if (total == null || total <= 0) return [];
    final rows = _groups(groups);
    if (rows.isEmpty) return [];
    final sum = rows.values.fold<num>(0, (a, v) => a + v.damage);
    // В некоторых ротациях группы перекрываются. Не выдаём их сумму за FullDPS.
    if (sum > total * 1.000001) return [];
    if (sum < total * .999999) {
      rows['other'] = (name: 'Остальной урон', damage: total - sum);
    }
    return _shares(rows)..sort((a, b) => b.damage.compareTo(a.damage));
  }

  Map<String, ({String name, num damage})> _groups(Iterable<JsonMap> groups) {
    final rows = <String, ({String name, num damage})>{};
    for (final g in groups) {
      final damage = stats["Group${g['id']}DPS"] ?? 0;
      if (damage <= 0 || g['includeInFullDPS'] == false) continue;
      final gem = _skillGem(g);
      final name = cleanPoB("${gem?['name'] ?? g['label'] ?? g['id']}");
      final id = "${gem?['id'] ?? name}";
      rows[id] = (name: name, damage: damage + (rows[id]?.damage ?? 0));
    }
    return rows;
  }

  JsonMap? _skillGem(JsonMap group) {
    final gems = jsonRows(group['gems'])
        .where((gem) => gem['support'] != true && gem['enabled'] != false)
        .toList();
    final index = group['mainSkill'];
    if (index is int && index > 0 && index <= gems.length)
      return gems[index - 1];
    return gems.firstOrNull;
  }

  static List<DamageShare> _shares(
    Map<String, ({String name, num damage})> rows,
  ) {
    final total = rows.values.fold<num>(0, (a, v) => a + v.damage);
    return [
      for (final e in rows.entries)
        (
          id: e.key,
          label: e.value.name,
          damage: e.value.damage,
          fraction: e.value.damage / total,
        ),
    ];
  }
}

class PlanSeries {
  PlanSeries(List<int> levels, List<BuildCharts> reports, this.metric)
    : labels = _labels(levels),
      values = [for (final r in reports) r.stats[metric.key]] {
    final points = values.whereType<num>().toList();
    peak = points.fold<num>(0, math.max);
    final positive = points.where((v) => v > 0);
    final low = positive.isEmpty ? 0 : positive.reduce(math.min);
    logarithmic = metric == PlanMetric.dps && low > 0 && peak / low >= 100;
    ticks = logarithmic ? _logTicks(low, points.contains(0)) : _linearTicks();
  }

  final PlanMetric metric;
  final List<num?> values;
  final List<int> labels;
  late final bool logarithmic;
  late final num peak;
  late final List<num> ticks;

  static List<int> _labels(List<int> levels) {
    for (var i = 1; i < levels.length; i++) {
      if (levels[i] <= levels[i - 1]) {
        return List.generate(levels.length, (j) => j + 1);
      }
    }
    return levels;
  }

  List<num> _linearTicks() {
    if (metric == PlanMetric.evade) return [0, 25, 50, 75, 100];
    final scale = peak > 0 ? math.pow(10, _log(peak / 4).floor()) : 1;
    final step = math.max(1, (peak / 4 / scale).ceil()) * scale;
    return [for (var i = 0; i <= 4; i++) i * step];
  }

  double _log(num value) => math.log(value) / math.ln10;

  List<num> _logTicks(num low, bool zero) {
    final start = _log(low).floor();
    final end = _log(peak).ceil();
    final stride = ((end - start) / 5).ceil();
    return [
      if (zero) 0,
      for (var i = start; i < end; i += stride) math.pow(10, i),
      math.pow(10, end),
    ];
  }

  double x(int index) => labels.length == 1
      ? .5
      : (labels[index] - labels.first) / (labels.last - labels.first);

  double y(num value) {
    if (!logarithmic) return (value / ticks.last).clamp(0, 1);
    if (value <= 0) return 0;
    final base = ticks.first == 0 ? _log(ticks[1]) - 1 : _log(ticks.first);
    return (_log(value) - base) / (_log(ticks.last) - base);
  }
}
