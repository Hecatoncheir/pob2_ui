import 'dart:math' as math;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/build_charts.dart';
import '../domain/build_report.dart';
import '../domain/combat_timeline.dart';
import 'build_charts.dart';
import 'core/app_text.dart';
import 'core/spark_theme.dart';

typedef _View = ({int zoom, double? time});

class _Cursor extends Cubit<_View> {
  _Cursor() : super((zoom: 1, time: null));

  void zoom(int factor) => emit((zoom: factor, time: null));
  void hover(double? at) => emit((zoom: state.zoom, time: at));
}

class CombatPlot extends StatelessWidget {
  const CombatPlot(this.data, this.second, this.select, {super.key});
  final CombatTimeline data;
  final int? second;
  final ValueChanged<int?> select;
  static const _damageHeight = 86.0;
  static const _actionsHeight = 28.0;
  static const _rowHeight = 40.0;
  static const _effectHeight = 24.0;
  static const _actions = {
    'use': ('Применение', 1),
    'hit': ('Попадание', 2),
    'trigger': ('Срабатывание', 4),
    'trap': ('Ловушка', 0),
    'summon': ('Призыв', 5),
    'skip': ('Нет ресурсов', 3),
  };

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => _Cursor(),
    child: BlocBuilder<_Cursor, _View>(
      buildWhen: (before, after) => before.zoom != after.zoom,
      builder: (context, view) {
        final cursor = context.read<_Cursor>();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _controls(context, cursor, view.zoom),
            if (data.totalByType.isNotEmpty) _damageLegend(context),
            Row(
              children: [
                SizedBox(
                  width: 103,
                  child: BlocBuilder<_Cursor, _View>(
                    builder: (context, state) {
                      final time =
                          state.time ??
                          (second == null ? data.seconds : data.end(second!));
                      return _labels(context, time, data.at(time));
                    },
                  ),
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, box) {
                      final width =
                          math.max(box.maxWidth, data.seconds * 8) * view.zoom;
                      return SingleChildScrollView(
                        primary: false,
                        scrollDirection: Axis.horizontal,
                        child: SizedBox(
                          width: width,
                          child: _plot(context, width, cursor),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _legend(context),
            if (data.probabilistic)
              AppText(
                'Тонкая полоса — возможное действие состояния. Вероятность указана для отдельной попытки.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            if (data.resources.isNotEmpty)
              AppText(
                'Ресурсы показаны на момент действия. У каждой строки своя шкала.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            const SizedBox(height: 8),
          ],
        );
      },
    ),
  );

  Widget _controls(BuildContext context, _Cursor cursor, int zoom) {
    final i = second;
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        AppText(
          i == null
              ? 'Пик за интервал · ${formatStat(data.peak)}'
              : '$i–${formatStat(data.end(i))} с · ${formatStat(data.damage[i])}',
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Уменьшить',
              icon: const Icon(Icons.remove, size: 16),
              onPressed: zoom == 1 ? null : () => cursor.zoom(zoom ~/ 2),
            ),
            AppText('×$zoom'),
            IconButton(
              tooltip: 'Увеличить',
              icon: const Icon(Icons.add, size: 16),
              onPressed: zoom == 4 ? null : () => cursor.zoom(zoom * 2),
            ),
            TextButton(
              onPressed: second == null ? null : () => select(null),
              child: const AppText('Все события'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _labels(BuildContext context, double time, JsonMap? event) {
    final bin = data.bin(time);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(context, 'Урон', formatStat(data.damage[bin]), 0, _damageHeight),
        _label(context, 'Действия', '', 5, _actionsHeight),
        for (final r in data.resources.keys)
          _label(
            context,
            r.charge == null ? r.label : 'Зар. · ${r.label}',
            formatStat(event == null ? null : r.read(event)),
            r.color,
            _rowHeight,
          ),
        for (final e in data.effects.keys)
          _label(context, _effectLabel(e, time), '', e.color, _effectHeight),
        _label(context, '${formatStat(time, fractionDigits: 2)} с', '', 5, 28),
      ],
    );
  }

  String _effectLabel(CombatCondition kind, double time) {
    final active = data.active(kind, time);
    if (active.isEmpty) return kind.label;
    return active.any((span) => span.chance == 1)
        ? '• ${kind.label}'
        : '${kind.label} ?';
  }

  Widget _label(
    BuildContext context,
    String label,
    String value,
    int color,
    double height,
  ) => SizedBox(
    height: height,
    child: Align(
      alignment: Alignment.centerLeft,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppText(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: chartColor(context, color),
              ),
            ),
            if (value.isNotEmpty)
              AppText(
                value,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
          ],
        ),
      ),
    ),
  );

  Widget _plot(BuildContext context, double width, _Cursor cursor) {
    final scale = width / data.seconds;
    return MouseRegion(
      onHover: (event) =>
          cursor.hover((event.localPosition.dx / scale).clamp(0, data.seconds)),
      onExit: (_) => cursor.hover(null),
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _bars(context),
              _actionsRow(context, scale),
              for (final row in data.resources.entries)
                CustomPaint(
                  size: const Size.fromHeight(_rowHeight),
                  painter: _ResourceLine(
                    row.value,
                    scale,
                    chartColor(context, row.key.color),
                    row.key.charge != null,
                  ),
                ),
              for (final row in data.effects.entries)
                _effects(context, row.key, row.value, scale),
              _axis(context, scale),
            ],
          ),
          if (second != null)
            Positioned(
              top: 0,
              bottom: 28,
              left: second! * scale,
              width: (data.end(second!) - second!) * scale,
              child: IgnorePointer(
                child: ColoredBox(
                  color: chartColor(context, 0).withValues(alpha: .10),
                ),
              ),
            ),
          Positioned.fill(
            bottom: 28,
            child: IgnorePointer(
              child: BlocBuilder<_Cursor, _View>(
                builder: (context, view) {
                  if (view.time == null) return const SizedBox.shrink();
                  return Align(
                    alignment: Alignment(2 * view.time! / data.seconds - 1, 0),
                    child: Container(width: 1, color: Spark.of(context).ink),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bars(BuildContext context) => SizedBox(
    height: _damageHeight,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, n) in data.damage.indexed)
          Expanded(
            flex: math.max(1, ((data.end(i) - i) * 1000).round()),
            child: _bar(context, i, n),
          ),
      ],
    ),
  );

  String _percent(DamageShare part) => part.fraction < .001
      ? '<0,1 %'
      : formatStat(part.fraction * 100, fractionDigits: 1, suffix: ' %');

  Widget _damageLegend(BuildContext context) {
    final i = second;
    final shares = i == null ? data.totalByType : data.breakdown[i];
    final percentages = {for (final p in shares) p.id: _percent(p)};
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Wrap(
        spacing: 16,
        runSpacing: 4,
        children: [
          for (final part in data.totalByType)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.square_rounded,
                  size: 12,
                  color: damageColor(context, part.id),
                ),
                const SizedBox(width: 5),
                AppText(
                  "${part.label} · ${percentages[part.id] ?? '0 %'}",
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(fontSize: 12),
                ),
              ],
            ),
        ],
      ),
    );
  }

  LinearGradient _gradient(BuildContext context, int index) {
    final parts = data.breakdown[index];
    final alpha = second == null || second == index ? 1.0 : .42;
    final colors = <Color>[];
    final stops = <double>[];
    var start = 0.0;
    for (final part in parts) {
      final color = damageColor(context, part.id);
      colors.add(
        color.withValues(alpha: alpha * (parts.length == 1 ? .42 : .76)),
      );
      colors.add(color.withValues(alpha: alpha));
      stops.add(start);
      start = (start + part.fraction).clamp(0, 1);
      stops.add(start);
    }
    return LinearGradient(
      begin: Alignment.bottomCenter,
      end: Alignment.topCenter,
      colors: colors,
      stops: stops,
    );
  }

  Widget _bar(BuildContext context, int index, num n) {
    final counts = data.counts[index] ?? const <String, int>{};
    return Tooltip(
      message: [
        '$index–${formatStat(data.end(index))} с · ${formatStat(n, fractionDigits: 2)}',
        for (final p in data.breakdown[index])
          '${p.label} · ${formatStat(p.damage, fractionDigits: 2)} · ${_percent(p)}',
        for (final e in counts.entries)
          '${_actions[e.key]?.$1 ?? 'Действие'} · ${e.value}',
      ].join('\n'),
      child: InkWell(
        key: ValueKey('combat-bin-$index'),
        onTap: () => select(second == index ? null : index),
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 1),
            height: data.peak == 0 ? 0 : _damageHeight * n / data.peak,
            decoration: BoxDecoration(
              gradient: n > 0 ? _gradient(context, index) : null,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(4),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _actionsRow(BuildContext context, double scale) => CustomPaint(
    size: const Size.fromHeight(_actionsHeight),
    painter: _ActionTicks(data.events, scale, {
      for (final e in _actions.entries) e.key: chartColor(context, e.value.$2),
    }),
  );

  Widget _axis(BuildContext context, double scale) {
    final interval = math.max(1, (30 / scale).ceil());
    return SizedBox(
      height: 28,
      child: Stack(
        children: [
          for (var i = 0; i < data.seconds - 28 / scale; i += interval)
            Positioned(
              left: i * scale,
              top: 3,
              child: AppText(
                '$i',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          Positioned(
            right: 0,
            top: 3,
            child: AppText(
              '${formatStat(data.seconds)} с',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }

  Widget _effects(
    BuildContext context,
    CombatCondition kind,
    List<EffectSpan> spans,
    double scale,
  ) => SizedBox(
    height: _effectHeight,
    child: Stack(
      children: [
        for (final e in spans)
          Positioned(
            top: e.chance == 1 ? 8 : 10,
            height: e.chance == 1 ? 8 : 4,
            left: e.start * scale,
            width: math.max(1, (e.end - e.start) * scale),
            child: Tooltip(
              message:
                  '${kind.label} · ${formatStat(e.start, fractionDigits: 2)}–${formatStat(e.end, fractionDigits: 2)} с · ${formatStat(e.chance * 100, fractionDigits: 1)} %',
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  color: chartColor(
                    context,
                    kind.color,
                  ).withValues(alpha: .35 + .65 * e.chance),
                ),
              ),
            ),
          ),
      ],
    ),
  );

  Widget _legend(BuildContext context) {
    final kinds = data.events.map((e) => e['kind']).toSet();
    return Wrap(
      spacing: 14,
      runSpacing: 4,
      children: [
        for (final e in _actions.entries.where((e) => kinds.contains(e.key)))
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.circle,
                size: 8,
                color: chartColor(context, e.value.$2),
              ),
              const SizedBox(width: 5),
              AppText(e.value.$1, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
      ],
    );
  }
}

class _ActionTicks extends CustomPainter {
  _ActionTicks(this.events, this.scale, this.colors);
  final List<JsonMap> events;
  final double scale;
  final Map<String, Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (final e in events) {
      final color = colors[e['kind']];
      if (color == null) continue;
      final x = (e['at'] as num) * scale;
      final y = e['kind'] == 'use' ? 6.0 : 16.0;
      canvas.drawLine(Offset(x, y), Offset(x, y + 6), paint..color = color);
    }
  }

  @override
  bool shouldRepaint(_ActionTicks old) =>
      events != old.events ||
      scale != old.scale ||
      colors['use'] != old.colors['use'];
}

class _ResourceLine extends CustomPainter {
  _ResourceLine(this.points, this.scale, this.color, this.stepped);
  final List<ResourcePoint> points;
  final double scale;
  final Color color;
  final bool stepped;

  @override
  void paint(Canvas canvas, Size size) {
    final low = points.map((p) => p.value).reduce(math.min);
    final high = points.map((p) => p.value).reduce(math.max);
    final path = Path();
    double? previous;
    for (final point in points) {
      final x = point.at * scale;
      final y = high == low
          ? size.height / 2
          : size.height -
                6 -
                (size.height - 12) * (point.value - low) / (high - low);
      if (previous == null) {
        path.moveTo(x, y);
      } else if (stepped) {
        path.lineTo(x, previous);
      }
      path.lineTo(x, y);
      canvas.drawCircle(Offset(x, y), 1.6, Paint()..color = color);
      previous = y;
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(_ResourceLine old) =>
      points != old.points || color != old.color || scale != old.scale;
}
