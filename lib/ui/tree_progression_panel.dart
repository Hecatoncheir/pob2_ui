import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/build_report.dart';
import '../domain/progression_comparison.dart';
import '../domain/tree_geometry.dart';
import '../domain/tree_progression.dart';
import 'core/app_text.dart';
import 'core/markdown_document.dart';
import 'core/markdown_editor.dart';
import 'core/markdown_label.dart';
import 'core/motion.dart';
import 'core/ui_translation.dart';
import 'progression_apply_dialog.dart';
import 'progression_comparison_bloc.dart';
import 'progression_node_order_dialog.dart';
import 'progression_plan_actions.dart';
import 'progression_shopping_dialog.dart';
import 'progression_tasks.dart';
import 'progression_timeline_reports.dart';
import 'tree_progression_bloc.dart';

typedef ProgressionApplication = ({
  ProgressionComparisonBloc comparison,
  Future<void> Function(Set<ProgressionPart>) apply,
});

class TreeProgressionPanel extends StatelessWidget {
  const TreeProgressionPanel({
    super.key,
    required this.nodes,
    required this.enabled,
    required this.onFocus,
    required this.onCapture,
    required this.createApplication,
    required this.createComparison,
    this.createRemaining,
    this.loadReports,
    this.buildTitle,
    this.report,
    this.findPath,
    this.onPath,
    this.search,
  });

