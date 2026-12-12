import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../domain/tree_geometry.dart';
import '../domain/tree_progression.dart';
import 'core/spark_theme.dart';
import 'ggg_tree_art.dart';

const treeCanvasExtent = 1800.0;
const firstTreePathColor = Color(0xFFFFB454);
const secondTreePathColor = Color(0xFF51D9D1);

class TreeScene {
  TreeScene(this.tree) {
    final xs = tree.nodes.map((node) => node.x);
    final ys = tree.nodes.map((node) => node.y);
    final left = xs.reduce(math.min), top = ys.reduce(math.min);
    if (tree.original case final original?) {
      scale = original.scale;
      center = Offset(original.offsetX, original.offsetY);
      for (final node in tree.nodes) {
        points[node.id] = Offset(
          original.offsetX + node.x * scale,
          original.offsetY + node.y * scale,
        );
        nodes[node.id] = node;
      }
      return;
    }
    scale =
        1660 /
        math.max(
          1,
          math.max(xs.reduce(math.max) - left, ys.reduce(math.max) - top),
        );
    center = Offset(70 - left * scale, 70 - top * scale);
    for (final node in tree.nodes) {
      points[node.id] = Offset(
        70 + (node.x - left) * scale,
        70 + (node.y - top) * scale,
      );
      nodes[node.id] = node;
    }
  }
  final TreeGeometry tree;
  Offset center = Offset.zero;
  late final start =
      points[tree.nodes
          .where((n) => n.allocated && n.kind == 'ClassStart')
          .firstOrNull
          ?.id];
  late final reachable = _reachable();
  Set<int> _reachable() {
    final result = <int>{};
    for (final (a, b) in tree.edges) {
      if (nodes[a]?.allocated == true) result.add(b);
      if (nodes[b]?.allocated == true) result.add(a);
    }
    return result;
  }

  late final double scale;
  final points = <int, Offset>{};
  final nodes = <int, TreeNode>{};

  bool drawsEdge(int a, int b) =>
      !_otherStart(a) && !_otherStart(b) && tree.drawsEdge(a, b);

  bool _otherStart(int id) {
    final node = nodes[id];
    return node != null && node.kind == 'ClassStart' && !node.allocated;
  }
}

class TreePainter extends CustomPainter {
  TreePainter(
    this.scene,
    this.selected,
    this.hovered,
    this.query,
    this.icons,
    this.transform,
    this.viewport,
    this.artwork,
    this.hoverArtwork, {
    this.ggg,
    this.partialArtwork = false,
    this.matches,
    this.progression,
    this.planHovered,
    this.planPath = const [],
    this.comparisonPaths = (const [], const []),
  }) : super(repaint: transform);
  final TreeScene scene;
  final GggTreeArt? ggg;
  final int? selected;
  final int? hovered;
  final String query;
  final Map<String, ui.Image> icons;
  final TransformationController transform;
  final Size viewport;
  final ui.Picture? artwork;
  final bool partialArtwork;
  final ui.Picture? hoverArtwork;
  final Set<int>? matches;
  final TreeProgressionChange? progression;
  final int? planHovered;
  final List<int> planPath;
  final (List<int>, List<int>) comparisonPaths;
  late double zoom;
  late Rect visible;
  @override
  void paint(Canvas canvas, Size size) {
    zoom = transform.value.getMaxScaleOnAxis();
    visible = MatrixUtils.transformRect(
      Matrix4.inverted(transform.value),
      Offset.zero & viewport,
    ).inflate(100 / zoom);
    _paintTree(canvas);
    if (hoverArtwork case final picture?) canvas.drawPicture(picture);
    _paintPath(canvas, planPath, const Color(0xFFFFC85A));
    _paintComparison(canvas, comparisonPaths.$1, firstTreePathColor, 6);
    _paintComparison(canvas, comparisonPaths.$2, secondTreePathColor, 3);
    _paintPlanHover(canvas);
  }

