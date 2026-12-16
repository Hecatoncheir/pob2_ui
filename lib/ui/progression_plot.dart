import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../domain/build_charts.dart';
import '../domain/build_report.dart';
import '../domain/tree_progression.dart';
import 'build_charts.dart';
import 'core/app_text.dart';
import 'core/markdown_label.dart';
import 'core/spark_theme.dart';

class ProgressionPlot extends StatelessWidget {
  const ProgressionPlot(
    this.series,
    this.steps,
    this.selected,
    this.select, {
    super.key,
  });
  final PlanSeries series;
  final List<TreeProgressionStep> steps;
  final int selected;
  final ValueChanged<int> select;

  static const _left = 46.0, _right = 14.0;

  @override
  Widget build(BuildContext context) {
    if (series.values.every((v) => v == null)) {
      return const SizedBox(
        height: 208,
        child: Center(child: AppText('Нет данных по этому показателю')),
      );
    }
    return SizedBox(
      height: 208,
      child: LayoutBuilder(
        builder: (context, box) {
          final width = math.max(1.0, box.maxWidth - _left - _right);
          final positions = [
            for (var i = 0; i < steps.length; i++) _left + width * series.x(i),
          ];
          final edges = [
            _left - 12,
            for (var i = 1; i < steps.length; i++)
              (positions[i - 1] + positions[i]) / 2,
            box.maxWidth,
          ];
          return CustomPaint(
            painter: _PlotPainter(
              series,
              selected,
              Spark.of(context),
              chartColor(context, 0),
              positions,
            ),
            child: Stack(
              children: [
                for (var i = 0; i < steps.length; i++) _target(i, edges),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _target(int i, List<double> edges) {
    final step = steps[i];
    final metric = series.metric;
    final value = metric.value(series.values[i]);
    return Positioned(
      left: edges[i],
      width: edges[i + 1] - edges[i],
      top: 0,
      bottom: 0,
      child: Tooltip(
        message:
            'Уровень ${step.level} · ${plainMarkdownLabel(step.title)}\n${metric.label} · $value',
        waitDuration: const Duration(milliseconds: 100),
        child: Semantics(
          selected: selected == i,
          button: true,
          child: InkWell(
            key: ValueKey('stage-point-$i'),
            onTap: () => select(i),
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
    );
  }
}

class _PlotPainter extends CustomPainter {
  _PlotPainter(
    this.series,
    this.selected,
    this.colors,
    this.accent,
    this.positions,
  );
  final PlanSeries series;
  final int selected;
  final SparkColors colors;
  final Color accent;
  final List<double> positions;
  static const top = 14.0, bottom = 178.0;

  double _y(num value) => bottom - series.y(value) * (bottom - top);

  @override
  void paint(Canvas canvas, Size size) {
    _axes(canvas, size.width);
    final points = <Offset>[];
    for (final (i, n) in series.values.indexed) {
      if (n != null) {
        points.add(Offset(positions[i], _y(n)));
      } else {
        _line(canvas, points);
        points.clear();
      }
    }
    _line(canvas, points);
    for (var y = top; y < bottom; y += 7) {
      canvas.drawLine(
        Offset(positions[selected], y),
        Offset(positions[selected], y + 3),
        Paint()..color = accent.withValues(alpha: .6),
      );
    }
    for (final (i, n) in series.values.indexed) {
      if (i != selected && n != null) _dot(canvas, i, n);
    }
    if (series.values[selected] case final n?) _dot(canvas, selected, n);
  }

  void _line(Canvas canvas, List<Offset> points) {
    if (points.length < 2) return;
    final path = Path()..addPolygon(points, false);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = colors.muted;
    canvas.drawPath(path, stroke);
    canvas.save();
    final rect = Rect.fromLTRB(0, top, positions[selected], bottom);
    canvas.clipRect(rect.inflate(.5));
    final area = Path.from(path)
      ..lineTo(points.last.dx, bottom)
      ..lineTo(points.first.dx, bottom)
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            accent.withValues(alpha: .26),
            accent.withValues(alpha: .015),
          ],
        ).createShader(rect),
    );
    canvas.drawPath(
      path,
      stroke
        ..color = accent
        ..strokeWidth = 2.2,
    );
    canvas.restore();
  }

  void _dot(Canvas canvas, int index, num n) {
    final point = Offset(positions[index], _y(n));
    final color = index <= selected ? accent : colors.muted;
    final on = index == selected;
    final paint = Paint()..color = colors.surface;
    if (on)
      canvas.drawCircle(
        point,
        11,
        Paint()..color = color.withValues(alpha: .25),
      );
    canvas.drawCircle(point, on ? 8 : 3.5, paint);
    canvas.drawCircle(
      point,
      on ? 8 : 3.5,
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = color,
    );
    if (!on) return;
    canvas.save();
    canvas.translate(point.dx, point.dy);
    canvas.rotate(math.pi / 4);
    canvas.drawRect(
      const Rect.fromLTWH(-3.4, -3.4, 6.8, 6.8),
      paint..style = PaintingStyle.fill,
    );
    canvas.restore();
  }

  void _axes(Canvas canvas, double width) {
    final grid = Paint()..color = colors.line;
    for (final n in series.ticks) {
      final y = _y(n);
      canvas.drawLine(
        Offset(ProgressionPlot._left, y),
        Offset(width - ProgressionPlot._right, y),
        grid,
      );
      _text(
        canvas,
        _compact(n),
        Offset(ProgressionPlot._left - 7, y),
        right: true,
      );
    }
    var last = -100.0;
    for (final (i, x) in positions.indexed) {
      final on = i == selected;
      if (!on && (x - last < 30 || (x - positions[selected]).abs() < 30))
        continue;
      _text(canvas, '${series.labels[i]}', Offset(x, 196), active: on);
      last = x;
    }
  }

  String _compact(num value) {
    if (value >= 1000000) return '${formatStat(value / 1000000)}м';
    if (value >= 1000) return '${formatStat(value / 1000)}к';
    if (value > 0 && value < .01) return value.toStringAsExponential(0);
    return formatStat(value);
  }

  void _text(
    Canvas canvas,
    String label,
    Offset point, {
    bool right = false,
    bool active = false,
  }) {
    final text = TextPainter(
      text: TextSpan(
        text: label,
        style: TextStyle(
          fontFamily: 'Nunito Sans',
          fontSize: 11,
          color: active ? accent : colors.muted,
          fontWeight: active ? FontWeight.w800 : FontWeight.w500,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    text.paint(
      canvas,
      point - Offset(right ? text.width : text.width / 2, text.height / 2),
    );
    text.dispose();
  }

  @override
  bool shouldRepaint(_PlotPainter old) =>
      old.series != series ||
      old.selected != selected ||
      old.colors.theme != colors.theme;
}
