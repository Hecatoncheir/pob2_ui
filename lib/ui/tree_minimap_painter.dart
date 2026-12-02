import 'dart:typed_data';
import 'dart:ui' show PointMode;

import 'package:material_ui/material_ui.dart';

import 'core/spark_theme.dart';
import 'tree_canvas.dart';

class TreeMinimapPainter extends CustomPainter {
  const TreeMinimapPainter(this.scene, {this.selected});

  final TreeScene scene;
  final int? selected;
  // Координаты и связи можно использовать до смены сцены, в том числе при выборе узла.
  static final _geometry = Expando<_MinimapGeometry>();
  static const _background = Color(0xFF101619);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final geometry = _geometry[scene] ??= _MinimapGeometry(scene);
    final bounds = Offset.zero & size;
    canvas.save();
    canvas.clipRect(bounds);
    canvas.drawRect(bounds, Paint()..color = _background);
    canvas.scale(size.width / treeCanvasExtent, size.height / treeCanvasExtent);
    final pixel = treeCanvasExtent / size.shortestSide;
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      geometry.links,
      pen
        ..color = const Color(0xFF53605B)
        ..strokeWidth = .55 * pixel,
    );
    canvas.drawRawPoints(
      PointMode.points,
      geometry.nodes,
      pen
        ..color = const Color(0xFF76837A)
        ..strokeWidth = pixel,
    );
    canvas.drawPath(
      geometry.allocatedLinks,
      pen
        ..color = Spark.sage
        ..strokeWidth = 1.15 * pixel,
    );
    canvas.drawRawPoints(
      PointMode.points,
      geometry.allocatedNodes,
      pen..strokeWidth = 1.9 * pixel,
    );
    if (scene.points[selected] case final point?) {
      canvas.drawCircle(point, 3 * pixel, pen..color = _background);
      canvas.drawCircle(
        point,
        3 * pixel,
        pen
          ..color = Spark.paper
          ..strokeWidth = pixel,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(TreeMinimapPainter old) =>
      scene != old.scene || selected != old.selected;
}

class _MinimapGeometry {
  _MinimapGeometry(TreeScene scene) {
    final inactive = <double>[], allocated = <double>[];
    for (final node in scene.tree.nodes) {
      final point = scene.points[node.id]!;
      final coordinates = node.allocated ? allocated : inactive;
      coordinates
        ..add(point.dx)
        ..add(point.dy);
    }
    nodes = Float32List.fromList(inactive);
    allocatedNodes = Float32List.fromList(allocated);
    for (final (a, b) in scene.tree.edges) {
      _addLink(scene, a, b);
    }
  }

  late final Float32List nodes, allocatedNodes;
  final links = Path(), allocatedLinks = Path();

  void _addLink(TreeScene scene, int a, int b) {
    final start = scene.points[a], end = scene.points[b];
    if (start == null || end == null || !scene.drawsEdge(a, b)) return;
    final path = scene.nodes[a]!.allocated && scene.nodes[b]!.allocated
        ? allocatedLinks
        : links;
    path.moveTo(start.dx, start.dy);
    path.lineTo(end.dx, end.dy);
  }
}