  void _paintComparison(
    Canvas canvas,
    List<int> ids,
    Color color,
    double width,
  ) {
    final selected = ids.toSet();
    _paintPath(
      canvas,
      ids,
      color,
      width: width,
      connections: scene.tree.edges.where(
        (edge) => selected.contains(edge.$1) && selected.contains(edge.$2),
      ),
    );
  }

  void _paintPath(
    Canvas canvas,
    List<int> ids,
    Color color, {
    double width = 3,
    Iterable<(int, int)>? connections,
  }) {
    if (ids.isEmpty) return;
    final paint = Paint()
      ..color = color
      ..strokeWidth = width / zoom
      ..style = PaintingStyle.stroke;
    final edges =
        connections ??
        [
          for (var index = 1; index < ids.length; index++)
            (ids[index - 1], ids[index]),
        ];
    for (final (a, b) in edges.where(
      (edge) => scene.drawsEdge(edge.$1, edge.$2),
    )) {
      final start = scene.points[a];
      final end = scene.points[b];
      if (start != null && end != null) canvas.drawLine(start, end, paint);
    }
    for (final id in ids) {
      if (scene.nodes[id] case final node?) {
        canvas.drawCircle(scene.points[id]!, _radius(node) + 5 / zoom, paint);
      }
    }
  }

  void _paintPlanHover(Canvas canvas) {
    final node = scene.nodes[planHovered];
    if (node == null) return;
    final point = scene.points[node.id]!;
    if (!visible.contains(point)) return;
    canvas.drawCircle(
      point,
      _radius(node) + 11 / zoom,
      Paint()
        ..color = Spark.paper
        ..strokeWidth = 3 / zoom
        ..style = PaintingStyle.stroke,
    );
  }

  void _paintTree(Canvas canvas) {
    final picture = artwork;
    if (picture == null || partialArtwork) {
      ggg?.background(canvas, scene.center, scene.scale, scene.start);
      _connections(canvas);
      _paintVisibleNodes(canvas, _node);
    }
    if (picture != null) {
      canvas.drawPicture(picture);
      _paintVisibleNodes(canvas, _highlight);
    }
  }

  void _paintVisibleNodes(
    Canvas canvas,
    void Function(Canvas, TreeNode) paintNode,
  ) {
    final change = progression;
    for (final node in scene.tree.nodes) {
      if (!visible.contains(scene.points[node.id]!)) continue;
      paintNode(canvas, node);
      if (change != null) _progressionRing(canvas, node, change);
    }
  }

  void _progressionRing(
    Canvas canvas,
    TreeNode node,
    TreeProgressionChange change,
  ) {
    final color = switch ((
      change.added.contains(node.id),
      change.removed.contains(node.id),
    )) {
      (true, _) => const Color(0xFFB8E383),
      (_, true) => const Color(0xFFFF8265),
      _ => null,
    };
    if (color == null) return;
    canvas.drawCircle(
      scene.points[node.id]!,
      _radius(node) + 6 / zoom,
      Paint()
        ..color = color
        ..strokeWidth = 2.5 / zoom
        ..style = PaintingStyle.stroke,
    );
  }

  void _highlight(Canvas canvas, TreeNode node) {
    if (node.id != selected && node.id != hovered && !_matches(node)) return;
    canvas.drawCircle(
      scene.points[node.id]!,
      _radius(node) + 3 / zoom,
      Paint()
        ..color = Spark.paper
        ..strokeWidth = 2 / zoom
        ..style = PaintingStyle.stroke,
    );
  }

  void _connections(Canvas canvas) {
    final line = Paint()
      ..color = const Color(0xFF494F44)
      ..strokeWidth = 1.2 / zoom;
    final active = Paint()
      ..color = Spark.sage
      ..strokeWidth = 2.2 / zoom;
    for (final (a, b) in scene.tree.edges) {
      _connection(canvas, a, b, line, active);
    }
  }

  void _connection(Canvas canvas, int a, int b, Paint line, Paint active) {
    final start = scene.points[a], end = scene.points[b];
    if (start == null || end == null) return;
    if (!scene.drawsEdge(a, b)) return;
    if (!visible.overlaps(Rect.fromPoints(start, end).inflate(2))) return;
    final allocated = scene.nodes[a]!.allocated && scene.nodes[b]!.allocated;
    if (ggg != null) {
      ggg!.line(canvas, start, end, scene.scale, allocated);
      return;
    }
    canvas.drawLine(start, end, allocated ? active : line);
  }

