import 'package:material_ui/material_ui.dart';

import '../domain/build_report.dart';
import 'core/app_text.dart';
import 'core/markdown_label.dart';
import 'core/panels.dart';

class RotationDetails extends StatelessWidget {
  const RotationDetails(this.report, {super.key});
  final BuildReport report;

  @override
  Widget build(BuildContext context) {
    if (report.rotationHint case final String message) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: AppText(message),
      );
    }
    final groups = report.groups.where(
      (group) => report.stats["Group${group['id']}Uses"] is num,
    );
    if (groups.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: PanelExpansionTile(
        title: 'События ротации',
        children: [
          _Values(report.stats, '', const {
            'RotationSeconds': 'Длительность боя, с',
            'ManaWaitSeconds': 'Ожидание восстановления маны, с',
            'TrapsWaiting': 'Ловушек в ожидании',
            'TrapsExpired': 'Ловушек с истёкшим сроком',
            'TrapsTriggered': 'Срабатываний ловушек',
            'FireDetonations': 'Активаций огненным умением',
            'ShadeDashes': 'Рывков теней',
            'PeakShades': 'Максимум живых теней',
            'ActiveShadesAtEnd': 'Теней в конце боя',
            'RotationManaLost': 'Потеряно маны',
            'ConduitPresenceSeconds': 'Нечестивая мощь у союзников, с',
            'IgnitedExplosionDPS': 'DPS дополнительного взрыва',
            'FullDPS': 'DPS ротации',
          }),
          for (final group in groups) ...[
            const Divider(height: 20),
            MarkdownLabel(
              group['label'] as String? ?? '',
              game: true,
              style: Theme.of(context).textTheme.titleSmall,
            ),
            _Values(report.stats, "Group${group['id']}", const {
              'Uses': 'Завершено применений',
              'AmmoSaveChance': 'Шанс сохранить боеприпас, %',
              'SavedBolts': 'Сохранено боеприпасов',
              'ShotsPerLoad': 'В среднем выстрелов за зарядку',
              'BoltCount': 'Болтов за зарядку',
              'BoltFiringRate': 'Выстрелов в секунду без перезарядки',
              'BoltReloadSeconds': 'Время перезарядки, с',
              'BoltReloads': 'Завершено перезарядок',
              'GrenadeFuseSeconds': 'Время до взрыва, с',
              'GrenadeExplosions': 'Взрывов гранат',
              'GrenadeDetonations': 'Досрочных подрывов',
              'GrenadesPending': 'Не успели взорваться',
              'UsesRemaining': 'Осталось применений',
              'ConduitDPS': 'DPS от Нечестивой мощи',
              'Unfinished': 'Начато без завершения',
              'Strikes': 'Ударов до проверки меткости',
              'FirstHitSeconds': 'Первый удар, с',
              'LastHitSeconds': 'Последний удар, с',
              'FrozenExplosions': 'Взрывы по замороженной цели',
              'FireExplosions': 'Взрывы по подожжённой цели',
              'RotationPosition': 'Порядок в ротации',
              'MinionCount': 'Приспешников в группе',
              'MinionLevel': 'Уровень приспешников',
              'MinionActiveSeconds': 'Время жизни приспешников в бою, с',
              'SummonedAttacks': 'Атаки призванных существ',
              'DotSeconds': 'Время постепенного урона, с',
              'IgniteSeconds': 'Ожидаемое время поджога, с',
              'CrystalExplosions': 'Взрывы кристаллов',
              'DPS': 'Вклад в DPS ротации',
            }),
          ],
          if (report.stats['CrystalExplosions'] == 0)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: AppText(
                'Взрывов за время боя нет. Проверьте задержку разрушения кристаллов в разделе «Условия».',
              ),
            ),
        ],
      ),
    );
  }
}

class _Values extends StatelessWidget {
  const _Values(this.stats, this.prefix, this.labels);
  final JsonMap stats;
  final String prefix;
  final Map<String, String> labels;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final entry in labels.entries)
        if (stats[prefix + entry.key] case final num value)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              children: [
                Expanded(child: AppText(entry.value)),
                const SizedBox(width: 8),
                Flexible(
                  fit: FlexFit.loose,
                  child: AppText(
                    formatStat(value, fractionDigits: value % 1 == 0 ? 0 : 2),
                    localize: false,
                    textAlign: TextAlign.end,
                  ),
                ),
              ],
            ),
          ),
    ],
  );
}
