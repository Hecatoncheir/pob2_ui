import 'package:material_ui/material_ui.dart';

import '../domain/build_report.dart';
import '../domain/native_plan.dart';
import 'core/app_text.dart';
import 'core/spark_theme.dart';

const _names = {'Life': 'life', 'Mana': 'mana', 'Spirit': 'spirit'};

class ResourceTable extends StatelessWidget {
  const ResourceTable(this.stats, {super.key});

  factory ResourceTable.fromPlan(PlanJson report) => ResourceTable({
    for (final entry in _names.entries) ...{
      entry.key: report.fields('totals')[entry.value],
      '${entry.key}Reserved': report.fields('reserved')[entry.value],
      '${entry.key}Unreserved': report.fields('available')[entry.value],
      '${entry.key}ReservationDeficit': report.fields('deficit')[entry.value],
    },
  });

  final Map<String, Object?> stats;

  @override
  Widget build(BuildContext context) => Table(
    defaultVerticalAlignment: TableCellVerticalAlignment.middle,
    columnWidths: const {0: FlexColumnWidth(1.3), 3: FlexColumnWidth(1.25)},
    children: [
      TableRow(
        children: [
          const SizedBox.shrink(),
          for (final title in const ['Макс.', 'Резерв', 'Доступно'])
            _cell(
              title,
              TextStyle(color: Spark.of(context).muted, fontSize: 11),
            ),
        ],
      ),
      for (final key in _names.keys) _row(context, key),
    ],
  );

  TableRow _row(BuildContext context, String key) {
    final missing = stats['${key}ReservationDeficit'];
    final style = Spark.mono.copyWith(fontSize: 12);
    final deficit = missing is num && missing > 0;
    return TableRow(
      children: [
        AppText(statLabel(key), style: const TextStyle(fontSize: 12)),
        _cell(formatStat(stats[key]), style),
        _cell(formatStat(stats['${key}Reserved']), style),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            _cell(
              formatStat(stats['${key}Unreserved']),
              style.copyWith(fontWeight: FontWeight.bold),
            ),
            if (deficit)
              Tooltip(
                message: 'Не хватает для резерва',
                child: _cell(
                  '−${formatStat(missing)}',
                  style.copyWith(color: Spark.of(context).danger),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _cell(String text, TextStyle style) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Align(
      alignment: Alignment.centerRight,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: AppText(text, style: style),
      ),
    ),
  );
}