  final Map<int, TreeNode> nodes;
  final bool enabled;
  final ValueChanged<int> onFocus;
  final Future<TreeProgressionStep?> Function() onCapture;
  final ProgressionApplication Function(TreeProgressionStep) createApplication;
  final ProgressionComparisonBloc Function(
    TreeProgressionStep, {
    TreeProgressionStep? baseline,
  })
  createComparison;
  final ProgressionComparisonBloc Function(TreeProgressionStep)?
  createRemaining;
  final ProgressionReportsLoader? loadReports;
  final String? buildTitle;
  final BuildReport? report;
  final Future<List<int>> Function(int)? findPath;
  final void Function(int, List<int>)? onPath;
  final void Function(BuildContext, String, String?)? search;

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<TreeProgressionBloc, TreeProgressionState>(
        buildWhen: (before, after) =>
            before.steps != after.steps ||
            before.selected != after.selected ||
            before.ready != after.ready ||
            before.error != after.error ||
            before.view.following != after.view.following ||
            before.view.visible != after.view.visible,
        builder: (context, state) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _header(context, state),
            Expanded(
              child: ProgressionTimelineReports(
                title: buildTitle ?? report?.name ?? 'Сборка',
                selected: state.selected,
                steps: state.steps,
                load: loadReports,
                source: report,
                enabled: enabled && state.view.visible,
                builder: (summaries, status) =>
                    _timeline(context, state, summaries, status),
              ),
            ),
          ],
        ),
      );

  Widget _header(BuildContext context, TreeProgressionState state) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 4, 6, 0),
    child: Row(
      children: [
        const Expanded(
          child: AppText(
            'План прокачки',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        if (state.selected case final index?) ...[
          IconButton(
            tooltip: translateUi(context, 'Изменить этап'),
            onPressed: enabled
                ? () => _edit(context, state.steps[index])
                : null,
            icon: const Icon(Icons.edit_outlined, size: 18),
          ),
          IconButton(
            tooltip: translateUi(context, 'Удалить этап'),
            onPressed: enabled
                ? () => context.read<TreeProgressionBloc>().add(
                    TreeProgressionRemoved(state.steps[index]),
                  )
                : null,
            icon: const Icon(Icons.delete_outline, size: 18),
          ),
        ],
        IconButton(
          tooltip: translateUi(context, 'Сохранить этап'),
          onPressed: state.ready && enabled ? () => _record(context) : null,
          icon: const Icon(Icons.add, size: 20),
        ),
      ],
    ),
  );

  Widget _timeline(
    BuildContext context,
    TreeProgressionState state,
    Map<Object, List<ProgressionHighlight>> summaries,
    Widget? summaryStatus,
  ) {
    final next = state.steps.where((step) => !step.completed).firstOrNull;
    final nextKey = GlobalKey();
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (state.steps.isNotEmpty) _following(context, state, next, nextKey),
          if (summaryStatus != null) summaryStatus,
          for (var index = 0; index < state.steps.length; index++)
            _step(
              context,
              state,
              index,
              identical(state.steps[index], next) ? nextKey : null,
              summaries[state.steps[index].identity] ?? const [],
            ),
          _status(context, state),
        ],
      ),
    );
  }

  Widget _following(
    BuildContext context,
    TreeProgressionState state,
    TreeProgressionStep? next,
    GlobalKey nextKey,
  ) {
    final plan = context.read<TreeProgressionBloc>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          dense: true,
          title: const AppText('Режим прохождения'),
          value: state.view.following,
          onChanged: (value) =>
              plan.add(TreeProgressionFollowingChanged(value)),
        ),
        if (state.view.following)
          next == null
              ? const AppText('Все этапы завершены')
              : _followActions(context, plan, state.steps, next, nextKey),
      ],
    );
  }

  Widget _followActions(
    BuildContext context,
    TreeProgressionBloc plan,
    List<TreeProgressionStep> steps,
    TreeProgressionStep next,
    GlobalKey nextKey,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _nextStage(plan, next, nextKey),
      if (createRemaining != null)
        TextButton.icon(
          key: const Key('progression-remaining'),
          onPressed: enabled ? () => _remaining(context, next) : null,
          icon: const Icon(Icons.checklist, size: 18),
          label: const AppText('Что осталось до следующего этапа?'),
        ),
      if (next.keyNodes.where((id) => nodes[id]?.allocated == false).firstOrNull
          case final id?)
        _nextPath(context, next, id),
      if (loadReports != null)
        TextButton.icon(
          key: const Key('progression-shopping'),
          onPressed: enabled ? () => _shopping(context, steps) : null,
          icon: const Icon(Icons.shopping_bag_outlined, size: 18),
          label: const AppText('Список покупок'),
        ),
      const SizedBox(height: 8),
    ],
  );

  Widget _nextPath(BuildContext context, TreeProgressionStep step, int id) =>
      ListTile(
        contentPadding: EdgeInsets.zero,
        dense: true,
        leading: const Icon(Icons.route_outlined, size: 18),
        title: const AppText('Путь к следующему узлу'),
        subtitle: AppText(nodes[id]!.name, game: true),
        onTap: enabled && findPath != null
            ? () => _showPath(context, step, id)
            : null,
      );

  Future<void> _showPath(
    BuildContext context,
    TreeProgressionStep step,
    int id,
  ) async {
    List<int> path;
    try {
      path = await findPath!(id);
    } catch (_) {
      path = const [];
    }
    if (!context.mounted) return;
    if (path.isEmpty) {
      _pathNotice(context, 'Путь к узлу не найден');
      return;
    }
    if (path.any(
      (id) => !step.nodes.contains(id) && nodes[id]?.allocated == false,
    )) {
      _pathNotice(context, 'Путь проходит через узлы вне этапа');
    }
    onPath?.call(id, path);
  }

  void _pathNotice(BuildContext context, String text) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: AppText(text)));

  Future<void> _remaining(
    BuildContext context,
    TreeProgressionStep step,
  ) async {
    final id = await sparkDialog<int>(
      context,
      BlocProvider(
        create: (_) => createRemaining!(step),
        child: ProgressionApplyDialog(step.parts, nodes, remaining: step),
      ),
    );
    if (id != null && context.mounted) onFocus(id);
  }

  Future<void> _shopping(
    BuildContext context,
    List<TreeProgressionStep> steps,
  ) => sparkDialog<void>(
    context,
    ProgressionShoppingDialog(
      steps.where((step) => !step.completed).toList(),
      loadReports!,
      search,
    ),
  );

  Widget _nextStage(
    TreeProgressionBloc plan,
    TreeProgressionStep step,
    GlobalKey nextKey,
  ) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: const Icon(Icons.arrow_downward, size: 18),
    title: const AppText('Следующий этап'),
    subtitle: ProgressionStageName(step),
    onTap: () {
      plan.add(TreeProgressionSelected(step));
      final target = nextKey.currentContext;
      if (target != null) Scrollable.ensureVisible(target);
    },
  );

  Widget _status(BuildContext context, TreeProgressionState state) {
    if (state.error case final error?) {
      return AppText(
        error,
        style: TextStyle(color: Theme.of(context).colorScheme.error),
      );
    }
    if (state.ready && state.steps.isEmpty) {
      return const AppText('Выберите узлы и сохраните первый этап.');
    }
    return const SizedBox.shrink();
  }

  Widget _step(
    BuildContext context,
    TreeProgressionState state,
    int index,
    Key? nextKey,
    List<ProgressionHighlight> highlights,
  ) {
    final step = state.steps[index];
    final selected = state.selected == index;
    return _ProgressionMilestone(
      key: nextKey ?? ValueKey(step.identity),
      level: step.level,
      title: step.title,
      first: index == 0,
      last: index == state.steps.length - 1,
      selected: selected,
      completed: state.view.following && step.completed,
      onTap: () => context.read<TreeProgressionBloc>().add(
        TreeProgressionSelected(selected ? null : step),
      ),
      changes: selected ? _details(context, state, index) : null,
      highlights: highlights,
    );
  }

  Widget _details(BuildContext context, TreeProgressionState state, int index) {
    final step = state.steps[index];
    final note = step.note;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (note.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 3, 4, 8),
            child: MarkdownDocument(note, compact: true),
          ),
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _stepActions(context, state.steps, step),
        ),
        if (state.view.following) _checklist(context, step),
        _changes(context, state.steps, index),
      ],
    );
  }

  Widget _stepActions(
    BuildContext context,
    List<TreeProgressionStep> steps,
    TreeProgressionStep step,
  ) => Wrap(
    spacing: 2,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      FilledButton.tonalIcon(
        key: const Key('apply-progression-stage'),
        onPressed: enabled ? () => _apply(context, step) : null,
        icon: const Icon(Icons.check, size: 18),
        label: const AppText('Применить этап'),
      ),
      IconButton(
        tooltip: translateUi(context, 'Обновить этап из сборки'),
        onPressed: enabled ? () => _update(context, step) : null,
        icon: const Icon(Icons.sync, size: 18),
      ),
      if (step.nodes.isNotEmpty)
        IconButton(
          key: const Key('progression-node-order'),
          tooltip: translateUi(context, 'Порядок ключевых узлов'),
          onPressed: enabled ? () => _editOrder(context, step) : null,
          icon: const Icon(Icons.format_list_numbered, size: 18),
        ),
      if (steps.length > 1)
        IconButton(
          tooltip: translateUi(context, 'Сравнить с другим этапом'),
          onPressed: enabled ? () => _compare(context, step, steps) : null,
          icon: const Icon(Icons.compare_arrows, size: 18),
        ),
    ],
  );

  Widget _checklist(BuildContext context, TreeProgressionStep step) {
    final plan = context.read<TreeProgressionBloc>();
    return Column(
      children: [
        for (var index = 0; index < step.tasks.length; index++)
          _task(plan, step, index),
        CheckboxListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          title: const AppText('Этап завершён'),
          value: step.completed,
          onChanged: enabled
              ? (done) => plan.add(
                  TreeProgressionUpdated(
                    step,
                    (saved) => saved.withProgress(completed: done),
                  ),
                )
              : null,
        ),
      ],
    );
  }

  Widget _task(TreeProgressionBloc plan, TreeProgressionStep step, int index) {
    final task = step.tasks[index];
    return CheckboxListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      title: MarkdownLabel(task.text),
      value: task.done,
      onChanged: enabled
          ? (done) => plan.add(
              TreeProgressionUpdated(step, (saved) {
                if (index >= saved.tasks.length ||
                    saved.tasks[index].text != task.text) {
                  return saved;
                }
                final tasks = [...saved.tasks];
                tasks[index] = (text: task.text, done: done == true);
                return saved.withProgress(tasks: tasks);
              }),
            )
          : null,
    );
  }

  Widget _changes(
    BuildContext context,
    List<TreeProgressionStep> steps,
    int index,
  ) {
    final (:added, :removed) = treeProgressionChange(steps, index);
    if (added.isEmpty && removed.isEmpty) {
      return const AppText('Узлы без изменений');
    }
    final colors = Theme.of(context).colorScheme;
    final plan = context.read<TreeProgressionBloc>();
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final id in added)
          _nodeChip(plan, id, Icons.add, colors.secondary),
        for (final id in removed)
          _nodeChip(plan, id, Icons.remove, colors.error),
      ],
    );
  }

  Widget _nodeChip(
    TreeProgressionBloc plan,
    int id,
    IconData icon,
    Color color,
  ) {
    final node = nodes[id];
    return MouseRegion(
      onEnter: node == null
          ? null
          : (_) => plan.add(TreeProgressionNodeHovered(id)),
      onExit: node == null
          ? null
          : (_) => plan.add(const TreeProgressionNodeHovered(null)),
      child: ActionChip(
        avatar: Icon(icon, size: 16, color: color),
        label: AppText(
          node?.name ?? '$id',
          game: true,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        onPressed: node == null ? null : () => onFocus(id),
      ),
    );
  }

  Future<void> _record(BuildContext context) async {
    final captured = await onCapture();
    if (captured == null || !context.mounted) return;
    final result = await sparkDialog<_EditedStage>(
      context,
      _ProgressionStepDialog(captured),
    );
    if (result == null || !context.mounted) return;
    context.read<TreeProgressionBloc>().add(
      TreeProgressionRecorded(
        captured.withProgress(details: result.details, tasks: result.tasks),
      ),
    );
  }

  Future<void> _apply(BuildContext context, TreeProgressionStep step) async {
    final application = createApplication(step);
    final parts = await sparkDialog<Set<ProgressionPart>>(
      context,
      BlocProvider(
        create: (_) => application.comparison,
        child: ProgressionApplyDialog(step.parts, nodes),
      ),
    );
    if (parts != null && context.mounted) await application.apply(parts);
  }

  Future<void> _edit(BuildContext context, TreeProgressionStep step) async {
    final result = await sparkDialog<_EditedStage>(
      context,
      _ProgressionStepDialog(step, heading: 'Изменить этап'),
    );
    if (result == null || !context.mounted) return;
    context.read<TreeProgressionBloc>().add(
      TreeProgressionEdited(step, result.details, tasks: result.tasks),
    );
  }

  Future<void> _editOrder(
    BuildContext context,
    TreeProgressionStep step,
  ) async {
    final order = await sparkDialog<List<int>>(
      context,
      ProgressionNodeOrderDialog(step, nodes),
    );
    if (order == null || !context.mounted) return;
    context.read<TreeProgressionBloc>().add(
      TreeProgressionUpdated(
        step,
        (saved) => saved.withProgress(keyNodes: order),
      ),
    );
  }

  Future<void> _compare(
    BuildContext context,
    TreeProgressionStep step,
    List<TreeProgressionStep> steps,
  ) async {
    final baseline = await chooseProgressionBaseline(context, step, steps);
    if (baseline == null || !context.mounted) return;
    await sparkDialog<void>(
      context,
      BlocProvider(
        create: (_) => createComparison(step, baseline: baseline),
        child: ProgressionApplyDialog(
          step.parts,
          nodes,
          stages: (before: baseline, after: step),
        ),
      ),
    );
  }

  Future<void> _update(BuildContext context, TreeProgressionStep step) async {
    final current = await onCapture();
    if (current == null || !context.mounted) return;
    final parts = await sparkDialog<Set<ProgressionPart>>(
      context,
      UpdateProgressionPartsDialog(current.parts),
    );
    if (parts == null || !context.mounted) return;
    context.read<TreeProgressionBloc>().add(
      TreeProgressionUpdated(
        step,
        (saved) => saved.withPartsFrom(current, parts),
      ),
    );
  }
}

