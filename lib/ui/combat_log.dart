import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../domain/build_report.dart';
import 'core/app_text.dart';
import 'core/panels.dart';
import 'core/spark_theme.dart';

class CombatLog extends StatefulWidget {
  const CombatLog(this.report, {super.key});
  final BuildReport report;
  @override
  State<CombatLog> createState() => _CombatLogState();
}

class _CombatLogState extends State<CombatLog> {
  int? second;
  @override
  void didUpdateWidget(CombatLog oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.report != widget.report) second = null;
  }

  @override
  Widget build(BuildContext context) {
    final log = jsonMap(widget.report.raw['combatLog']);
    final events = jsonRows(log['events']);
    if (events.isEmpty) return const SizedBox.shrink();
    final damage = (log['damage'] as List? ?? const [])
        .whereType<num>()
        .toList();
    final selected = events.where(_inRange).toList();
    final names = {for (final g in widget.report.groups) g['id']: g['label']};
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: PanelExpansionTile(
        title: 'Хронология боя',
        children: [
          if (log['trial'] == true)
            const AppText('Один бой из серии. Итоговый DPS усреднён.')
          else
            const AppText(
              'Оценка урона по секундам. Выберите столбец для просмотра событий.',
            ),
          if (damage.isNotEmpty) _graph(damage),
          if (widget.report.stats['TimelineKillSeconds'] case final num at)
            AppText('Цель побеждена к концу интервала · $at с'),
          if (log['omitted'] case final int n when n > 0)
            AppText('Не показано событий · $n'),
          if (selected.isEmpty) const AppText('В этом интервале действий нет'),
          if (selected.isNotEmpty)
            SizedBox(
              height: math.min(280.0, selected.length * 96.0),
              child: ListView.builder(
                primary: false,
                key: ValueKey(second),
                itemCount: selected.length,
                itemBuilder: (context, index) => _event(selected[index], names),
              ),
            ),
        ],
      ),
    );
  }

  bool _inRange(JsonMap e) {
    final i = second;
    if (i == null) return true;
    return math.max(0, (e['at'] as num).ceil() - 1) == i;
  }

  Widget _graph(List<num> damage) {
    final peak = damage.reduce(math.max);
    final selected = second;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        SizedBox(
          height: 92,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < damage.length; i++)
                _column(i, damage[i], peak),
            ],
          ),
        ),
        Row(
          children: [
            Expanded(
              child: AppText(
                selected == null
                    ? 'Пик за секунду · ${peak.toStringAsFixed(1)}'
                    : '${selected + 1} с · ${damage[selected].toStringAsFixed(1)}',
              ),
            ),
            TextButton(
              onPressed: selected == null
                  ? null
                  : () => setState(() => second = null),
              child: const AppText('Все события'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _column(int i, num value, num peak) {
    final colors = Spark.of(context);
    return Expanded(
      child: Tooltip(
        message: '${i + 1} с · ${value.toStringAsFixed(1)}',
        child: InkWell(
          key: ValueKey('combat-bin-$i'),
          onTap: () => setState(() => second = second == i ? null : i),
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 0.5),
              height: peak > 0 ? 3 + 89 * (value / peak).clamp(0, 1) : 3,
              decoration: BoxDecoration(
                color: second == i
                    ? colors.warning
                    : colors.green.withValues(
                        alpha: second == null ? 0.86 : 0.45,
                      ),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _event(JsonMap e, Map<dynamic, dynamic> names) {
    final kind = switch (e['kind']) {
      'hit' => 'Попадание',
      'trigger' => 'Срабатывание',
      'trap' => 'Ловушка',
      'summon' => 'Призыв',
      'skip' => 'Недостаточно ресурсов',
      _ => 'Применение',
    };
    final group = names[e['group']] ?? e['skill'] ?? e['group'];
    final charges = (e['charges'] as List? ?? []).join(' / ');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText(
            '${_number(e['at'])} с · $kind · $group',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          if (e['damage'] case final num damage)
            AppText('Урон · ${_number(damage)}'),
          AppText(
            'Здоровье ${_number(e['life'])} · Мана ${_number(e['mana'])}',
          ),
          AppText('Заряды энергии, ярости и выносливости · $charges'),
        ],
      ),
    );
  }

  String _number(dynamic n) => n is num ? n.toStringAsFixed(2) : '—';
}
