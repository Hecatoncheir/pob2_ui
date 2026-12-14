import 'dart:math' as math;
import 'dart:ui';

/// Общая геометрия для дерева, его подсветки и мини-карты.
class TreeLink {
  TreeLink(this.start, this.end, this.sweep) {
    final delta = end - start;
    if (sweep == 0 || delta == Offset.zero) {
      bounds = Rect.fromPoints(start, end);
      return;
    }
    // Центр окружности лежит на перпендикуляре к середине хорды.
    final normal = Offset(-delta.dy, delta.dx);
    final center = start + delta / 2 + normal / (2 * math.tan(sweep / 2));
    final radius = start - center;
    _circle = Rect.fromCircle(center: center, radius: radius.distance);
    _angle = radius.direction;
    // Дуга может быть видна, даже когда оба её конца за экраном.
    final rise = delta.distance * math.tan(sweep.abs() / 4) / 2;
    bounds = Rect.fromPoints(start, end).inflate(rise);
  }

  final Offset start, end;
  final double sweep;
  late final Rect bounds;
  Rect? _circle;
  late final double _angle;

  void draw(Canvas canvas, Paint pen) {
    if (_circle case final circle?) {
      canvas.drawArc(circle, _angle, sweep, false, pen);
    } else {
      canvas.drawLine(start, end, pen);
    }
  }

  void appendTo(Path path) {
    if (_circle case final circle?) {
      path.addArc(circle, _angle, sweep);
    } else {
      path.moveTo(start.dx, start.dy);
      path.lineTo(end.dx, end.dy);
    }
  }
}
