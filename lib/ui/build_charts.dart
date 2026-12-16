import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../domain/build_charts.dart';
import '../domain/build_report.dart';
import 'core/app_text.dart';
import 'core/language_scope.dart';
import 'core/motion.dart';
import 'core/panels.dart';
import 'core/spark_theme.dart';

Color chartColor(BuildContext context, int index) {
  const dark = [
    0xfffac252,
    0xff84cdf6,
    0xff82ddaf,
    0xffef8969,
    0xffcea0eb,
    0xffd5c9b0,
  ];
  const light = [
    0xff9a5d00,
    0xff2072a3,
    0xff19764e,
    0xffb34529,
    0xff8653a9,
    0xff756b54,
  ];
  final palette = Theme.of(context).brightness == Brightness.dark
      ? dark
      : light;
  return Color(palette[index % palette.length]);
}

// Приглушённые оттенки Gruvbox. На светлой подложке берём более тёмную пару.
Color damageColor(BuildContext context, String id) {
  final (dark, light) = switch (id) {
    'Physical' => (0xfff2b66b, 0xffc7833c),
    'Fire' => (0xffee9181, 0xffce7465),
    'Cold' => (0xff9ec9cb, 0xff60979c),
    'Lightning' => (0xffefe396, 0xffb19b36),
    'Chaos' => (0xffd4a7c7, 0xffab79a3),
    _ => (0xffa89984, 0xff7c7061),
  };
  return Color(Theme.of(context).brightness == Brightness.dark ? dark : light);
}

class ReportCharts extends StatelessWidget {
  const ReportCharts(this.report, {super.key});
  final BuildReport report;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: PanelExpansionTile(
      title: 'Графики урона и сопротивлений',
      children: [ChartBreakdown(BuildCharts(report), detailed: true)],
    ),
  );
}

