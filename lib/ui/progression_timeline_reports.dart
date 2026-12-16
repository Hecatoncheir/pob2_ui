import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/build_charts.dart';
import '../domain/build_report.dart';
import '../domain/progression_comparison.dart';
import '../domain/tree_progression.dart';
import 'core/app_text.dart';
import 'core/motion.dart';
import 'core/ui_translation.dart';
import 'progression_charts.dart';

typedef ProgressionReportsLoader =
    Future<({BuildReport current, List<BuildReport> stages})> Function(
      List<TreeProgressionStep>,
    );

class ProgressionTimelineReports extends StatefulWidget {
  const ProgressionTimelineReports({
    super.key,
    required this.steps,
    required this.load,
    required this.source,
    required this.enabled,
    required this.builder,
    required this.title,
    this.selected,
  });

  final String title;
  final int? selected;
  final List<TreeProgressionStep> steps;
  final ProgressionReportsLoader? load;
  final BuildReport? source;
  final bool enabled;
  final Widget Function(
    Map<Object, List<ProgressionHighlight>> summaries,
    Widget? status,
  )
  builder;

  @override
  State<ProgressionTimelineReports> createState() =>
      _ProgressionTimelineReportsState();
}

class _ProgressionTimelineReportsState
    extends State<ProgressionTimelineReports> {
  Future<
    ({
      Map<Object, List<ProgressionHighlight>> highlights,
      List<BuildCharts> charts,
    })
  >?
  _result;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void didUpdateWidget(ProgressionTimelineReports oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_changed(oldWidget)) _result = null;
    if (_result == null) _refresh();
  }

  bool _changed(ProgressionTimelineReports old) =>
      old.source != widget.source ||
      (old.load == null) != (widget.load == null) ||
      !listEquals(
        old.steps.map(_snapshot).toList(),
        widget.steps.map(_snapshot).toList(),
      );

  Object _snapshot(TreeProgressionStep step) => (
    step.identity,
    step.level,
    step.allocation,
    step.skills,
    step.equipment,
    Object.hashAllUnordered(step.nodes),
  );

  void _refresh() {
    final load = widget.load;
    final steps = widget.steps;
    if (!widget.enabled || load == null || steps.isEmpty) return;
    _result = load(steps).then((result) {
      if (steps.length != result.stages.length) {
        throw const FormatException('Получены отчёты не для всех этапов');
      }
      return (
        highlights: {
          for (var index = 1; index < steps.length; index++)
            steps[index].identity: progressionHighlights(
              result.stages[index - 1],
              result.stages[index],
            ),
        },
        charts: result.stages.map(BuildCharts.new).toList(),
      );
    });
  }

  void _open(List<BuildCharts> reports) {
    final steps = widget.steps;
    final next = steps.indexWhere((s) => !s.completed);
    sparkDialog<void>(
      context,
      ProgressionCharts(
        title: widget.title,
        steps: steps,
        reports: reports,
        initial: widget.selected ?? (next < 0 ? steps.length - 1 : next),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_result == null) return widget.builder(const {}, null);
    return FutureBuilder(
      future: _result,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return widget.builder(
            const {},
            TextButton.icon(
              onPressed: null,
              icon: const SizedBox.square(
                dimension: 14,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              label: const AppText('Расчёт этапов…'),
            ),
          );
        }
        if (snapshot.hasError) {
          return widget.builder(
            const {},
            TextButton.icon(
              onPressed: widget.enabled ? () => setState(_refresh) : null,
              icon: const Icon(Icons.refresh, size: 16),
              label: const AppText('Повторить расчёт этапов'),
            ),
          );
        }
        final data = snapshot.requireData;
        return widget.builder(
          data.highlights,
          TextButton.icon(
            key: const Key('progression-charts'),
            onPressed: widget.enabled ? () => _open(data.charts) : null,
            icon: const Icon(Icons.show_chart, size: 18),
            label: const AppText('Графики'),
          ),
        );
      },
    );
  }
}

class ProgressionTimelineHighlights extends StatelessWidget {
  const ProgressionTimelineHighlights(this.values, {super.key});

  final List<ProgressionHighlight> values;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 2,
    children: [for (final value in values) _highlight(context, value)],
  );

  Widget _highlight(BuildContext context, ProgressionHighlight value) {
    final (:metric, :delta) = value;
    final colors = Theme.of(context).colorScheme;
    final label = translateUi(context, statLabel(metric));
    final suffix = metric.endsWith('Resist') || metric == 'BlockChance'
        ? ' %'
        : '';
    return Text(
      '$label ${delta > 0 ? '+' : ''}${formatStat(delta, suffix: suffix)}',
      style: Theme.of(context).textTheme.bodySmall
          ?.copyWith(color: delta > 0 ? colors.secondary : colors.error),
    );
  }
}
