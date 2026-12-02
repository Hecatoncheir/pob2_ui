import 'dart:math' as math;

import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'core/spark_theme.dart';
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
  Offset _grabOffset = Offset.zero;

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
    final radius = BorderRadius.circular(8);
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(
          color: _focus.hasFocus ? Spark.paper : const Color(0xFF747C78),
        ),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          fit: StackFit.expand,
          children: [
            RepaintBoundary(
              child: CustomPaint(
                painter: TreeMinimapPainter(
                  widget.scene,
                  selected: widget.selected,
                ),
              ),
            ),
            ListenableBuilder(
              listenable: widget.camera,
              builder: (_, _) => _viewportFrame(side),
            ),
          ],
        ),
      ),
    );
  }

  Widget _viewportFrame(double side) {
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
          color: const Color(0x22FFD488),
          border: Border.all(color: const Color(0xFFFFD488), width: 1.5),
        ),
      ),
    );
  }
}
