import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import '../domain/build_report.dart';

/// Угол связи сохраняется при переносе и масштабировании восхождений.
class TreeOrbits {
  const TreeOrbits.empty() : _angles = const {};
  const TreeOrbits._(this._angles);
  final Map<(int, int), double> _angles;

  double sweep(int from, int to) =>
      _angles[(from, to)] ?? -(_angles[(to, from)] ?? 0);

  static TreeOrbits decode(Uint8List bytes) {
    final data = jsonMap(jsonDecode(utf8.decode(bytes)));
    final nodes = jsonMap(data['nodes']);
    final groups = jsonMap(data['groups']);
    final angles = <(int, int), double>{};
    for (final entry in nodes.entries) {
      final id = int.tryParse(entry.key);
      if (id == null) continue;
      final node = jsonMap(entry.value);
      final connections = {
        for (final link in jsonRows(node['connections'])) link['to']: link,
      };
      for (final target in jsonStrings(node['out'])) {
        final next = jsonMap(nodes[target]);
        final center = _center(node, next, connections[target], groups);
        if (center == null) continue;
        angles[(id, int.parse(target))] = _angle(node, next, center);
      }
    }
    return TreeOrbits._(angles);
  }

  // Явная связь приоритетнее общего кольца. Нулевая орбита означает прямую.
  static math.Point<num>? _center(
    JsonMap a,
    JsonMap b,
    JsonMap? link,
    JsonMap groups,
  ) {
    if (link != null) {
      return switch (link) {
        {'orbit': 0} => null,
        {'orbitX': final num x, 'orbitY': final num y} => math.Point(x, y),
        _ => null,
      };
    }
    if (a['group'] != b['group'] ||
        a['orbit'] != b['orbit'] ||
        a['orbit'] == 0) {
      return null;
    }
    return switch (groups['${a['group']}']) {
      {'x': final num x, 'y': final num y} => math.Point(x, y),
      _ => null,
    };
  }

  static double _angle(JsonMap a, JsonMap b, math.Point<num> center) {
    final u = math.Point(a['x'] as num, a['y'] as num) - center;
    final v = math.Point(b['x'] as num, b['y'] as num) - center;
    return math.atan2(u.x * v.y - u.y * v.x, u.x * v.x + u.y * v.y);
  }
}
