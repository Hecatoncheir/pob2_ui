import 'package:material_ui/material_ui.dart';

import '../domain/build_report.dart';
import 'core/app_text.dart';
import 'core/markdown_label.dart';
import 'core/panels.dart';
import 'core/spark_theme.dart';

class StormRotation extends StatelessWidget {
  const StormRotation(this.report, {super.key});
  final BuildReport report;
  JsonMap get stats => report.stats;

  String _count(Object? value) => formatStat(
    value,
    fractionDigits: value is num && value != value.truncate() ? 2 : 0,
  );

  @override
  Widget build(BuildContext context) => SurfacePanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 16,
          runSpacing: 6,
          children: [
            AppText(
              'Ротация за ${formatStat(stats["RotationSeconds"])} с',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            AppText(
              '≈ ${formatStat(stats["FullDPS"], fractionDigits: 2)} DPS',
              style: Spark.mono.copyWith(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        AppText(
          'Одна цель · среднее за ${formatStat(stats["StormTrials"])} боёв',
          style: TextStyle(color: Spark.of(context).muted),
        ),
        const SizedBox(height: 16),
        LayoutBuilder(builder: (context, box) => _table(context, box.maxWidth)),
        const SizedBox(height: 12),
        Wrap(
          spacing: 18,
          runSpacing: 6,
          children: [
            for (final entry in const {
              'LivingLightningDPS': 'Живая молния, DPS',
              'StaticShocksDPS': 'Статический шок, DPS',
              'PeakOrbs': 'Сфер одновременно',
              'UnleashRepeats': 'Повторов',
              'OrbDischarges': 'Разрядов сфер',
              'LightningExposurePct': 'Снижение сопротивления, %',
              'InfusedArcs': 'Цепей с насыщением',
              'RotationShockUptimePct': 'Шок, % времени',
              'ExposureUptimePct': 'Восприимчивость, % времени',
            }.entries)
              if (stats[entry.key] is num)
                AppText('${entry.value}  ${_count(stats[entry.key])}'),
          ],
        ),
        if (stats.containsKey('LivingLightningDPS') ||
            stats.containsKey('StaticShocksDPS'))
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: AppText(
              'Урон поддержек входит в DPS своей группы.',
              style: TextStyle(color: Spark.of(context).muted),
            ),
          ),
        if (stats.containsKey('StaticShocksDPS') &&
            stats['TargetElectrocutionThreshold'] == null &&
            stats['TargetEnemyAilmentThreshold'] == null &&
            report.config['electrocutionThreshold'] == null &&
            report.config['enemyAilmentThreshold'] == null &&
            report.config['shockChance'] == null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: AppText(
              'Для «Статического шока» задайте во вкладке «Условия» порог состояний, шанс шока или порог электризации. Шок от сферы не запускает поддержку другого умения.',
              style: TextStyle(color: Spark.of(context).muted),
            ),
          ),
      ],
    ),
  );

  Widget _table(BuildContext context, double width) {
    final wide = width >= 520;
    final header = TextStyle(color: Spark.of(context).muted, fontSize: 12);
    final columns = [
      'Умение',
      if (wide) 'Ур.',
      if (width >= 380) 'Применения',
      if (wide) 'Попадания',
      'DPS',
    ];
    return Table(
      columnWidths: {
        for (int i = 1; i < columns.length; i++)
          i: FixedColumnWidth(columns[i] == 'Ур.' ? 44 : 98),
      },
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      border: TableBorder(
        horizontalInside: BorderSide(color: Spark.of(context).line),
      ),
      children: [
        TableRow(
          children: [
            for (final col in columns)
              Padding(
                padding: const EdgeInsets.only(bottom: 7),
                child: AppText(
                  col,
                  style: header,
                  textAlign: col == columns.first
                      ? TextAlign.left
                      : TextAlign.right,
                ),
              ),
          ],
        ),
        for (final group in report.groups)
          if (stats['Group${group['id']}DPS'] is num)
            _skill(_label(group), 'Group${group['id']}', width),
        if (stats['ChoirBoltDPS'] is num)
          _skill('Хор бури · Разряд', 'ChoirBolt', width),
      ],
    );
  }

  String _label(JsonMap group) {
    final label = group['label']?.toString().trim() ?? '';
    if (label.isNotEmpty) return plainMarkdownLabel(label);
    final gem = jsonRows(group['gems']).firstOrNull;
    return gem?['name']?.toString() ?? 'Умение ${group["id"]}';
  }

  TableRow _skill(String label, String prefix, double width) {
    final automatic = stats.containsKey('${prefix}TriggeredCasts');
    return TableRow(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: AppText(automatic ? '$label · авто' : label),
        ),
        if (width >= 520) _value('${prefix}Level'),
        if (width >= 380) _value('${prefix}Uses'),
        if (width >= 520) _value('${prefix}Hits'),
        _value('${prefix}DPS', dps: true),
      ],
    );
  }

  Widget _value(String key, {bool dps = false}) => AppText(
    dps
        ? formatStat(stats[key] ?? 0, fractionDigits: 2)
        : _count(stats[key] ?? 0),
    textAlign: TextAlign.right,
    style: Spark.mono.copyWith(fontSize: 12),
  );
}