class _ProgressionMilestone extends StatelessWidget {
  const _ProgressionMilestone({
    super.key,
    required this.level,
    required this.title,
    required this.first,
    required this.last,
    required this.selected,
    required this.completed,
    required this.onTap,
    this.changes,
    required this.highlights,
  });

  static const _axisCenter = 9.0;
  static const _rowCenter = 22.0;
  static const _inset = 28.0;

  final int level;
  final String title;
  final bool first, last, selected, completed;
  final VoidCallback onTap;
  final Widget? changes;
  final List<ProgressionHighlight> highlights;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final accent = colors.brightness == Brightness.dark
        ? colors.primary
        : colors.secondary;
    final rail = Color.lerp(colors.outline, colors.secondary, .45)!;
    final branch = selected ? accent : rail;
    return Stack(
      children: [
        if (!first) _rail(rail, top: 0, height: _rowCenter),
        if (!last) _rail(rail, top: _rowCenter, bottom: 0),
        PositionedDirectional(
          start: _axisCenter,
          top: _rowCenter - 1,
          width: _inset - _axisCenter,
          height: 2,
          child: ColoredBox(color: branch),
        ),
        PositionedDirectional(
          start: 0,
          top: 0,
          width: _inset,
          height: _rowCenter * 2,
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              excludeFromSemantics: true,
              onTap: onTap,
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: _marker(colors, branch),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsetsDirectional.only(start: _inset, bottom: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _label(colors, accent),
              if (changes case final details?)
                Padding(padding: const EdgeInsets.only(top: 5), child: details),
            ],
          ),
        ),
      ],
    );
  }

  Widget _rail(
    Color color, {
    required double top,
    double? height,
    double? bottom,
  }) => PositionedDirectional(
    start: _axisCenter - 1,
    top: top,
    height: height,
    bottom: bottom,
    width: 2,
    child: ColoredBox(color: color),
  );

  Widget _marker(ColorScheme colors, Color border) => Container(
    width: _axisCenter * 2,
    height: _axisCenter * 2,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: colors.surface,
      border: Border.all(color: border, width: 2),
    ),
    alignment: Alignment.center,
    child: completed
        ? Icon(Icons.check, size: 13, color: colors.secondary)
        : Container(
            width: selected ? 8 : 5,
            height: selected ? 8 : 5,
            decoration: BoxDecoration(shape: BoxShape.circle, color: border),
          ),
  );

  Widget _label(ColorScheme colors, Color accent) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(10),
      side: BorderSide(color: selected ? accent : colors.outline),
    );
    return Semantics(
      selected: selected,
      child: Material(
        color: selected
            ? Color.alphaBlend(accent.withValues(alpha: .12), colors.surface)
            : colors.surface,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: _rowCenter * 2),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _caption(colors, accent),
                    if (highlights.isNotEmpty)
                      ProgressionTimelineHighlights(highlights),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _caption(ColorScheme colors, Color accent) {
    final heading = TextStyle(
      fontWeight: FontWeight.w700,
      color: selected ? accent : colors.onSurface,
    );
    if (title.isEmpty) return AppText('Уровень $level', style: heading);
    return Wrap(
      spacing: 8,
      runSpacing: 2,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        MarkdownLabel(
          title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: heading,
        ),
        AppText(
          'Уровень $level',
          style: TextStyle(fontSize: 11, color: colors.onSurfaceVariant),
        ),
      ],
    );
  }
}