class ChartBreakdown extends StatelessWidget {
  const ChartBreakdown(
    this.data, {
    super.key,
    this.before,
    this.previousLabel,
    this.detailed = false,
    this.skillColors = const {},
  });
  final BuildCharts data;
  final BuildCharts? before;
  final String? previousLabel;
  final bool detailed;
  final Map<String, int> skillColors;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final damage = _damage(context);
      final defence = _defence(context);
      if (box.maxWidth < 690) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [damage, const SizedBox(height: 12), defence],
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: damage),
          const SizedBox(width: 12),
          Expanded(child: defence),
        ],
      );
    },
  );

  Widget _damage(BuildContext context) {
    final total = data.stats['FullDPS'];
    final previous = {
      for (final row in before?.skills ?? <DamageShare>[]) row.id: row.fraction,
    };
    return _card(context, Icons.bar_chart, 'Вклад в DPS', [
      if (data.skills.isEmpty)
        AppText(
          total == 0
              ? 'Урон за ротацию равен нулю'
              : 'Нет разбивки DPS по умениям',
        )
      else ...[
        if (detailed) _ring(context, total!),
        if (previous.isNotEmpty)
          AppText(
            'Доля урона · метка — $previousLabel',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        for (final (i, row) in data.skills.indexed)
          _share(
            context,
            row,
            chartColor(context, skillColors[row.id] ?? i),
            previous[row.id],
          ),
      ],
    ]);
  }

  Widget _ring(BuildContext context, num total) => Center(
    child: SizedBox.square(
      dimension: 132,
      child: CustomPaint(
        painter: _DamageRing([
          for (final (i, row) in data.skills.indexed)
            (row.fraction, chartColor(context, skillColors[row.id] ?? i)),
        ]),
        child: Padding(
          padding: const EdgeInsets.all(21),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AppText(
                'DPS ротации',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: AppText(
                  formatStat(total),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _share(
    BuildContext context,
    DamageShare row,
    Color color,
    double? previous,
  ) {
    final percent = formatStat(
      row.fraction * 100,
      fractionDigits: 1,
      suffix: ' %',
    );
    final name = translateGame(context, row.label);
    final old = previous == null
        ? ''
        : '\n$previousLabel · ${formatStat(previous * 100, fractionDigits: 1)} %';
    return Tooltip(
      key: ValueKey(row.id),
      message:
          '$name · ${formatStat(row.damage, fractionDigits: 2)} · $percent$old',
      child: _bar(
        context,
        name,
        formatStat(row.damage),
        percent,
        color,
        end: row.fraction,
        mark: previous,
      ),
    );
  }

  Widget _defence(BuildContext context) {
    final rows = data.resistances;
    final values = rows
        .expand((r) => [r.current, r.uncapped, r.maximum])
        .whereType<num>();
    final lo = values.fold<num>(-60, math.min);
    final hi = values.fold<num>(100, math.max);
    double position(num value) => (value - lo) / (hi - lo);
    return _card(context, Icons.shield_outlined, 'Сопротивления', [
      AppText(
        before == null
            ? 'Относительно предела, п. п.'
            : 'Относительно предела · было ($previousLabel) и стало, п. п.',
        style: Theme.of(context).textTheme.bodySmall,
      ),
      for (final (i, row) in rows.indexed)
        _resistance(context, row, before?.resistances[i].margin, position),
      if (detailed && data.hit.isNotEmpty) ...[
        const Divider(height: 26),
        AppText(
          'Средний удар основного умения по типам урона',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        for (final row in data.hit)
          _share(context, row, damageColor(context, row.id), null),
      ],
    ]);
  }

  Widget _resistance(
    BuildContext context,
    Resistance row,
    num? old,
    double Function(num) position,
  ) {
    final margin = row.margin;
    final delta = margin == null ? '—' : signedStat(margin);
    final value = row.current;
    final color = damageColor(context, row.element);
    final tip = [
      'До ограничения · ${formatStat(row.uncapped, suffix: ' %')}',
      'Предел · ${formatStat(row.maximum, suffix: ' %')}',
      if (row.penalty != null)
        'Штраф · ${formatStat(row.penalty, suffix: ' %')}',
    ];
    return Tooltip(
      message: tip.join('\n'),
      child: _bar(
        context,
        row.label,
        formatStat(value, suffix: ' %'),
        delta,
        color,
        previous: old,
        start: position(0),
        end: position(value ?? 0),
        extra: position(row.uncapped ?? value ?? 0),
        mark: row.maximum == null ? null : position(row.maximum!),
        negative: (margin ?? 0) < 0,
      ),
    );
  }

  Widget _bar(
    BuildContext context,
    String label,
    String value,
    String detail,
    Color color, {
    double start = 0,
    required double end,
    double? mark,
    double? extra,
    bool negative = false,
    num? previous,
  }) {
    final theme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: AppText(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12),
                ),
              ),
              const SizedBox(width: 6),
              AppText(value, style: theme.bodySmall),
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 62),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (previous != null) ...[
                      AppText(signedStat(previous), style: theme.bodySmall),
                      Icon(
                        Icons.arrow_forward,
                        size: 13,
                        color: Spark.of(context).muted,
                      ),
                    ],
                    AppText(
                      detail,
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: negative
                            ? Spark.of(context).danger
                            : Spark.of(context).ink,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          TweenAnimationBuilder<double>(
            tween: Tween(end: end),
            duration: motionDuration(context, milliseconds: 220),
            curve: Curves.easeOut,
            builder: (context, v, _) => CustomPaint(
              size: const Size(double.infinity, 10),
              painter: _Bar(Spark.of(context), color, start, v, extra, mark),
            ),
          ),
        ],
      ),
    );
  }

  Widget _card(
    BuildContext context,
    IconData icon,
    String title,
    List<Widget> children,
  ) => SurfacePanel(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(icon, size: 18, color: chartColor(context, 0)),
            const SizedBox(width: 8),
            Expanded(
              child: AppText(
                title,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ...children,
      ],
    ),
  );
}

class _Bar extends CustomPainter {
  _Bar(this.colors, this.color, this.start, this.end, this.extra, this.mark);
  final SparkColors colors;
  final Color color;
  final double start, end;
  final double? extra, mark;

  @override
  void paint(Canvas canvas, Size size) {
    void bar(double a, double b, Color fill) {
      final rect = Rect.fromLTRB(
        size.width * math.min(a, b),
        2,
        size.width * math.max(a, b),
        8,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(3)),
        Paint()..color = fill,
      );
    }

    void tick(double x, Color c) => canvas.drawLine(
      Offset(size.width * x, 0),
      Offset(size.width * x, 10),
      Paint()
        ..color = c
        ..strokeWidth = 1.5,
    );
    bar(0, 1, colors.line);
    if (extra != null) bar(start, extra!, color.withValues(alpha: .45));
    bar(start, end, color);
    if (start > 0) tick(start, colors.muted);
    if (mark != null) tick(mark!, colors.ink);
  }

  @override
  bool shouldRepaint(_Bar old) => true;
}

class _DamageRing extends CustomPainter {
  _DamageRing(this.slices);
  final List<(double, Color)> slices;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(9);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12;
    var angle = -math.pi / 2;
    for (final (fraction, color) in slices) {
      final sweep = fraction * math.pi * 2;
      final gap = slices.length == 1 ? 0.0 : math.min(.038, sweep * .1);
      canvas.drawArc(
        rect,
        angle + gap / 2,
        sweep - gap,
        false,
        paint..color = color,
      );
      angle += sweep;
    }
  }

  @override
  bool shouldRepaint(_DamageRing old) => true;
}
