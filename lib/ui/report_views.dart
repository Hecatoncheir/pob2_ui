import 'upgrade_panel.dart';
import 'core/dialog_close_button.dart';
import 'core/app_text.dart';
import 'core/markdown_label.dart';

import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/build_report.dart';
import 'core/motion.dart';
import 'core/panels.dart';
import 'core/spark_art.dart';
import 'core/spark_theme.dart';
import 'shell_bloc.dart';
import 'resistance_table.dart';
import 'resource_table.dart';
import 'calculation_diagnostics.dart';
import 'formula_details.dart';
import 'rotation_details.dart';
import 'combat_log.dart';
import 'build_charts.dart';
import 'storm_rotation.dart';
import 'character_tables.dart';
import 'modifier_sources.dart';
import 'workshop_cubit.dart';
import 'core/frosted_surface.dart';

class StatisticsPanel extends StatelessWidget {
  const StatisticsPanel({super.key, required this.model, required this.shell});
  final WorkshopCubit model;
  final ShellBloc shell;
  @override
  Widget build(BuildContext context) {
    final report = model.state.report!;
    return SurfacePanel(
      padding: EdgeInsets.zero,
      showBorder: false,
      child: Stack(
        children: [
          Positioned.fill(
            top: 8,
            child: ScrollConfiguration(
              behavior: ScrollConfiguration.of(context)
                  .copyWith(scrollbars: false),
              child: ListView(
                key: const Key('statistics-scroll'),
                padding: const EdgeInsets.fromLTRB(18, 60, 18, 18),
                children: [
                  SkillSelectors(model: model),
                  const Divider(height: 22),
                  _PrimaryStat(report),
                  const SizedBox(height: 16),
                  BlocBuilder<ShellBloc, ShellState>(
                    bloc: shell,
                    builder: (context, state) => Wrap(
                      spacing: 12,
                      runSpacing: 18,
                      children: state.pins
                          .map(
                            (key) =>
                                SizedBox(width: 112, child: _Stat(report, key)),
                          )
                          .toList(),
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (model.state.document!.stale)
                    AppText(
                      'Предыдущий расчёт',
                      style: TextStyle(
                        color: Spark.of(context).danger,
                        fontSize: 11,
                      ),
                    ),
                  WarningButton(report: report),
                  const SizedBox(height: 12),
                  ...statGroups.entries.map(
                    (group) => _StatGroup(report, group.key, group.value),
                  ),
                  const SizedBox(height: 16),
                  if (report.stats.containsKey('CommonPointsLimit')) ...[
                    PanelExpansionTile(
                      title: 'Очки дерева',
                      children: [PointTable(report.stats)],
                    ),
                    const SizedBox(height: 16),
                  ],
                  const DotLabel('Расчёт на Go · данные GGG'),
                ],
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: FrostedSurface(
              key: const Key('statistics-header'),
              showShadow: false,
              backgroundOpacity: .65,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(18),
              ),
              border: const Border(),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _InspectorHeading(model: model, shell: shell),
                  Divider(
                    height: 1,
                    thickness: 1,
                    color: Spark.of(context).line,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InspectorHeading extends StatelessWidget {
  const _InspectorHeading({required this.model, required this.shell});
  final WorkshopCubit model;
  final ShellBloc shell;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(18, 12, 8, 4),
    child: Row(
      children: [
        const Expanded(
          child: AppText(
            'Показатели',
            style: TextStyle(
              fontFamily: 'Nunito',
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
        ),
        ArtIconButton(
          'settings',
          label: 'Закрепить показатели',
          onPressed: () => _pins(context, shell),
        ),
        ArtIconButton(
          'refresh',
          label: 'Пересчитать на Go',
          onPressed: model.state.busy ? null : model.refreshReport,
        ),
      ],
    ),
  );
  void _pins(BuildContext context, ShellBloc shell) => sparkDialog<void>(
    context,
    AlertDialog(
      title: const AppText('Важные показатели'),
      content: SizedBox(
        width: 330,
        child: SingleChildScrollView(
          child: BlocBuilder<ShellBloc, ShellState>(
            bloc: shell,
            builder: (context, state) => Column(
              mainAxisSize: MainAxisSize.min,
              children: statGroups.values
                  .expand((group) => group.entries)
                  .map(
                    (entry) => CheckboxListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: AppText(entry.value),
                      value: state.pins.contains(entry.key),
                      onChanged: (_) =>
                          shell.add(StatisticPinToggled(entry.key)),
                    ),
                  )
                  .toList(),
            ),
          ),
        ),
      ),
      actions: [const DialogCloseButton(label: 'Готово')],
    ),
  );
}

class SkillSelectors extends StatelessWidget {
  const SkillSelectors({super.key, required this.model});
  final WorkshopCubit model;
  @override
  Widget build(BuildContext context) => _Selector(
    model: model,
    control: 'skills',
    data: model.state.report!.skillSelector,
    label: 'Основное умение',
  );
}

class _Selector extends StatelessWidget {
  const _Selector({
    required this.model,
    required this.control,
    required this.data,
    required this.label,
  });
  final WorkshopCubit model;
  final String control;
  final JsonMap data;
  final String label;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      AppText(label, style: Theme.of(context).textTheme.bodySmall),
      const SizedBox(height: 4),
      _options(),
    ],
  );

  Widget _options() {
    final entries = jsonRows(data['entries']);
    if (entries.isEmpty)
      return const AppText(
        'Умение не выбрано',
        style: TextStyle(fontWeight: FontWeight.w700),
      );
    if (entries.length == 1)
      return MarkdownLabel(
        '${entries.single['label']}',
        game: true,
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
      );
    final choose = model.mainSkillEditor();
    return DropdownButton<int>(
      key: ValueKey('main-skill-$control'),
      value: data['selected'] as int?,
      isExpanded: true,
      isDense: true,
      underline: const SizedBox(),
      icon: const SparkArt('icons/chevron', width: 14),
      items: entries
          .map(
            (entry) => DropdownMenuItem(
              value: entry['id'] as int,
              child: MarkdownLabel(
                '${entry['label']}',
                game: true,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ),
          )
          .toList(),
      onChanged: model.state.busy || data['enabled'] != true
          ? null
          : (id) => choose(control, id!),
    );
  }
}

class _PrimaryStat extends StatelessWidget {
  const _PrimaryStat(this.report);

  (String, String) _baseValues(JsonMap stats, String? damage) {
    if (stats.containsKey('ShieldArmour')) {
      return (
        'Средний урон щитом',
        formatStat(stats['AverageDamage'], fractionDigits: 2),
      );
    }
    if (stats.containsKey('ZombieLimit')) {
      return ('Базовый предел зомби', formatStat(stats['ZombieLimit']));
    }
    if (damage == null && stats.containsKey('DotDPS')) {
      return (
        'Постепенный урон в секунду',
        formatStat(stats['DotDPS'], fractionDigits: 2),
      );
    }
    if (stats.containsKey('WeaponPhysicalMin')) {
      return (
        'Физический урон оружия',
        '${formatStat(stats['WeaponPhysicalMin'])}–${formatStat(stats['WeaponPhysicalMax'])}',
      );
    }
    if (damage == null)
      return ('Очки дерева', formatStat(stats['PassivePoints']));
    final upper = damage.replaceFirst('.min', '.max');
    return (
      'Базовый урон камня',
      '${formatStat(stats[damage])}–${formatStat(stats[upper])}',
    );
  }

  final BuildReport report;
  @override
  Widget build(BuildContext context) {
    if (!report.stats.containsKey('TotalDPS') &&
        !report.stats.containsKey('FullDPS')) {
      final stats = report.stats;
      final damage = stats.keys
          .where((key) => key.startsWith('base.') && key.endsWith('.min'))
          .firstOrNull;
      final (label, value) = _baseValues(stats, damage);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText(label, style: Theme.of(context).textTheme.bodySmall),
          AppText(value, style: Spark.mono.copyWith(fontSize: 28)),
          if (stats['HitDPS'] case final num dps)
            AppText(
              'DPS одного попадания · '
              "${stats['EstimatedHitChance'] is num ? '≈ ' : ''}"
              '${formatStat(dps, fractionDigits: 2)}',
            )
          else if (damage != null)
            const AppText(
              'Укажите время применения на вкладке «Условия».',
              style: TextStyle(fontSize: 11),
            ),
          if (stats['DotDPS'] case final num dot when damage != null)
            AppText(
              'Постепенный урон в секунду · ${formatStat(dot, fractionDigits: 2)}',
            ),
          if (stats['ManaCost'] case final num mana)
            AppText('Расход маны · ${formatStat(mana)}'),
          if (report.rotationHint case final String hint)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: AppText(
                hint,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            )
          else
            const AppText('Частичный расчёт', style: TextStyle(fontSize: 11)),
        ],
      );
    }
    final key = report.stats.containsKey('FullDPS') ? 'FullDPS' : 'TotalDPS';
    return InkWell(
      onTap: () => statDetails(context, report, key),
      borderRadius: BorderRadius.circular(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText(statLabel(key), style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 6),
          SoftSwitch(
            child: AppText(
              '≈ ${formatStat(report.stats[key], fractionDigits: 2)}',
              key: ValueKey(report.stats[key]),
              style: Spark.mono.copyWith(fontSize: 34, letterSpacing: -1.5),
            ),
          ),
          AppText(
            report.estimated
                ? 'Урон в секунду · оценка по одной цели'
                : 'Урон в секунду · одна цель · частичный расчёт',
            style: TextStyle(color: Spark.of(context).muted, fontSize: 10),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.report, this.stat);
  final BuildReport report;
  final String stat;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () => statDetails(context, report, stat),
    borderRadius: BorderRadius.circular(8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText(statLabel(stat), style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 4),
        AppText(
          formatStat(report.stats[stat]),
          style: Spark.mono.copyWith(fontSize: 18),
        ),
      ],
    ),
  );
}

void statDetails(BuildContext context, BuildReport report, String key) =>
    sparkDialog<void>(
      context,
      AlertDialog(
        title: AppText(statLabel(key)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppText(
              formatStat(report.stats[key]),
              style: Spark.mono.copyWith(fontSize: 32),
            ),
            const SizedBox(height: 16),
            const AppText('Значение из текущего отчёта движка Go.'),
            const SizedBox(height: 8),
            AppText(
              key,
              style: Spark.mono.copyWith(
                fontSize: 12,
                color: Spark.of(context).muted,
              ),
            ),
          ],
        ),
        actions: [const DialogCloseButton(label: 'Закрыть')],
      ),
    );

bool _showStat(BuildReport report, String key, bool showTable) {
  if (showTable && resourceStats.containsKey(key)) return false;
  if (key == 'EvasionAfterHit') {
    return report.stats[key] is num &&
        report.stats[key] != report.stats['Evasion'];
  }
  return !skillDetails.containsKey(key) || report.stats.containsKey(key);
}

List<Widget> _statRows(BuildReport report, Map<String, String> entries) {
  if (entries.containsKey('FireResist') &&
      report.stats.containsKey('FireResistTotal')) {
    return [ResistanceTable(report.stats)];
  }
  if (entries.containsKey('Armour') && report.stats.containsKey('ArmourBase')) {
    return [
      DefenceTable(report.stats),
      if (_showStat(report, 'EvasionAfterHit', false))
        StatRow(
          report: report,
          stat: 'EvasionAfterHit',
          label: statLabel('EvasionAfterHit'),
        ),
      if (report.stats['EnemyLevel'] is num) EncounterTable(report.stats),
      if (report.stats['EstimatedHitTaken'] is num)
        IncomingHitTable(report.stats),
      if (report.stats['EnemyLevel'] == null)
        for (final key in ['EffectiveHitPool', 'BlockChance'])
          StatRow(report: report, stat: key, label: statLabel(key)),
    ];
  }
  final showTable =
      entries.containsKey('Life') && report.stats.containsKey('LifeReserved');
  return [
    if (showTable) ResourceTable(report.stats),
    if (entries.containsKey('FullDPS')) ...[
      if (report.stats['SkillPartDPS'] is num)
        const Padding(
          padding: EdgeInsets.only(bottom: 8),
          child: AppText(
            'DPS выбранной части показывает урон при длительном применении без пауз из-за нехватки ресурсов. DPS ротации учитывает все включённые группы, задержки и расход ресурсов за выбранное время.',
          ),
        ),
      ChargeTable(report.stats),
      if (report.stats['EnemyLeechResistance'] is num) LeechTable(report.stats),
    ],
    if (entries.containsKey('FullDPS') &&
        (report.stats['DPSGroups'] as num? ?? 0) > 1)
      for (final group in report.groups)
        if (report.stats['Group${group['id']}DPS'] is num)
          StatRow(
            report: report,
            stat: 'Group${group['id']}DPS',
            label:
                "${plainMarkdownLabel(group['label'].toString())} · вклад в DPS",
          ),
    for (final entry in entries.entries)
      if (_showStat(report, entry.key, showTable))
        StatRow(report: report, stat: entry.key, label: entry.value),
  ];
}

class _StatGroup extends StatelessWidget {
  const _StatGroup(this.report, this.title, this.entries);
  final BuildReport report;
  final String title;
  final Map<String, String> entries;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: PanelExpansionTile(
      key: PageStorageKey('stat-group-$title'),
      title: title,
      children: _statRows(report, entries),
    ),
  );
}

class StatRow extends StatelessWidget {
  const StatRow({
    super.key,
    required this.report,
    required this.stat,
    required this.label,
  });
  final BuildReport report;
  final String stat, label;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        Expanded(
          child: AppText(
            label,
            style: TextStyle(color: Spark.of(context).muted, fontSize: 12),
          ),
        ),
        AppText(
          formatStat(
            report.stats[stat],
            suffix: stat.endsWith('Resist') ? ' %' : '',
            fractionDigits:
                stat.endsWith('DPS') ||
                    stat.endsWith('Average') ||
                    stat.endsWith('PerSecond') ||
                    skillDetails.containsKey(stat) ||
                    stat == 'AverageDamage'
                ? 2
                : null,
          ),
          style: Spark.mono.copyWith(fontSize: 12),
        ),
      ],
    ),
  );
}

class WarningButton extends StatelessWidget {
  const WarningButton({super.key, required this.report});
  final BuildReport report;
  @override
  Widget build(BuildContext context) => TextButton.icon(
    style: TextButton.styleFrom(
      foregroundColor: report.warnings.isEmpty
          ? Spark.of(context).green
          : Spark.of(context).danger,
      padding: EdgeInsets.zero,
      alignment: Alignment.centerLeft,
    ),
    onPressed: () => showWarnings(context, report),
    icon: SparkArt(
      'icons/${report.warnings.isEmpty ? 'check' : 'info'}',
      width: 16,
      color: report.warnings.isEmpty
          ? Spark.of(context).green
          : Spark.of(context).danger,
    ),
    label: AppText(
      report.estimated
          ? 'Полнота расчёта · оценка'
          : 'Предупреждения · ${report.warnings.length}',
      style: const TextStyle(fontSize: 11),
    ),
  );
}

void showWarnings(BuildContext context, BuildReport report) =>
    sparkDialog<void>(
      context,
      AlertDialog(
        title: const AppText('Полнота расчёта'),
        content: SizedBox(
          width: 560,
          height: 560,
          child: CalculationDiagnostics(report),
        ),
        actions: [const DialogCloseButton(label: 'Закрыть')],
      ),
    );

class CalculationsView extends StatelessWidget {
  const CalculationsView({
    super.key,
    required this.report,
    required this.model,
  });
  final BuildReport report;
  final WorkshopCubit model;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => ListView(
      padding: const EdgeInsets.all(22),
      children: [
        const SectionHeading(
          'Расчёты',
          subtitle: 'Показатели текущего состояния сборки',
        ),
        if (report.raw case {
          'dataLeague': final String league,
          'clientBuild': final String build,
        })
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: AppText(
              'Данные расчёта · $league · Steam $build',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        EncounterSummary(report),
        ReportCharts(report),
        RotationDetails(report),
        CombatLog(report),
        UpgradePanel(model, report, key: ObjectKey(report)),
        FormulaDetails(report),
        if (report.stats['StormTrials'] is num)
          Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: StormRotation(report),
          ),
        if (report.character['rotationPriority'] is int)
          _skillOption(
            'rotation_priority',
            'Приоритет в ротации (1 — первый)',
            report.groupSettingSelector('rotationPriority'),
          ),
        if (report.character['minionCount'] is int) ...[
          _skillOption(
            'minion_count',
            'Приспешников в группе',
            report.groupSettingSelector('minionCount'),
          ),
          _skillOption(
            'minion_level',
            'Уровень приспешников',
            report.groupSettingSelector('minionLevel'),
          ),
        ],
        if (report.skillPartSelector.isNotEmpty)
          _skillOption('parts', 'Часть умения', report.skillPartSelector),
        if (report.skillStatSetSelector.isNotEmpty)
          _skillOption(
            'statSets',
            'Вариант умения',
            report.skillStatSetSelector,
          ),
        Wrap(
          spacing: 20,
          runSpacing: 20,
          children: [
            if (report.stats.containsKey('CommonPointsLimit'))
              SizedBox(
                width: constraints.maxWidth < 360
                    ? constraints.maxWidth - 44
                    : 300,
                child: SurfacePanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppText(
                        'Очки дерева',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 14),
                      PointTable(report.stats),
                    ],
                  ),
                ),
              ),
            ...statGroups.entries.map(
              (group) => SizedBox(
                width: constraints.maxWidth < 360
                    ? constraints.maxWidth - 44
                    : 300,
                child: _CalculationGroup(
                  report: report,
                  title: group.key,
                  entries: group.value,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        WarningButton(report: report),
        if (report.raw['modifiers'] is List) ModifierSources(report),
        ExpansionTile(
          title: const AppText('Все показатели Go'),
          children: report.stats.entries
              .map(
                (entry) => ListTile(
                  dense: true,
                  title: AppText(
                    entry.key,
                    style: Spark.mono.copyWith(fontSize: 11),
                  ),
                  trailing: AppText(
                    '${entry.value}',
                    style: Spark.mono.copyWith(fontSize: 11),
                  ),
                ),
              )
              .toList(),
        ),
        ExpansionTile(
          title: const AppText('Исходный отчёт'),
          children: [
            SelectableText(
              const JsonEncoder.withIndent('  ').convert(report.raw),
              style: Spark.mono.copyWith(fontSize: 10),
            ),
          ],
        ),
      ],
    ),
  );

  Widget _skillOption(String control, String label, JsonMap data) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Align(
      alignment: Alignment.centerLeft,
      child: SizedBox(
        width: 300,
        child: _Selector(
          model: model,
          control: control,
          data: data,
          label: label,
        ),
      ),
    ),
  );
}

class _CalculationGroup extends StatelessWidget {
  const _CalculationGroup({
    required this.report,
    required this.title,
    required this.entries,
  });
  final BuildReport report;
  final String title;
  final Map<String, String> entries;
  @override
  Widget build(BuildContext context) => SurfacePanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 14),
        ..._statRows(report, entries),
      ],
    ),
  );
}
