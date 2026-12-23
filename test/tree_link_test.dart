import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pob2_ui/data/tree_orbits.dart';
import 'package:pob2_ui/domain/tree_geometry.dart';
import 'package:pob2_ui/ui/tree_canvas.dart';
import 'package:pob2_ui/ui/tree_link.dart';

TreeOrbits _quarter() => TreeOrbits.decode(
  utf8.encode(
    jsonEncode({
      'nodes': {
        '1': {
          'x': 1,
          'y': 0,
          'out': ['2'],
          'connections': [
            {'to': '2', 'orbit': 1, 'orbitX': 0, 'orbitY': 0},
          ],
        },
        '2': {'x': 0, 'y': 1},
      },
    }),
  ),
);

TreeScene _scene(int mode) {
  final tree = TreeGeometry.fromJson({
    'version': '1.0.1',
    'nodes': [
      for (final id in [1, 2])
        {
          'id': 65536 + id,
          'sourceId': id,
          'x': id == 1 ? 300 : 100,
          'y': id == 1 ? 100 : 300,
          'portrait': 'classWitch:Class2',
          'type': 'AscendNormal',
          'name': 'Узел',
          'allocated': true,
          'allocMode': mode,
        },
    ],
    'edges': [
      [65538, 65537],
    ],
  });
  return TreeScene(tree, orbits: _quarter());
}

void main() {
  test('Дуга переносится вместе с копией восхождения и не зависит от направления пути', () {
    final scene = _scene(0);
    final link = scene.link(65537, 65538)!;
    expect(scene.link(65538, 65537), same(link));
    expect(link.sweep, closeTo(-math.pi / 2, 1e-10));
    final path = Path();
    link.appendTo(path);
    final curve = path.computeMetrics().single;
    final start = curve.getTangentForOffset(0)!.position;
    final end = curve.getTangentForOffset(curve.length)!.position;
    expect((start - scene.points[65538]!).distance, lessThan(.001));
    expect((end - scene.points[65537]!).distance, lessThan(.001));
    final middle = curve.getTangentForOffset(curve.length / 2)!.position;
    final center = scene.center + const Offset(100, 100) * scene.scale;
    expect((middle - center).distance, closeTo(200 * scene.scale, .02));
  });

  test('Граница видимости охватывает середину дуги за пределами хорды', () {
    final link = TreeLink(
      const Offset(0, 0),
      const Offset(200, 0),
      math.pi / 2,
    );
    expect(link.bounds.contains(const Offset(100, -41)), isTrue);
    final path = Path();
    link.appendTo(path);
    final curve = path.computeMetrics().single;
    final mid = curve.getTangentForOffset(curve.length / 2)!.position;
    expect(mid.dy, closeTo(100 - 100 * math.sqrt2, .01));
  });

  for (final mode in [0, 1, 2]) {
    test('Подсветка, план и сравнение повторяют дугу для режима $mode', () {
      final transform = TransformationController();
      addTearDown(transform.dispose);
      const route = [65537, 65538];
      const size = Size.square(treeCanvasExtent);
      final painter = TreePainter(
        _scene(mode),
        null,
        null,
        '',
        {},
        transform,
        size,
        null,
        null,
        hoverPath: route,
        planPath: route,
        comparisonPaths: (route, route),
      );
      void draw(Canvas canvas) => painter.paint(canvas, size);
      expect(draw, paintsExactlyCountTimes(#drawArc, 5));
      expect(draw, paintsExactlyCountTimes(#drawLine, 0));
    });
  }
}
