import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'core/ui_translation.dart';
import 'tree_canvas.dart';
import 'tree_minimap_painter.dart';

class TreeMinimap extends StatefulWidget {
  const TreeMinimap({
    super.key,
    required this.scene,
    required this.selected,
    required this.viewport,
    required this.camera,
    required this.onCenter,
  });

  final TreeScene scene;
  final int? selected;
  final Rect viewport;
  final TransformationController camera;
  final ValueChanged<Offset> onCenter;

  @override
  State<TreeMinimap> createState() => _TreeMinimapState();
}

class _TreeMinimapState extends State<TreeMinimap> {
  final _focus = FocusNode();
  ui.FragmentShader? _glass;
  ui.ImageFilter? _filter;
  Offset _grabOffset = Offset.zero;

  @override
  void initState() {
    super.initState();
    if (ui.ImageFilter.isShaderFilterSupported) _loadGlass();
  }

  Future<void> _loadGlass() async {
    try {
      final program = await ui.FragmentProgram.fromAsset(
        'shaders/minimap_glass.frag',
      );
      if (!mounted) return;
      final glass = _glass = program.fragmentShader();
      final filter = ui.ImageFilter.shader(
        glass,
        filterQuality: FilterQuality.low,
      );
      setState(() => _filter = filter);
    } catch (error) {
      debugPrint('minimap_glass.frag — $error');
    }
  }

  double get _side => math.min(
    168,
    math.min(widget.viewport.width * .28, widget.viewport.height * .32),
  );

  Rect get _sceneViewport => Rect.fromPoints(
    widget.camera.toScene(widget.viewport.topLeft),
    widget.camera.toScene(widget.viewport.bottomRight),
  );

  Offset _toScene(Offset local) => local * (treeCanvasExtent / _side);

  void _centerOn(Offset point) => widget.onCenter(
    Offset(
      point.dx.clamp(0, treeCanvasExtent),
      point.dy.clamp(0, treeCanvasExtent),
    ),
  );

  void _tap(TapUpDetails event) {
    _focus.requestFocus();
    _centerOn(_toScene(event.localPosition));
  }

  void _startDrag(DragStartDetails event) {
    _focus.requestFocus();
    final point = _toScene(event.localPosition);
    final visible = _sceneViewport;
    _grabOffset = visible.contains(point)
        ? visible.center - point
        : Offset.zero;
    _centerOn(point + _grabOffset);
  }

  void _step(double x, double y) {
    final visible = _sceneViewport;
    _centerOn(
      visible.center + Offset(visible.width * x, visible.height * y) / 2,
    );
  }

  KeyEventResult _key(FocusNode _, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final direction = _directions[event.logicalKey];
    if (direction == null) return KeyEventResult.ignored;
    _step(direction.dx, direction.dy);
    return KeyEventResult.handled;
  }

  static final _directions = {
    LogicalKeyboardKey.arrowLeft: const Offset(-1, 0),
    LogicalKeyboardKey.arrowRight: const Offset(1, 0),
    LogicalKeyboardKey.arrowUp: const Offset(0, -1),
    LogicalKeyboardKey.arrowDown: const Offset(0, 1),
  };

  @override
  void dispose() {
    _glass?.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final side = _side;
    if (side < 64) return const SizedBox.shrink();
    return Positioned(
      left: widget.viewport.right - side - 8,
      top: widget.viewport.bottom - side - 8,
      width: side,
      height: side,
      child: Focus(
        focusNode: _focus,
        onKeyEvent: _key,
        onFocusChange: (_) => setState(() {}),
        child: Semantics(
          label: translateUi(context, 'Мини-карта дерева пассивных умений'),
          onScrollLeft: () => _step(-1, 0),
          onScrollRight: () => _step(1, 0),
          onScrollUp: () => _step(0, -1),
          onScrollDown: () => _step(0, 1),
          child: MouseRegion(
            cursor: SystemMouseCursors.grab,
            child: GestureDetector(
              key: const Key('tree-minimap'),
              behavior: HitTestBehavior.opaque,
              excludeFromSemantics: true,
              dragStartBehavior: DragStartBehavior.down,
              onTapUp: _tap,
              onPanStart: _startDrag,
              onPanUpdate: (event) =>
                  _centerOn(_toScene(event.localPosition) + _grabOffset),
              child: _mapSurface(side),
            ),
          ),
        ),
      ),
    );
  }