typedef _EditedStage = ({
  TreeProgressionDetails details,
  List<ProgressionTask> tasks,
});

class _ProgressionStepDialog extends StatefulWidget {
  const _ProgressionStepDialog(this.step, {this.heading = 'Сохранить этап'});
  final TreeProgressionStep step;
  final String heading;

  @override
  State<_ProgressionStepDialog> createState() => _ProgressionStepDialogState();
}

class _ProgressionStepDialogState extends State<_ProgressionStepDialog> {
  late final level = TextEditingController(
    text: '${widget.step.level.clamp(1, 100)}',
  );
  late final title = TextEditingController(text: widget.step.title);
  late final note = TextEditingController(text: widget.step.note);
  late final tasks = TextEditingController(
    text: formatProgressionTasks(widget.step.tasks),
  );
  final form = GlobalKey<FormState>();

  @override
  void dispose() {
    level.dispose();
    title.dispose();
    note.dispose();
    tasks.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: AppText(widget.heading),
    scrollable: true,
    content: SizedBox(
      width: 510,
      child: Form(
        key: form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              key: const Key('progression-level'),
              controller: level,
              autofocus: true,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(label: AppText('Уровень')),
              validator: _validateLevel,
              onFieldSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: (MediaQuery.sizeOf(context).height - 278).clamp(
                342.0,
                500.0,
              ),
              child: MarkdownEditor(preview: _preview, editor: _fields()),
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const AppText('Отмена'),
      ),
      FilledButton(onPressed: _submit, child: const AppText('Сохранить')),
    ],
  );

