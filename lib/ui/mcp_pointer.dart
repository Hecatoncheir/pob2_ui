import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'mcp_activity_cubit.dart';

/// Показывает точку действия MCP в координатах снимка окна.
class McpPointer extends ValueNotifier<Offset?> {
  McpPointer() : super(null);

  Timer? _hide;

  void show(Offset point, {bool held = false}) {
    _hide?.cancel();
    value = point;
    if (!held) _hide = Timer(const Duration(milliseconds: 1400), clear);
  }

  void clear() {
    _hide?.cancel();
    value = null;
  }

  @override
  void dispose() {
    _hide?.cancel();
    super.dispose();
  }
}

class McpPointerPainter extends CustomPainter {
  McpPointerPainter(this.pointer) : super(repaint: pointer);

  final McpPointer pointer;

  @override
  void paint(Canvas canvas, Size size) {
    final point = pointer.value;
    if (point == null) return;
    final ring = Paint()..style = PaintingStyle.stroke;
    canvas.drawCircle(
      point,
      9,
      ring
        ..color = const Color(0xff282828)
        ..strokeWidth = 4,
    );
    canvas.drawCircle(
      point,
      9,
      ring
        ..color = const Color(0xfffabd2f)
        ..strokeWidth = 2,
    );
  }

  @override
  bool hitTest(Offset position) => false;

  @override
  bool shouldRepaint(McpPointerPainter oldDelegate) =>
      pointer != oldDelegate.pointer;
}

class McpInteractionOverlay extends StatelessWidget {
  const McpInteractionOverlay({
    super.key,
    required this.pointer,
    required this.activity,
    required this.child,
  });
  final McpPointer pointer;
  final McpActivityCubit activity;
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      CustomPaint(foregroundPainter: McpPointerPainter(pointer), child: child),
      Positioned(
        left: 12,
        right: 12,
        bottom: 8,
        child: IgnorePointer(
          child: ExcludeSemantics(
            child: BlocBuilder<McpActivityCubit, String?>(
              bloc: activity,
              builder: (context, command) {
                if (command == null) return const SizedBox.shrink();
                final colors = Theme.of(context).colorScheme;
                return Align(
                  alignment: Alignment.bottomLeft,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: colors.inverseSurface,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      child: Text(
                        'MCP · $command',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelSmall
                            ?.copyWith(color: colors.onInverseSurface),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    ],
  );
}
