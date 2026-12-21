import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import '../domain/build_report.dart';

class BranchArt {
  BranchArt(JsonMap data)
    : x = (data['offsetX'] as num).toDouble(),
      y = (data['offsetY'] as num).toDouble(),
      text = data['flavourText'] as String,
      color = int.parse(data['flavourTextColour'] as String, radix: 16),
      area = jsonMap(data['flavourTextRect']).cast<String, num>();

  final double x, y;
  final String text;
  final int color;
  final Map<String, num> area;
}

/// Угол связи сохраняется при переносе и масштабировании восхождений.
class TreeOrbits {
  const TreeOrbits.empty()
    : _angles = const {},
      branches = const {},
      choices = const {},
      hiddenConnections = const {};
  const TreeOrbits._(
    this._angles,
    this.branches,
    this.choices,
    this.hiddenConnections,
  );
  final Map<String, BranchArt> branches;
  final Set<int> choices, hiddenConnections;
  final Map<(int, int), double> _angles;

  double sweep(int from, int to) =>
      _angles[(from, to)] ?? -(_angles[(to, from)] ?? 0);

  static TreeOrbits decode(Uint8List bytes) {
    final data = jsonMap(jsonDecode(utf8.decode(bytes)));
    final nodes = jsonMap(data['nodes']);
    final groups = jsonMap(data['groups']);
    final choices = <int>{};
    final angles = <(int, int), double>{};
    for (final entry in nodes.entries) {
      final id = int.tryParse(entry.key);
      if (id == null) continue;
      final node = jsonMap(entry.value);
      if (_isChoice(node)) choices.add(id);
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
    return TreeOrbits._(
      angles,
      _branches(data),
      choices,
      _hiddenConnections(nodes),
    );
  }

  static Set<int> _hiddenConnections(JsonMap nodes) {
    return {
      for (final entry in nodes.entries)
        if (jsonMap(entry.value)['hideConnection'] == true)
          int.parse(entry.key),
    };
  }

  static bool _isChoice(JsonMap node) =>
      node['isMultipleChoiceVariant'] == true ||
      node['isMultipleChoice'] == true;

  static Map<String, BranchArt> _branches(JsonMap data) {
    final branches = <String, BranchArt>{};
    for (final hero in jsonRows(data['classes'])) {
      final entries = jsonRows(hero['ascendancies']);
      for (final (i, branch) in entries.indexed) {
        if (branch['name'] == null || branch['name'] == '') continue;
        branches['class${hero['name']}:Class${i + 1}'] = BranchArt(branch);
      }
    }
    return branches;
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
