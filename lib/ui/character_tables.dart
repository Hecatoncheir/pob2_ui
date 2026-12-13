import 'package:material_ui/material_ui.dart';

import '../domain/build_report.dart';
import '../domain/native_plan.dart';
import 'core/app_text.dart';
import 'core/spark_theme.dart';

const _defences = {
  'Armour': 'Броня',
  'Evasion': 'Уклонение',
  'EnergyShield': 'Энергощит',
};

const pointKeys = [
  'CommonPoints',
  'Weapon1Points',
  'Weapon2Points',
  'AscendancyPoints',
];
const _pointNames = ['Общие', 'Набор I', 'Набор II', 'Восхождение'];

class DefenceTable extends StatelessWidget {
  const DefenceTable(this.stats, {super.key});
  final Map<String, Object?> stats;

  factory DefenceTable.fromPlan(PlanJson report) => DefenceTable({
    for (final name in _defences.keys) ...{
      '${name}Base': report.fields('defenceBase')[name],
      name: report.fields('totals')[name[0].toLowerCase() + name.substring(1)],
    },
  });

  @override
  Widget build(BuildContext context) => _Values(
    headers: const ['База', 'Итог'],
    rows: [
      for (final entry in _defences.entries)
        (entry.value, [stats['${entry.key}Base'], stats[entry.key]]),
    ],
  );
}

class PointTable extends StatelessWidget {
  const PointTable(this.stats, {super.key});
  final Map<String, Object?> stats;

  factory PointTable.fromPlan(PlanJson budget) {
    final values = <String, Object?>{};
    const suffixes = {
      'used': '',
      'limits': 'Limit',
      'remaining': 'Remaining',
      'excess': 'Excess',
    };
    for (final entry in suffixes.entries) {
      final list = budget[entry.key];
      if (list is! List || list.length != 4) continue;
      for (final (i, name) in pointKeys.indexed) {
        values['$name${entry.value}'] = list[i];
      }
    }
    return PointTable(values);
  }

  @override
  Widget build(BuildContext context) => _Values(
    headers: const ['Взято', 'Лимит', 'Остаток', 'Сверх'],
    rows: [
      for (final (i, key) in pointKeys.indexed)
        (
          _pointNames[i],
          [
            stats[key],
            stats['${key}Limit'],
            stats['${key}Remaining'],
            stats['${key}Excess'],
          ],
        ),
    ],
    warnLast: true,
  );
}

class _Values extends StatelessWidget {
  const _Values({
    required this.headers,
    required this.rows,
    this.warnLast = false,
  });
  final List<String> headers;
  final List<(String, List<Object?>)> rows;
  final bool warnLast;

  @override
  Widget build(BuildContext context) => Table(
    defaultVerticalAlignment: TableCellVerticalAlignment.middle,
    columnWidths: const {0: FlexColumnWidth(2)},
    children: [
      TableRow(
        children: [
          const SizedBox.shrink(),
          for (final header in headers)
            _cell(
              header,
              TextStyle(color: Spark.of(context).muted, fontSize: 11),
            ),
        ],
      ),
      for (final (name, values) in rows)
        TableRow(
          children: [
            _cell(name, const TextStyle(fontSize: 12), start: true),
            for (final (i, n) in values.indexed)
              _cell(formatStat(n), _style(context, n, i == values.length - 1)),
          ],
        ),
    ],
  );

  TextStyle _style(BuildContext context, Object? value, bool last) {
    final warn = warnLast && last && value is num && value > 0;
    return Spark.mono.copyWith(
      color: warn ? Spark.of(context).danger : null,
      fontSize: 12,
      fontWeight: warn || (last && !warnLast)
          ? FontWeight.bold
          : FontWeight.normal,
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
