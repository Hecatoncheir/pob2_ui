import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../data/tree_orbits.dart';
import '../domain/tree_geometry.dart';
import '../domain/tree_progression.dart';
import 'core/spark_theme.dart';
import 'ggg_tree_art.dart';
import 'tree_link.dart';

const treeCanvasExtent = 1800.0;
const firstTreePathColor = Color(0xFFFFB454);
const secondTreePathColor = Color(0xFF51D9D1);

// В упрощённом режиме и на мини-карте вместо значка GGG рисуется точка.
Color treeNodeColor(TreeNode node, {bool match = false}) {
  return switch ((node.allocated, node.isAttribute, node.name)) {
    (true, true, 'Strength') => const Color(0xfff34d41),
    (true, true, 'Dexterity') => const Color(0xff55d84d),
    (true, true, 'Intelligence') => const Color(0xff657dff),
    _ when match => const Color(0xffe9c68f),
    _ => node.allocated ? Spark.sage : const Color(0xff69715e),
  };
}

class TreeScene {
  TreeScene(this.tree, {TreeOrbits? orbits})
    : orbits = orbits ?? const TreeOrbits.empty() {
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
    if (tree.nodes.any((n) => n.portrait != null)) {
      scale = treeCanvasExtent / 39000;
      center = const Offset(treeCanvasExtent / 2, treeCanvasExtent / 2);
      for (final node in tree.nodes) {
        points[node.id] = center + Offset(node.x, node.y) * scale;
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
  final TreeOrbits orbits;

  // Геометрию строим один раз, независимо от масштаба и направления обхода.
  late final _links = {
    for (final (a, b) in tree.edges)
      if (nodes.containsKey(a) && nodes.containsKey(b) && drawsEdge(a, b))
        _key(a, b): TreeLink(
          points[a]!,
          points[b]!,
          orbits.sweep(nodes[a]!.sourceId ?? a, nodes[b]!.sourceId ?? b),
        ),
  };

  // Соединения стартов проходят под рамкой. Разделяем слои один раз за сцену.
  late final _layers = _splitLinks();

  ({List<(int, int)> starts, List<(int, int)> rest}) _splitLinks() {
    final starts = <(int, int)>[], rest = <(int, int)>[];
    for (final (a, b) in _links.keys) {
      final start =
          nodes[a]!.kind == 'ClassStart' || nodes[b]!.kind == 'ClassStart';
      (start ? starts : rest).add((a, b));
    }
    return (starts: starts, rest: rest);
  }

  static (int, int) _key(int a, int b) => a < b ? (a, b) : (b, a);
  TreeLink? link(int a, int b) => _links[_key(a, b)];

  Offset center = Offset.zero;
  late final start =
      points[tree.nodes
          .where((n) => n.allocated && n.kind == 'ClassStart')
          .firstOrNull
          ?.id];
  late final roots = {
    for (final n in tree.nodes)
      if (n.kind == 'AscendClassStart' && n.portrait != null) n.portrait!: n,
  };
  late final branchBounds = _branchBounds();

  Map<String, Rect> _branchBounds() {
    final bounds = <String, Rect>{};
    for (final n in tree.nodes) {
      final key = n.portrait;
      if (key == null) continue;
      final item = points[n.id]! & Size.zero;
      bounds[key] = bounds[key]?.expandToInclude(item) ?? item;
    }
    return {
      for (final e in bounds.entries)
        e.key: _portraitBounds(e.key, e.value.center),
    };
  }

  Rect _portraitBounds(String key, Offset fallback) {
    final root = points[roots[key]?.id];
    final art = orbits.branches[key];
    if (root == null || art == null) {
      return Rect.fromCircle(center: fallback, radius: 1760 * scale);
    }
    return Rect.fromCircle(
      center: root + Offset(art.x, art.y) * scale,
      radius: 1500 * scale,
    );
  }

  String? portraitAt(Offset point) {
    for (final e in branchBounds.entries) {
      if ((point - e.value.center).distance <= e.value.width * .55)
        return e.key;
    }
    return null;
  }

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
      !_otherStart(a) &&
      !_otherStart(b) &&
      tree.drawsEdge(a, b) &&
      !orbits.hiddenConnections.contains(a) &&
      !orbits.hiddenConnections.contains(b);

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
    this.mode = 0,
    this.branchNames = const {},
    this.branchTexts = const {},
    this.hoverPath = const [],
    this.partialArtwork = false,
    this.matches,
    this.progression,
    this.planHovered,
    this.planPath = const [],
    this.comparisonPaths = (const [], const []),
    this.power = const {},
  }) : super(repaint: transform);
  final TreeScene scene;
  final GggTreeArt? ggg;
  final int mode;
  final Map<String, String> branchNames, branchTexts;
  final List<int> hoverPath;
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
  final Map<int, double> power;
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
    for (final (a, b) in edges) {
      scene.link(a, b)?.draw(canvas, paint);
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
      _connections(canvas, starts: true);
      if (!scene.roots.values.any((root) => root.allocated)) {
        ggg?.background(canvas, scene.center, scene.scale, scene.start);
      }
      _portraits(canvas);
      _effects(canvas);
      _connections(canvas);
      _route(canvas);
      _paintVisibleNodes(canvas, _node);
      _branchNames(canvas);
    }
    if (picture != null) {
      canvas.drawPicture(picture);
      _paintVisibleNodes(canvas, _highlight);
    }
  }

