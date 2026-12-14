import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/build_report.dart';
import '../domain/encounter_settings.dart';
import 'core/app_text.dart';
import 'core/spark_theme.dart';
import 'core/panels.dart';

class CalculationDiagnostics extends StatelessWidget {
  const CalculationDiagnostics(this.report, {super.key});
  final BuildReport report;
  Future<void> _copy(BuildContext context) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    var message = 'Показатели скопированы в формате JSON';
    try {
      final text = jsonEncode({'expected': report.auditStats});
      await Clipboard.setData(ClipboardData(text: text));
    } on PlatformException {
      message = 'Не удалось записать показатели в буфер обмена';
    }
    if (context.mounted)
      messenger?.showSnackBar(SnackBar(content: AppText(message)));
  }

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
        if (report.auditStats.isNotEmpty)
          OutlinedButton.icon(
            onPressed: () => _copy(context),
            icon: const Icon(Icons.copy, size: 16),
            label: const AppText('Скопировать показатели для сверки'),
          ),
        const SizedBox(height: 8),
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
    final s = {
      ...report.stats,
      if (report.config['enemyArmour'] case final num rating)
        'EnemyArmourBeforeBreak': rating,
    };
    final target = jsonMap(report.raw['opponent']);
    final known = s['EnemyHitPool'] != null;
    final configured = report.config.containsKey('enemyProfile');
    final hasHits =
        s.containsKey('ShieldUptimePct') || s.containsKey('DefenceHits');
    final hasDamage = s['FullDPS'] is num && target.containsKey('combatMode');
    if (!known &&
        !configured &&
        !hasHits &&
        !hasDamage &&
        report.armourLabel == null)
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
            if (report.opponentSources['profile'] == 'client')
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: AppText(
                  'Профиль определяет тип цели. Индивидуальные свойства босса и фазы боя могут отличаться.',
                ),
              ),
            if (report.armourLabel case final armour?)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: AppText(armour),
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
                for (final e in {
                  'EnemyLife': 'Здоровье${report.targetSource('enemyLife')}',
                  'EnemyEnergyShield': 'Щит',
                  if (!s.containsKey('FinalEnemyArmour')) ...{
                    if (s.containsKey('EnemyArmourBeforeBreak'))
                      'EnemyArmourBeforeBreak': 'Заданная броня цели'
                    else
                      'EnemyBaseArmour': 'Базовая броня',
                    if (s['EnemyArmourLost'] != 0) ...{
                      'EnemyArmourLost': 'Разрушено брони цели',
                      'EnemyArmour': 'Оставшаяся броня цели',
                    },
                    'FullPhysicalBonusDPS':
                        'Дополнительный DPS от разрушения брони',
                  },
                  'EnemyPhysicalHitTakenPct':
                      'Дополнительный физический урон от попаданий, %',
                  'EnemyPhysicalReduction':
                      'Снижение физического урона вручную, %',
                  'EnemyAccuracy': 'Меткость',
                  'EnemyEvasion': 'Уклонение',
                  'EnemyFireResist':
                      'Сопротивление огню, %${report.targetSource('enemyFireResist')}',
                  'EnemyColdResist':
                      'Сопротивление холоду, %${report.targetSource('enemyColdResist')}',
                  'EnemyLightningResist':
                      'Сопротивление молнии, %${report.targetSource('enemyLightningResist')}',
                  'EnemyChaosResist':
                      'Сопротивление хаосу, %${report.targetSource('enemyChaosResist')}',
                  'TargetKillPct': 'Победы, %',
                  'TargetKillSeconds': 'До убийства при победе, с',
                  'EstimatedKillSeconds': 'До убийства, с',
                  'DefenceHits': 'Проверка защиты · попадания',
                  'DefenceLifeLeft': 'Остаток здоровья после серии',
                  'DefenceManaLeft': 'Остаток маны после серии',
                  'DefenceShieldLeft': 'Остаток щита после серии',
                  'DefenceDeathSeconds': 'Время до гибели в серии, с',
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
            if (s.containsKey('FinalEnemyArmour')) _ArmourSummary(s),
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

class _ArmourSummary extends StatelessWidget {
  const _ArmourSummary(this.stats);
  final JsonMap stats;

  Iterable<String> get fields => [
    'EnemyArmour',
    'FinalEnemyArmour',
    'ArmourBreakPerHit',
    'ArmourBreakSeconds',
    'FirstArmourBreakSeconds',
    'ArmourBreakCount',
    if (stats['SunderCount'] != 0) 'SunderCount',
    if (stats['ArmourBreakConsumed'] != 0) 'ArmourBreakConsumed',
    if (stats['ArmourBreakExpired'] != 0) 'ArmourBreakExpired',
    'FullPhysicalBonusDPS',
  ];

  String label(String key) =>
      key == 'EnemyArmour' ? 'Броня в начале боя' : statLabel(key);

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Divider(height: 28),
      AppText(
        'Броня в ротации',
        style: Theme.of(context).textTheme.titleMedium,
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 18,
        runSpacing: 6,
        children: [
          for (final key in fields)
            if (stats[key] case final num value)
              AppText(
                '${label(key)}  ${formatStat(value, fractionDigits: value == value.roundToDouble() ? 0 : 2)}',
              ),
        ],
      ),
      if (stats['ArmourBreakUptimePct'] case final num uptime)
        _ArmourUptime('Броня полностью разрушена', uptime),
      if (stats['SunderedUptimePct'] case final num uptime when uptime > 0)
        _ArmourUptime('Броня расколота', uptime),
    ],
  );
}

class _ArmourUptime extends StatelessWidget {
  const _ArmourUptime(this.label, this.percent);
  final String label;
  final num percent;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Column(
      children: [
        Row(
          children: [
            Expanded(child: AppText(label)),
            const SizedBox(width: 8),
            AppText(
              '${formatStat(percent, fractionDigits: 2)}%',
              style: Spark.mono,
            ),
          ],
        ),
        const SizedBox(height: 5),
        LinearProgressIndicator(value: (percent / 100).clamp(0, 1).toDouble()),
      ],
    ),
  );
}