  Widget _fields() => Column(
    children: [
      TextFormField(
        key: const Key('progression-title'),
        controller: title,
        decoration: const InputDecoration(label: AppText('Название этапа')),
      ),
      const SizedBox(height: 12),
      Expanded(
        child: TextFormField(
          key: const Key('progression-note'),
          controller: note,
          expands: true,
          minLines: null,
          maxLines: null,
          textAlignVertical: TextAlignVertical.top,
          keyboardType: TextInputType.multiline,
          decoration: const InputDecoration(label: AppText('Заметка к этапу')),
        ),
      ),
      const SizedBox(height: 12),
      Expanded(
        child: TextFormField(
          key: const Key('progression-tasks'),
          controller: tasks,
          expands: true,
          minLines: null,
          maxLines: null,
          textAlignVertical: TextAlignVertical.top,
          keyboardType: TextInputType.multiline,
          decoration: const InputDecoration(
            isDense: true,
            label: AppText('Задачи этапа'),
            helper: AppText('Одна задача на строку'),
          ),
        ),
      ),
    ],
  );

  List<ProgressionTask> get _tasks =>
      parseProgressionTasks(tasks.text, widget.step.tasks);

  Widget _preview(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (title.text.trim().isNotEmpty) ...[
        MarkdownLabel(
          title.text.trim(),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 10),
      ],
      if (note.text.isNotEmpty) MarkdownDocument(note.text),
      for (final task in _tasks)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(
            children: [
              Icon(
                task.done ? Icons.check_box : Icons.check_box_outline_blank,
                color: task.done
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).colorScheme.onSurfaceVariant,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(child: MarkdownLabel(task.text)),
            ],
          ),
        ),
    ],
  );

  String? _validateLevel(String? value) {
    final level = int.tryParse(value ?? '');
    if (level != null && level >= 1 && level <= 100) return null;
    return translateUi(context, 'Введите уровень от 1 до 100');
  }

  void _submit() {
    if (form.currentState?.validate() != true) return;
    Navigator.pop<_EditedStage>(context, (
      details: (
        level: int.parse(level.text),
        title: title.text.trim(),
        note: note.text,
      ),
      tasks: _tasks,
    ));
  }
}
