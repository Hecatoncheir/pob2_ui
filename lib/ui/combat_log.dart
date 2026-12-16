import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../domain/build_report.dart';
import '../domain/combat_timeline.dart';
import 'combat_plot.dart';
import 'core/app_text.dart';
import 'core/markdown_label.dart';
import 'core/panels.dart';

class CombatLog extends StatefulWidget {
  const CombatLog(this.report, {super.key});
  final BuildReport report;
  @override
  State<CombatLog> createState() => _CombatLogState();
}

class _CombatLogState extends State<CombatLog> {
  int? second;
  late CombatTimeline timeline = _timeline();
  CombatTimeline _timeline() =>
      CombatTimeline(jsonMap(widget.report.raw['combatLog']));
  @override
  void didUpdateWidget(CombatLog oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.report != widget.report) {
      second = null;
      timeline = _timeline();
    }
  }

  @override
  Widget build(BuildContext context) {
    final log = jsonMap(widget.report.raw['combatLog']);
    final events = timeline.events;
    if (events.isEmpty) return const SizedBox.shrink();
    final selected = events.where(_inRange).toList();
    final names = {
      for (final g in widget.report.groups)
        if (g['label'] case final String label)
          g['id']: plainMarkdownLabel(label),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: PanelExpansionTile(
        title: 'Хронология боя',
        children: [
          if (log['trial'] == true)
            const AppText('Один бой из серии. Итоговый DPS усреднён.')
          else if (timeline.damage.isNotEmpty)
            const AppText(
              'Оценка урона по секундам. Выберите столбец для просмотра событий.',
            ),
          if (timeline.damage.isNotEmpty)
            CombatPlot(
              timeline,
              second,
              (i) => setState(() => second = i),
              key: ObjectKey(widget.report),
            ),
          if (log['effectsOmitted'] case final int n when n > 0)
            AppText('Не показано интервалов состояний · $n'),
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
    return timeline.bin(e['at'] as num) == i;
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
          if (e['shield'] case final num shield)
            AppText('Энергощит · ${_number(shield)}'),
          AppText('Заряды энергии, ярости и выносливости · $charges'),
        ],
      ),
    );
  }

  String _number(dynamic n) => n is num ? n.toStringAsFixed(2) : '—';
}