  void _portraits(Canvas canvas) {
    for (final entry in scene.branchBounds.entries) {
      if (!visible.overlaps(entry.value)) continue;
      final active = scene.roots[entry.key]?.allocated == true;
      ggg?.branch(
        canvas,
        entry.value,
        entry.key,
        active,
        entry.value.width * zoom < 125,
        start: active ? scene.start : null,
      );
    }
  }

  void _effects(Canvas canvas) {
    if (ggg == null) return;
    for (final node in scene.tree.nodes) {
      if (node.background == null) continue;
      final point = scene.points[node.id]!;
      if (visible.contains(point))
        ggg!.effect(canvas, node, point, scene.scale);
    }
  }

  void _route(Canvas canvas) {
    if (hoverPath.length < 2) return;
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..color = const Color(0xff76ffad)
      ..strokeWidth = 2.3 / zoom
      ..strokeCap = StrokeCap.round;
    for (var i = 1; i < hoverPath.length; i++) {
      scene.link(hoverPath[i - 1], hoverPath[i])?.draw(canvas, pen);
    }
  }

  void _branchNames(Canvas canvas) {
    for (final e in scene.branchBounds.entries) {
      final bounds = e.value;
      if (!visible.overlaps(bounds)) continue;
      final title = branchNames[e.key];
      if (title == null) continue;
      final active = scene.roots[e.key]?.allocated == true;
      if (_intro(canvas, e.key, bounds)) continue;
      if (!active || bounds.width * zoom < 125)
        _label(canvas, title, bounds, active);
    }
  }

