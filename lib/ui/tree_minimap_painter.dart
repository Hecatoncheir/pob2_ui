import 'dart:typed_data';
import 'dart:ui' show PathOperation, PointMode;

import 'package:material_ui/material_ui.dart';

import 'core/spark_theme.dart';
import 'tree_canvas.dart';

class TreeMinimapPainter extends CustomPainter {
  const TreeMinimapPainter(this.scene, {this.selected, this.light = false});

  final TreeScene scene;
  final int? selected;
  final bool light;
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
    canvas.scale(size.width / treeCanvasExtent, size.height / treeCanvasExtent);
    final pixel = treeCanvasExtent / size.shortestSide;
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      geometry.links,
      pen
        ..color = light ? const Color(0xC2212B2C) : const Color(0xBE869595)
        ..strokeWidth = .55 * pixel,
    );
    canvas.drawRawPoints(
      PointMode.points,
      geometry.nodes,
      pen
        ..color = light ? const Color(0xFF101B20) : const Color(0xFFC1CDCB)
        ..strokeWidth = pixel,
    );
    canvas.drawPath(
      geometry.allocatedLinks,
      pen
        ..color = light ? const Color(0xFF694207) : Spark.sage
        ..strokeWidth = 1.15 * pixel,
    );
    for (final entry in geometry.allocatedNodes.entries) {
      canvas.drawRawPoints(
        PointMode.points,
        entry.value,
        pen
          ..color = entry.key
          ..strokeWidth = 1.9 * pixel,
      );
    }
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
      scene != old.scene || selected != old.selected || light != old.light;
}

class _MinimapGeometry {
  _MinimapGeometry(TreeScene scene) {
    final inactive = <double>[], allocated = <Color, List<double>>{};
    for (final node in scene.tree.nodes) {
      final point = scene.points[node.id]!;
      final coordinates = node.allocated
          ? (allocated[treeNodeColor(node)] ??= [])
          : inactive;
      coordinates
        ..add(point.dx)
        ..add(point.dy);
    }
    nodes = Float32List.fromList(inactive);
    allocatedNodes = allocated.map(
      (color, points) => MapEntry(color, Float32List.fromList(points)),
    );
    for (final (a, b) in scene.tree.edges) {
      _addLink(scene, a, b);
    }
  }

  late final Float32List nodes;
  late final Map<Color, Float32List> allocatedNodes;
  final links = Path(), allocatedLinks = Path();

  void _addLink(TreeScene scene, int a, int b) {
    final link = scene.link(a, b);
    if (link == null) return;
    final path = scene.nodes[a]!.allocated && scene.nodes[b]!.allocated
        ? allocatedLinks
        : links;
    link.appendTo(path);
  }
}

BorderRadius minimapRadius(double side) => BorderRadius.circular(side * .18);

class MinimapFramePainter extends CustomPainter {
  const MinimapFramePainter(this.side, this.frame, this.light);
  final double side;
  final Rect frame;
  final bool light;

  static const _width = 1.5;

  // Рисуем замкнутую границу пересечения. Обычная обрезка прямоугольника
  // оставляет разрывы там, где он проходит через закругления карты.
  Path outline() {
    if (frame.shortestSide <= _width) return Path();
    final surface = Offset.zero & Size.square(side);
    final inner = minimapRadius(side).toRRect(surface).deflate(2.5);
    final window = RRect.fromRectAndRadius(
      frame.deflate(_width / 2),
      const Radius.circular(2.25),
    ).scaleRadii();
    return Path.combine(
      PathOperation.intersect,
      Path()..addRRect(inner),
      Path()..addRRect(window),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final path = outline().shift(-frame.topLeft);
    canvas.drawPath(
      path,
      Paint()
        ..color = light ? const Color(0x2BB6740E) : const Color(0x32FFD488),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = _width
        ..color = light ? const Color(0xFFFFE19C) : const Color(0xFFFFD488),
    );
  }

  @override
  bool shouldRepaint(MinimapFramePainter old) =>
      side != old.side || frame != old.frame || light != old.light;
}
