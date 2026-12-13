import 'package:material_ui/material_ui.dart';

import '../domain/build_report.dart';
import 'core/app_text.dart';
import 'core/spark_theme.dart';

const _names = {
  'class': 'Класс',
  'level': 'Уровень',
  'attribute': 'Характеристики',
  'client': 'Базовые правила',
  'tree': 'Дерево',
  'item': 'Экипировка',
  'gem': 'Камни',
  'config': 'Условия',
  'plan': 'План',
  'party': 'Союзники',
};

class ModifierSources extends StatelessWidget {
  const ModifierSources(this.report, {super.key});
  final BuildReport report;

  @override
  Widget build(BuildContext context) {
    final groups = <String, List<JsonMap>>{};
    for (final mod in jsonRows(report.raw['modifiers'])) {
      final prefix = '${mod["source"]}'.split('.').first;
      final group = _names[prefix] ?? 'Другие источники';
      (groups[group] ??= []).add(mod);
    }
    final warnings = jsonRows(report.raw['issues']);
    return ExpansionTile(
      title: const AppText('Источники показателей'),
      children: [
        for (final entry in groups.entries)
          ExpansionTile(
            title: AppText('${entry.key} · ${entry.value.length}'),
            children: [for (final mod in entry.value) _row(mod)],
          ),
        if (warnings.isNotEmpty)
          ExpansionTile(
            title: const AppText('Предупреждения и пропуски'),
            children: [
              for (final issue in warnings)
                ListTile(
                  dense: true,
                  title: AppText('${issue["message"]}'),
                  subtitle: Text('${issue["path"]}'),
                ),
            ],
          ),
      ],
    );
  }

  Widget _row(JsonMap mod) {
    final stat = '${mod["stat"]}';
    final value = mod['value'];
    final label = resistanceLabels[stat] ?? statLabel(stat);
    final kind = switch (mod['kind']) {
      'INC' => 'Суммарное изменение, %',
      'MORE' => 'Отдельный множитель, %',
      _ => 'Прибавка',
    };
    return ListTile(
      dense: true,
      title: AppText(label),
      subtitle: Text('$kind · ${mod["source"]}'),
      trailing: Text(formatStat(value), style: Spark.mono),
    );
  }
}