  Widget _mapSurface(double side) {
    final light = Theme.of(context).brightness == Brightness.light;
    final radius = BorderRadius.circular(side * .18);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: const [
          BoxShadow(
            color: Color(0x10000000),
            blurRadius: 16,
            offset: Offset(0, 5),
            spreadRadius: -4,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: _glassSurface(
          CustomPaint(
            foregroundPainter: _GlassRim(radius, _focus.hasFocus),
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: light
                      ? const [
                          Color(0x65FFFDF6),
                          Color(0x56EEF3F9),
                          Color(0x5CEFF1F5),
                        ]
                      : const [
                          Color(0x31485B74),
                          Color(0x30091121),
                          Color(0x2D203751),
                        ],
                  stops: const [0, .48, 1],
                ),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  RepaintBoundary(
                    child: CustomPaint(
                      painter: TreeMinimapPainter(
                        widget.scene,
                        selected: widget.selected,
                        light: light,
                      ),
                    ),
                  ),
                  ListenableBuilder(
                    listenable: widget.camera,
                    builder: (_, _) => _viewportFrame(side, light),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _glassSurface(Widget content) {
    // Внешний фильтр ограничивает текстуру областью карты. Без него
    // шейдер получает координаты всего окна и смещает фон при прокрутке.
    final filter = _filter;
    return BackdropFilter(
      key: const Key('tree-minimap-glass'),
      filter: ui.ImageFilter.blur(sigmaX: 2.5, sigmaY: 2.5),
      child: filter == null
          ? content
          : BackdropFilter(filter: filter, child: content),
    );
  }

  Widget _viewportFrame(double side, bool light) {
    final scale = side / treeCanvasExtent;
    final visible = _sceneViewport;
    final frame = Rect.fromPoints(
      visible.topLeft * scale,
      visible.bottomRight * scale,
    ).intersect(Offset.zero & Size.square(side));
    if (frame.isEmpty) return const SizedBox.shrink();
    return Positioned.fromRect(
      rect: frame,
      child: DecoratedBox(
        key: const Key('tree-minimap-viewport'),
        decoration: BoxDecoration(
          color: light ? const Color(0x2BB6740E) : const Color(0x32FFD488),
          borderRadius: BorderRadius.circular(3),
          border: Border.all(
            color: light ? const Color(0xFFFFE19C) : const Color(0xFFFFD488),
            width: 1.5,
          ),
        ),
      ),
    );
  }
}

// Блик остаётся у кромки и не перекрывает узлы в центре карты.
class _GlassRim extends CustomPainter {
  const _GlassRim(this.radius, this.focused);
  final BorderRadius radius;
  final bool focused;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final outline = radius.toRRect(bounds);
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.2)
      ..color = const Color(0x24B7D6FF);
    canvas.drawRRect(outline, edge);
    final width = focused ? 2.0 : 1.0;
    final rim = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;
    if (focused) {
      rim.color = const Color(0xFFFFB933);
    } else {
      rim.shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0x4DBCD5FF),
          Color(0x24CFDEFF),
          Color(0x19D6E4FF),
          Color(0x44BFD5FF),
        ],
        stops: [0, .36, .65, 1],
      ).createShader(bounds);
    }
    canvas.drawRRect(outline.deflate(width / 2), rim);
  }

  @override
  bool shouldRepaint(_GlassRim old) =>
      radius != old.radius || focused != old.focused;
}