  bool _matches(TreeNode node) =>
      query.trim().isNotEmpty &&
      (matches?.contains(node.id) ?? node.matches(query));

  double _radius(TreeNode node) {
    if (ggg != null)
      return switch (node.kind) {
        'Normal' => 51 * scene.scale,
        'Keystone' => 110 * scene.scale,
        'ClassStart' => 6.0,
        _ => 76 * scene.scale,
      };
    final size = node.drawSize * scene.scale / 2;
    if (scene.tree.original != null) return math.max(1, size);
    final minimum = switch (node.kind) {
      'ClassStart' => 6.0,
      'Keystone' => 5.2,
      'Notable' => 4.1,
      'Socket' => 3.8,
      _ => 2.8,
    };
    return math.max(minimum, size);
  }

  void _node(Canvas canvas, TreeNode node) {
    final match = _matches(node);
    final radius = _radius(node);
    final point = scene.points[node.id]!;
    if (ggg?.node(
          canvas,
          node,
          point,
          scene.scale,
          scene.reachable.contains(node.id),
        ) ==
        true) {
      _highlight(canvas, node);
      return;
    }
    _simpleNode(canvas, node, point, radius, match);
  }

  void _simpleNode(
    Canvas canvas,
    TreeNode node,
    Offset point,
    double radius,
    bool match,
  ) {
    final fill = node.allocated ? Spark.sage : const Color(0xFF69715E);
    canvas.drawCircle(
      point,
      radius,
      Paint()..color = match ? const Color(0xFFE9C68F) : fill,
    );
    final image = icons[node.icon];
    if (image != null && radius * zoom >= 6) {
      _icon(canvas, image, point, radius);
      canvas.drawCircle(
        point,
        radius,
        Paint()
          ..color = node.allocated ? Spark.sage : const Color(0xFF9D9272)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1 / zoom,
      );
    }
    if (image == null && radius * zoom >= 5) {
      _marker(canvas, node, point, radius);
    }
    if (selected == node.id || hovered == node.id || match)
      canvas.drawCircle(
        point,
        radius + 3 / zoom,
        Paint()
          ..color = Spark.paper
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2 / zoom,
      );
  }

  void _marker(Canvas canvas, TreeNode node, Offset point, double radius) {
    final paint = Paint()..color = const Color(0xFF171D21);
    switch (node.kind) {
      case 'ClassStart':
        canvas.drawCircle(point, radius * .82, paint);
        paint.color = node.allocated ? const Color(0xFFFFC45B) : Spark.muted;
        canvas.drawCircle(point, radius * .46, paint);
      case 'Socket':
        canvas.drawCircle(point, radius * .68, paint);
      case 'Keystone' || 'Notable':
        final r = radius * .67;
        final diamond = Path()
          ..moveTo(point.dx, point.dy - r)
          ..relativeLineTo(r, r)
          ..relativeLineTo(-r, r)
          ..relativeLineTo(-r, -r)
          ..close();
        canvas.drawPath(diamond, paint);
        if (node.kind == 'Keystone') {
          canvas.drawCircle(point, r * .38, Paint()..color = Spark.paper);
        }
      default:
        if (node.isAttribute == true) {
          paint.strokeWidth = radius * .26;
          final offset = Offset(radius * .58, 0);
          final vertical = Offset(0, offset.dx);
          canvas.drawLine(point - offset, point + offset, paint);
          canvas.drawLine(point - vertical, point + vertical, paint);
        }
    }
  }

  void _icon(Canvas canvas, ui.Image image, Offset point, double radius) {
    final target = Rect.fromCircle(center: point, radius: radius);
    canvas.save();
    canvas.clipPath(Path()..addOval(target));
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      target,
      Paint()..filterQuality = FilterQuality.medium,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(TreePainter old) => true;
}