  bool _intro(Canvas canvas, String key, Rect bounds) {
    if (bounds.width * zoom < 660) return false;
    final art = scene.orbits.branches[key];
    final text = branchTexts[key];
    if (art == null || text == null || text.isEmpty) return false;
    final area = art.area;
    final anchor =
        bounds.center +
        Offset(area['x']!.toDouble(), area['y']!.toDouble()) *
            (2 * scene.scale);
    final label = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'serif',
          fontSize: 52,
          height: 1.26,
          color: Color(0xb8000000 | art.color),
          shadows: const [Shadow(blurRadius: 5, color: Color(0xff000000))],
        ),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: area['width']! * 1.28);
    final size = label.size * scene.scale;
    final box = Rect.fromCenter(
      center: anchor,
      width: size.width,
      height: size.height,
    );
    final fits = !_coversNode(key, box);
    if (fits) {
      canvas.save();
      canvas.translate(box.left, box.top);
      canvas.scale(scene.scale);
      label.paint(canvas, Offset.zero);
      canvas.restore();
    }
    label.dispose();
    return fits;
  }

  bool _coversNode(String key, Rect box) {
    for (final n in scene.tree.nodes) {
      if (n.portrait == key &&
          box.inflate(_radius(n)).contains(scene.points[n.id]!))
        return true;
    }
    return false;
  }

  void _label(Canvas canvas, String title, Rect bounds, bool active) {
    final width = bounds.width * zoom;
    final fontSize = math.min(17.0, math.max(6.5, width * .132));
    final label = TextPainter(
      text: TextSpan(
        text: title,
        style: TextStyle(
          fontFamily: 'Nunito',
          fontWeight: FontWeight.w800,
          fontSize: fontSize,
          color: active ? const Color(0xffffd66b) : const Color(0xffe6d7bb),
          shadows: const [Shadow(blurRadius: 3, color: Color(0xff000000))],
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
      maxLines: 2,
    )..layout(maxWidth: math.max(1.0, math.max(width * 1.07, fontSize * 12)));
    final ratio = math.min(1.0, width * 1.04 / math.max(label.width, 1.0));
    canvas.save();
    canvas.translate(bounds.center.dx, bounds.bottom + bounds.width * .046);
    canvas.scale(ratio / zoom, math.max(ratio, .85) / zoom);
    final offset = Offset(-label.width / 2, -label.height / 2);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        (offset & label.size).inflate(1.8),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xc0101217),
    );
    label.paint(canvas, offset);
    canvas.restore();
    label.dispose();
  }

  void _paintVisibleNodes(
    Canvas canvas,
    void Function(Canvas, TreeNode) paintNode,
  ) {
    final change = progression;
    for (final node in scene.tree.nodes) {
      if (!visible.contains(scene.points[node.id]!)) continue;
      paintNode(canvas, node);
      if (power[node.id] case final value?) _paintPower(canvas, node, value);
      if (node.disconnected) _disconnected(canvas, node);
      if (change != null) _progressionRing(canvas, node, change);
    }
  }

  void _paintPower(Canvas canvas, TreeNode node, double score) {
    final color = score > 0 ? const Color(0xff32ebd0) : const Color(0xffcf80ff);
    final intensity = math.sqrt(score.abs());
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..color = color.withValues(alpha: .36 + .64 * intensity)
      ..strokeWidth = (1.5 + 3 * intensity) / zoom;
    canvas.drawCircle(scene.points[node.id]!, _radius(node) + 7 / zoom, ring);
  }

  void _disconnected(Canvas canvas, TreeNode node) {
    final center = scene.points[node.id]!;
    final r = _radius(node) + 5 / zoom;
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2 / zoom
      ..color = const Color(0xffff805f);
    canvas.drawCircle(center, r, pen);
    final slash = Offset(r * .7, -r * .7);
    canvas.drawLine(center - slash, center + slash, pen);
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

  Color _setColor(int set) {
    final color = switch (set) {
      1 => const Color(0xffff5d4c),
      3 => const Color(0xff81adff),
      _ => const Color(0xff47ef8b),
    };
    return mode == 0 || mode == set ? color : color.withValues(alpha: .42);
  }

  void _setRing(Canvas canvas, TreeNode node) {
    if (node.allocationMode == 0 || !node.allocated) return;
    canvas.drawCircle(
      scene.points[node.id]!,
      _radius(node),
      Paint()
        ..color = _setColor(node.allocationMode)
        ..strokeWidth = math.min(2.5 / zoom, _radius(node) * .36)
        ..style = PaintingStyle.stroke,
    );
  }

  void _highlight(Canvas canvas, TreeNode node) {
    _setRing(canvas, node);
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

  void _connections(Canvas canvas, {bool starts = false}) {
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..color = const Color(0xFF494F44)
      ..strokeWidth = 1.2 / zoom;
    final active = Paint()
      ..style = PaintingStyle.stroke
      ..color = Spark.sage
      ..strokeWidth = 2.2 / zoom;
    final clip = visible.inflate(2);
    final keys = starts ? scene._layers.starts : scene._layers.rest;
    for (final (a, b) in keys) {
      final link = scene._links[(a, b)]!;
      if (!clip.overlaps(link.bounds)) continue;
      _connection(canvas, link, scene.nodes[a]!, scene.nodes[b]!, line, active);
    }
  }

  Paint? _setLine(TreeNode a, TreeNode b) {
    final one = a.allocationMode, two = b.allocationMode;
    if (one == 0 && two == 0) return null;
    final connected = one == 0 || two == 0 || one == two;
    return Paint()
      ..style = PaintingStyle.stroke
      ..color = connected
          ? _setColor(math.max(one, two))
          : const Color(0xff403a31)
      ..strokeWidth = (connected ? 2.4 : 1.0) / zoom;
  }

  void _connection(
    Canvas canvas,
    TreeLink link,
    TreeNode a,
    TreeNode b,
    Paint line,
    Paint active,
  ) {
    final allocated = a.allocated && b.allocated;
    final setLine = allocated ? _setLine(a, b) : null;
    if (setLine != null) {
      link.draw(canvas, setLine);
    } else if (ggg != null && scene.scale * zoom >= .044) {
      ggg!.line(
        canvas,
        link,
        scene.scale,
        allocated,
        branch: a.portrait != null,
        reachable: a.allocated || b.allocated,
      );
    } else {
      link.draw(canvas, allocated ? active : line);
    }
  }

  bool _matches(TreeNode node) =>
      query.trim().isNotEmpty &&
      (matches?.contains(node.id) ?? node.matches(query));

  double _radius(TreeNode node) {
    if (ggg != null)
      return switch (node.kind) {
        'Normal' => 51 * scene.scale,
        'Keystone' => 110 * scene.scale,
        'AscendNormal' => 80 * scene.scale,
        'AscendNotable' => 103 * scene.scale,
        'AscendClassStart' => 45 * scene.scale,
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
          math.max(scene.scale, .015 / zoom),
          scene.reachable.contains(node.id),
          detailed: scene.scale * zoom >= .055,
        ) ==
        true) {
      _highlight(canvas, node);
      return;
    }
    _simpleNode(canvas, node, point, radius, match);
    _setRing(canvas, node);
  }

  void _simpleNode(
    Canvas canvas,
    TreeNode node,
    Offset point,
    double radius,
    bool match,
  ) {
    canvas.drawCircle(
      point,
      radius,
      Paint()..color = treeNodeColor(node, match: match),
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
