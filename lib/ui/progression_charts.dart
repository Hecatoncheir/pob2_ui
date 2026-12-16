import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/build_charts.dart';
import '../domain/build_report.dart';
import '../domain/tree_progression.dart';
import 'build_charts.dart';
import 'core/app_text.dart';
import 'core/motion.dart';
import 'core/panels.dart';
import 'core/spark_theme.dart';
import 'progression_plot.dart';

typedef _Selection = ({int index, PlanMetric metric});

class _ChartSelection extends Cubit<_Selection> {
  _ChartSelection(int index, this.length)
    : super((index: index, metric: PlanMetric.dps));
  final int length;

  void select(int i) {
    if (i >= 0 && i < length) emit((index: i, metric: state.metric));
  }

  void showMetric(PlanMetric metric) =>
      emit((index: state.index, metric: metric));
}

class ProgressionCharts extends StatelessWidget {
  const ProgressionCharts({
    super.key,
    required this.title,
    required this.steps,
    required this.reports,
    required this.initial,
  });

  final String title;
  final List<TreeProgressionStep> steps;
  final List<BuildCharts> reports;
  final int initial;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => _ChartSelection(initial, steps.length),
    child: BlocBuilder<_ChartSelection, _Selection>(
      builder: (context, selection) {
        final controller = context.read<_ChartSelection>();
        final i = selection.index;
        return CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
                controller.select(i - 1),
            const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
                controller.select(i + 1),
          },
          child: Focus(
            autofocus: true,
            child: Dialog(
              backgroundColor: Spark.of(context).paper,
              insetPadding: const EdgeInsets.all(14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
                side: BorderSide(color: Spark.of(context).line),
              ),
              clipBehavior: Clip.antiAlias,
              child: SizedBox(
                width: 940,
                height: 776,
                child: LayoutBuilder(
                  builder: (context, box) => _contents(context, selection, box),
                ),
              ),
            ),
          ),
        );
      },
    ),
  );

  Widget _contents(
    BuildContext context,
    _Selection selection,
    BoxConstraints box,
  ) {
    final narrow = box.maxWidth < 560;
    final compact = narrow || box.maxHeight < 740;
    final gap = SizedBox(height: compact ? 6 : 11);
    final i = selection.index;
    final levels = [for (final step in steps) step.level];
    final series = PlanSeries(levels, reports, selection.metric);
    final byLevel = identical(series.labels, levels);
    final previous = _previousLabel(i, byLevel);
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: narrow ? 12 : 20,
        vertical: compact ? 10 : 20,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _header(context, i, narrow),
          gap,
          AppText(
            steps[i].title.isEmpty ? 'Этап ${i + 1}' : steps[i].title,
            localize: false,
            style: TextStyle(color: Spark.of(context).muted),
          ),
          gap,
          SurfacePanel(
            padding: EdgeInsets.symmetric(
              horizontal: narrow ? 10 : 16,
              vertical: compact ? 9 : 16,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _metrics(context, selection, narrow),
                ProgressionPlot(
                  series,
                  steps,
                  i,
                  context.read<_ChartSelection>().select,
                ),
                _axisLabels(context, byLevel, series, previous),
              ],
            ),
          ),
          gap,
          ChartBreakdown(
            reports[i],
            before: i == 0 ? null : reports[i - 1],
            previousLabel: previous,
            skillColors: _skillColors(),
          ),
          gap,
          _notes(context, reports[i]),
        ],
      ),
    );
  }

  String? _previousLabel(int index, bool byLevel) {
    if (index == 0) return null;
    return byLevel ? 'ур. ${steps[index - 1].level}' : 'этап $index';
  }

  Widget _axisLabels(
    BuildContext context,
    bool byLevel,
    PlanSeries series,
    String? previous,
  ) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    spacing: 12,
    children: [
      AppText(
        [
          byLevel ? 'Уровень' : 'Этап',
          if (series.logarithmic) 'DPS по лог. шкале',
        ].join(' · '),
        style: Theme.of(context).textTheme.bodySmall,
      ),
      if (previous != null)
        AppText(
          'Изменение с $previous',
          style: Theme.of(context).textTheme.bodySmall,
        ),
    ],
  );

  // При смене порядка по DPS цвет одного и того же умения сохраняется.
  Map<String, int> _skillColors() {
    final colors = <String, int>{};
    for (final row in reports.reversed.expand((stage) => stage.skills)) {
      colors.putIfAbsent(row.id, () => colors.length);
    }
    return colors;
  }

  Widget _header(BuildContext context, int i, bool narrow) => Column(
    children: [
      Row(
        children: [
          if (!narrow) ...[
            CircleAvatar(
              radius: 22,
              backgroundColor: chartColor(context, 1).withValues(alpha: .12),
              child: Icon(Icons.show_chart, color: chartColor(context, 1)),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  'План прокачки',
                  style: Theme.of(context).textTheme.labelSmall
                      ?.copyWith(letterSpacing: 1.4),
                ),
                AppText(
                  title,
                  localize: false,
                  style: Theme.of(context).textTheme.titleLarge,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (!narrow) _picker(context, i),
          IconButton(
            tooltip: 'Закрыть',
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close, size: 19),
          ),
        ],
      ),
      if (narrow) _picker(context, i),
    ],
  );

  Widget _picker(BuildContext context, int i) {
    final select = context.read<_ChartSelection>().select;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Spark.of(context).surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Spark.of(context).line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Предыдущий этап',
            onPressed: i == 0 ? null : () => select(i - 1),
            icon: const Icon(Icons.chevron_left),
          ),
          PopupMenuButton<int>(
            initialValue: i,
            onSelected: select,
            tooltip: 'Выбрать этап',
            itemBuilder: (context) => [
              for (final (j, step) in steps.indexed)
                PopupMenuItem(
                  value: j,
                  child: AppText(
                    '${j + 1}. Ур. ${step.level} · ${step.title}',
                    localize: false,
                  ),
                ),
            ],
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppText(
                  'Уровень ${steps[i].level}',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: chartColor(context, 0),
                  ),
                ),
                const Icon(Icons.expand_more, size: 18),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Следующий этап',
            onPressed: i == steps.length - 1 ? null : () => select(i + 1),
            icon: const Icon(Icons.chevron_right),
          ),
        ],
      ),
    );
  }

  Widget _metrics(BuildContext context, _Selection selection, bool narrow) =>
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final metric in PlanMetric.values)
            Expanded(child: _metric(context, selection, metric, narrow)),
        ],
      );

  Widget _metric(
    BuildContext context,
    _Selection selection,
    PlanMetric metric,
    bool narrow,
  ) {
    final i = selection.index;
    final active = metric == selection.metric;
    final now = reports[i].stats[metric.key];
    final before = i == 0 ? null : reports[i - 1].stats[metric.key];
    final colors = Spark.of(context);
    final delta = metric.change(now, before);
    final down = before != null && now != null && now < before;
    return Semantics(
      selected: active,
      button: true,
      child: InkWell(
        key: ValueKey('chart-${metric.key}'),
        onTap: () => context.read<_ChartSelection>().showMetric(metric),
        child: AnimatedContainer(
          duration: motionDuration(context, milliseconds: 180),
          padding: EdgeInsets.fromLTRB(narrow ? 3 : 10, 0, 3, 10),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: active ? chartColor(context, 0) : colors.line,
                width: 2,
              ),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: AppText(
                  metric.label,
                  style: TextStyle(
                    color: active ? chartColor(context, 0) : colors.muted,
                  ),
                ),
              ),
              Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: AppText(
                      metric.value(now),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  if (delta.isNotEmpty)
                    AppText(
                      delta,
                      style: TextStyle(
                        fontSize: 12,
                        color: down ? colors.danger : chartColor(context, 2),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _notes(BuildContext context, BuildCharts report) {
    final seconds = report.stats['RotationSeconds'];
    final penalty = report.elementalPenalty;
    final uniform = reports.every((r) => r.elementalPenalty == penalty);
    final style = Theme.of(context).textTheme.bodySmall;
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      spacing: 12,
      children: [
        AppText(
          [
            seconds == null ? 'Оценка' : 'Оценка за ${formatStat(seconds)} с',
            if (report.hasWarnings) 'есть предупреждения',
          ].join(' · '),
          style: style,
        ),
        if (penalty != null)
          AppText(
            'Штраф к стихиям ${formatStat(penalty)} %${uniform ? ' на всех этапах' : ''}',
            style: style,
          ),
      ],
    );
  }
}
