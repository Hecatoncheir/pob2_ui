import 'package:material_ui/material_ui.dart';

import '../domain/build_report.dart';
import 'core/app_text.dart';
import 'core/spark_theme.dart';

class ResistanceTable extends StatelessWidget {
  const ResistanceTable(this.stats, {super.key});

  final Map<String, Object?> stats;

  @override
  Widget build(BuildContext context) {
    final colors = Spark.of(context);
    final label = TextStyle(color: colors.muted, fontSize: 12);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (stats['AreaLevel'] case final num level)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: AppText(
              'Уровень области · ${formatStat(level)}',
              style: label,
            ),
          ),
        Table(
          defaultVerticalAlignment: TableCellVerticalAlignment.middle,
          columnWidths: const {
            0: FlexColumnWidth(1.95),
            3: FlexColumnWidth(1.18),
          },
          children: [
            TableRow(
              children: [
                const SizedBox.shrink(),
                for (final name in resistanceStats.values) _cell(name, label),
              ],
            ),
            for (final row in resistanceRows.entries)
              TableRow(
                decoration: row.key.isEmpty
                    ? BoxDecoration(
                        border: Border(top: BorderSide(color: colors.line)),
                      )
                    : null,
                children: [
                  _cell(
                    row.value,
                    row.key.isEmpty
                        ? label.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colors.ink,
                          )
                        : label,
                    start: true,
                  ),
                  for (final key in resistanceStats.keys)
                    _percent(context, row.key, stats['$key${row.key}']),
                ],
              ),
          ],
        ),
      ],
    );
  }

  Widget _percent(BuildContext context, String suffix, Object? value) {
    final colors = Spark.of(context);
    final color = switch (suffix) {
      '' when value is num && value < 0 => colors.danger,
      'OverCap' when value is num && value > 0 => colors.green,
      _ => null,
    };
    return _cell(
      formatStat(value, suffix: '%'),
      Spark.mono.copyWith(
        fontSize: 12,
        fontWeight: suffix.isEmpty ? FontWeight.bold : FontWeight.normal,
        color: color,
      ),
    );
  }

  Widget _cell(String text, TextStyle style, {bool start = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Align(
      alignment: start ? Alignment.centerLeft : Alignment.centerRight,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: AppText(text, style: style),
      ),
    ),
  );
}
