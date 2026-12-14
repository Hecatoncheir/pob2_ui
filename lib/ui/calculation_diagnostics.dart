import 'package:material_ui/material_ui.dart';

import '../domain/build_report.dart';
import '../domain/encounter_settings.dart';
import 'core/app_text.dart';
import 'core/spark_theme.dart';
import 'core/panels.dart';

class CalculationDiagnostics extends StatelessWidget {
  const CalculationDiagnostics(this.report, {super.key});
  final BuildReport report;
  @override
  Widget build(BuildContext context) {
    final issues = jsonRows(report.raw['issues']);
    final groups = <String, Set<String>>{};
    final warnings = report.warnings.toSet();
    for (final issue in issues) {
      final text = cleanPoB('${issue["message"]}');
      final key = switch (issue['code']) {
        'missing' => 'Требуются данные',
        'estimate' => 'Приблизительно',
        'info' => 'Пояснения',
        'calculated' => 'Учтено',
        _ => 'Не поддерживается',
      };
      groups.putIfAbsent(key, () => {}).add(text);
      warnings.remove(text);
    }
    if (warnings.isNotEmpty) groups['Другие предупреждения'] = warnings;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (report.warnings.isEmpty)
          const AppText(
            'Нет пропущенных условий или свойств, известных движку. Сверка с игрой пока не выполнена.',
          ),
        for (final title in const [
          'Требуются данные',
          'Не поддерживается',
          'Другие предупреждения',
          'Приблизительно',
          'Учтено',
          'Пояснения',
        ])
          if (groups[title] case final lines?) _group(context, title, lines),
      ],
    );
  }

  Widget _group(BuildContext context, String title, Set<String> lines) {
    final colors = Spark.of(context);
    final color = switch (title) {
      'Требуются данные' || 'Приблизительно' => colors.warning,
      'Не поддерживается' => colors.danger,
      'Учтено' => colors.green,
      _ => colors.muted,
    };
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText(
            '$title · ${lines.length}',
            style: TextStyle(fontWeight: FontWeight.w700, color: color),
          ),
          for (final text in lines)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: AppText(text),
            ),
        ],
      ),
    );
  }
}

class EncounterSummary extends StatelessWidget {
  const EncounterSummary(this.report, {super.key});
  final BuildReport report;
  @override
  Widget build(BuildContext context) {
    final s = report.stats;
    final target = jsonMap(report.raw['opponent']);
    final known = s['EnemyHitPool'] != null;
    final configured = report.config.containsKey('enemyProfile');
    final hasHits = s.containsKey('ShieldUptimePct');
    final hasDamage = s['FullDPS'] is num && target.containsKey('combatMode');
    if (!known && !configured && !hasHits && !hasDamage)
      return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: SurfacePanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppText(
              '${configured ? target["name"] : "Противник"} · уровень ${formatStat(s["EnemyLevel"])}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (report.combatLabel case final mode?)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: AppText('Состояние персонажа · $mode'),
              ),
            for (final field in const {
              'enemyAilmentThreshold': 'Порог состояний',
              'electrocutionThreshold': 'Урон до электризации',
            }.entries)
              if (report.thresholdLabel(field.key) case final label?)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: AppText('${field.value} · $label'),
                ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 18,
              runSpacing: 7,
              children: [
                for (final e in const {
                  'EnemyLife': 'Здоровье',
                  'EnemyEnergyShield': 'Щит',
                  'EnemyBaseArmour': 'Базовая броня',
                  'EnemyAccuracy': 'Меткость',
                  'EnemyEvasion': 'Уклонение',
                  'EnemyLightningResist': 'Сопротивление молнии, %',
                  'TargetKillPct': 'Победы, %',
                  'TargetKillSeconds': 'До убийства при победе, с',
                  'EstimatedKillSeconds': 'До убийства, с',
                  'IncomingHits': 'Получено ударов',
                  'HitRecentlyUptimePct': 'Недавний удар, % времени',
                  'ShieldUptimePct': 'Есть щит, % времени',
                  'FullShieldUptimePct': 'Полный щит, % времени',
                  'RotationShieldRemaining': 'Щит в конце',
                  'RotationAverageEvasion': 'Среднее уклонение',
                  'RotationAverageMovementSpeedPct': 'Бонус скорости, %',
                  'CharacterDeathPct': 'Гибель персонажа, %',
                }.entries)
                  if (s[e.key] case final num value)
                    AppText(
                      '${e.value}  ${formatStat(value, fractionDigits: value == value.roundToDouble() ? 0 : 2)}',
                    ),
              ],
            ),
            if (configured && !known)
              const Padding(
                padding: EdgeInsets.only(top: 10),
                child: AppText(
                  'Для расчёта времени убийства укажите здоровье цели в условиях.',
                ),
              ),
          ],
        ),
      ),
    );
  }
}
