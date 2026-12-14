import 'package:material_ui/material_ui.dart';

import '../domain/build_report.dart';
import 'core/app_text.dart';
import 'core/panels.dart';

class FormulaDetails extends StatelessWidget {
  const FormulaDetails(this.report, {super.key});
  final BuildReport report;

  @override
  Widget build(BuildContext context) {
    final package = jsonMap(report.raw['rulePackage']);
    if (package.isEmpty) return const SizedBox.shrink();
    final details = jsonRows(report.raw['formulaDetails']);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: PanelExpansionTile(
        title: 'Формулы расчёта',
        children: [
          Wrap(
            spacing: 8,
            children: [
              AppText(
                package['builtin'] == true
                    ? 'Встроенный пакет'
                    : 'Пользовательский пакет',
              ),
              AppText('YAML · ${package['version']}', localize: false),
            ],
          ),
          if (package['sha256'] case final String hash)
            SelectableText(
              'SHA-256 · $hash',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          if (package['warning'] case final String warning)
            AppText(
              warning,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          for (final detail in details) _Formula(detail),
        ],
      ),
    );
  }
}

class _Formula extends StatelessWidget {
  const _Formula(this.detail);
  final JsonMap detail;

  String _label(String stat) {
    if (stat.endsWith('Uncapped')) {
      final name = resistanceStats[stat.replaceFirst('Uncapped', '')];
      if (name != null) return '$name · до ограничения';
    }
    return switch (stat) {
      'EstimatedKillSeconds' => 'Ожидаемое время боя, с',
      'EffectiveAccuracy' => 'Меткость на дистанции',
      'EstimatedHitChance' => 'Расчётный шанс попадания, %',
      'CritChance' => 'Подтверждённый шанс крита, %',
      _ => resistanceStats[stat] ?? resourceStats[stat] ?? statLabel(stat),
    };
  }

  @override
  Widget build(BuildContext context) {
    final stat = detail['stat'] as String;
    final inputs = jsonMap(detail['inputs']);
    final steps = jsonRows(detail['steps']);
    if (steps.isEmpty) return const SizedBox.shrink();
    final suffix = stat.contains('Resist') ? '%' : '';
    final amount = formatStat(
      steps.last['value'],
      suffix: suffix,
      fractionDigits: 2,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(height: 24),
        Wrap(
          spacing: 12,
          alignment: WrapAlignment.spaceBetween,
          children: [
            AppText(
              _label(stat),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            AppText(
              amount,
              localize: false,
              style: TextStyle(color: Theme.of(context).colorScheme.primary),
            ),
          ],
        ),
        const SizedBox(height: 4),
        SelectableText(
          [
            inputs.entries.map((e) => '${e.key} = ${e.value}').join('   ·   '),
            for (final step in steps) ...[
              if (step['when'] case final String condition) 'when  $condition',
              "${step['id']} = ${step['formula']} = ${step['value']}",
            ],
          ].join('\n'),
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(fontFamily: 'monospace'),
        ),
      ],
    );
  }
}
