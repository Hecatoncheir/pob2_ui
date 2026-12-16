import 'dart:math' as math;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/engine_session.dart';
import 'comparison_bar.dart';
import 'core/app_text.dart';
import 'core/language_scope.dart';
import 'core/motion.dart';
import 'core/spark_theme.dart';
import 'skill_group_cubit.dart';
import 'skill_support_comparison_cubit.dart';
import 'workshop_cubit.dart';

Future<bool> showSkillSupportComparison(
  BuildContext context,
  WorkshopCubit model,
  SkillGroupCubit editor, {
  WorkshopSkillSource? draftSource,
}) async {
  final source = model.skillSupportSource;
  if (source == null || editor.state.supportTarget?.enabled != true)
    return false;
  final comparison = SkillSupportComparisonCubit(
    model,
    editor,
    draftSource ?? source,
  );
  try {
    final applied = await sparkDialog<bool>(
      context,
      _SupportComparisonDialog(comparison),
      barrierDismissible: false,
    );
    return applied == true;
  } finally {
    await comparison.close();
  }
}

class _SupportComparisonDialog extends StatefulWidget {
  const _SupportComparisonDialog(this.comparison);

  final SkillSupportComparisonCubit comparison;

  @override
  State<_SupportComparisonDialog> createState() =>
      _SupportComparisonDialogState();
}

class _SupportComparisonDialogState extends State<_SupportComparisonDialog> {
  String _search = '';
  bool _bestFirst = true;
  SkillSupportComparisonCubit get comparison => widget.comparison;

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<SkillSupportComparisonCubit, SkillSupportComparisonState>(
        bloc: comparison,
        builder: (context, state) => PopScope(
          canPop: !state.applying,
          child: AlertDialog(
            insetPadding: const EdgeInsets.all(14),
            title: const AppText('Сравнение поддержек'),
            content: SizedBox(
              width: 820,
              height: (MediaQuery.sizeOf(context).height * .62).clamp(250, 550),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppText(comparison.target.gem.name, game: true),
                  const SizedBox(height: 8),
                  if (state.loading || state.applying)
                    const LinearProgressIndicator(),
                  if (state.error case final error?)
                    AppText(
                      error,
                      style: TextStyle(color: Spark.of(context).danger),
                    ),
                  const SizedBox(height: 12),
                  Expanded(child: _panels(state)),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: state.applying ? null : () => Navigator.pop(context),
                child: const AppText('Закрыть'),
              ),
            ],
          ),
        ),
      );

  Widget _panels(SkillSupportComparisonState state) => LayoutBuilder(
    builder: (context, constraints) {
      final candidates = _candidates(context, state);
      final results = _results(state);
      if (constraints.maxWidth >= 560) {
        return Row(
          children: [
            Expanded(child: candidates),
            const SizedBox(width: 16),
            Expanded(child: results),
          ],
        );
      }
      return Column(
        children: [
          Expanded(child: candidates),
          Expanded(child: results),
        ],
      );
    },
  );

  Widget _candidates(BuildContext context, SkillSupportComparisonState state) {
    final gems = comparison.catalog.where((gem) {
      final selected = state.selected.contains(gem.id);
      return selected ||
          (gem.support &&
              state.choices.contains(gem.id) &&
              '${gem.name} ${translateGame(context, gem.name)}'
                  .toLowerCase()
                  .contains(_search));
    }).toList();
    return Column(
      children: [
        TextField(
          key: const Key('comparison-support-search'),
          onChanged: (value) =>
              setState(() => _search = value.trim().toLowerCase()),
          decoration: const InputDecoration(label: AppText('Найти поддержку')),
        ),
        const SizedBox(height: 6),
        AppText('${state.selected.length} / 8'),
        Expanded(
          child: ListView.builder(
            key: ValueKey(_search),
            itemCount: gems.length,
            itemBuilder: (context, index) {
              final gem = gems[index];
              final selected = state.selected.contains(gem.id);
              return CheckboxListTile(
                key: ValueKey('compare-choice-${gem.id}'),
                dense: true,
                value: selected,
                onChanged:
                    state.canSelect && (selected || state.selected.length < 8)
                    ? (_) => comparison.toggle(gem.id)
                    : null,
                title: AppText(gem.name, game: true),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _results(SkillSupportComparisonState state) {
    final result = state.result;
    if (result == null) {
      return Center(
        child: AppText(
          state.loading ? 'Расчёт…' : 'Выберите поддержки для сравнения',
        ),
      );
    }
    final maxDelta = result.results
        .where((row) => row.error == null)
        .map((row) => row.delta?.abs() ?? 0.0)
        .fold<double>(0, math.max);
    return ListView(
      key: const Key('support-comparison-results'),
      children: [
        AppText('Исходный DPS: ${_number(result.before)}'),
        AppText(
          'Ревизия ${result.revision}',
          key: const Key('support-comparison-revision'),
        ),
        DropdownButton<bool>(
          key: const Key('support-comparison-order'),
          isExpanded: true,
          value: _bestFirst,
          items: const [
            DropdownMenuItem(
              value: true,
              child: AppText('В начале — наибольший прирост DPS'),
            ),
            DropdownMenuItem(
              value: false,
              child: AppText('В порядке выбора камней'),
            ),
          ],
          onChanged: (value) {
            if (value != null) setState(() => _bestFirst = value);
          },
        ),
        for (final row in orderedSupportResults(
          result.results,
          bestFirst: _bestFirst,
        ))
          _result(row, state.applying, maxDelta),
      ],
    );
  }

  Widget _result(EngineSupportVariant row, bool applying, double maxDelta) {
    final title = comparison.catalog
        .where((gem) => gem.id == row.id)
        .firstOrNull;
    return ListTile(
      key: ValueKey('compare-result-${row.id}'),
      contentPadding: EdgeInsets.zero,
      title: AppText(title?.name ?? row.id, game: true),
      subtitle: row.error != null
          ? AppText(row.error!)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppText(
                  [
                    'DPS ${_number(row.after)} (${_delta(row.delta)})',
                    ...row.warnings,
                  ].join('\n'),
                ),
                if (maxDelta > 0 && row.delta != null)
                  ComparisonBar(row.delta! / maxDelta),
              ],
            ),
      trailing: row.error == null
          ? TextButton(
              key: ValueKey('apply-compared-support-${row.id}'),
              onPressed: applying ? null : () => _apply(row.id),
              child: const AppText('Применить'),
            )
          : null,
    );
  }

  Future<void> _apply(String id) async {
    if (await comparison.apply(id) && mounted) Navigator.pop(context, true);
  }

  String _number(double? value) => value?.toStringAsFixed(2) ?? '—';
  String _delta(double? value) =>
      value != null && value > 0 ? '+${_number(value)}' : _number(value);
}
