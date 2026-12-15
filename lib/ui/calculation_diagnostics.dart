import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/build_report.dart';
import '../domain/encounter_settings.dart';
import 'core/app_text.dart';
import 'core/ui_translation.dart';
import 'core/spark_theme.dart';
import 'core/panels.dart';

class CalculationDiagnostics extends StatelessWidget {
  const CalculationDiagnostics(this.report, {super.key});
  final BuildReport report;

  Future<void> _copy(BuildContext context, JsonMap data, String message) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      await Clipboard.setData(ClipboardData(text: jsonEncode(data)));
    } on PlatformException {
      message = 'Не удалось записать показатели в буфер обмена';
    }
    if (context.mounted) {
      messenger?.showSnackBar(SnackBar(content: AppText(message)));
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          if (report.raw['coverageReport'] case final JsonMap coverage)
            OutlinedButton.icon(
              onPressed: () =>
                  _copy(context, coverage, 'Диагностика скопирована'),
              icon: const Icon(Icons.content_copy, size: 16),
              label: const AppText('Скопировать диагностику'),
            ),
          if (report.auditStats.isNotEmpty)
            OutlinedButton.icon(
              onPressed: () => _copy(context, {
                'expected': report.auditStats,
              }, 'Показатели скопированы в формате JSON'),
              icon: const Icon(Icons.fact_check_outlined, size: 16),
              label: const AppText('Скопировать показатели для сверки'),
            ),
        ],
      ),
      const SizedBox(height: 8),
      Expanded(child: _DiagnosticsBrowser(report)),
    ],
  );
}

const _categories = {
  'missing': 'Требуются данные',
  'unsupported': 'Не поддерживается',
  'resource': 'Ресурсы',
  'other': 'Другие предупреждения',
  'estimate': 'Приблизительно',
  'calculated': 'Учтено',
  'info': 'Пояснения',
};

typedef _Line = ({String code, String path, String message});

Map<String, Set<_Line>> _diagnostics(BuildReport report) {
  final groups = <String, Set<_Line>>{};
  final warnings = report.warnings.toSet();
  for (final issue in jsonRows(report.raw['issues'])) {
    final text = cleanPoB('${issue['message'] ?? ''}');
    if (text.isEmpty) continue;
    final code = '${issue['code'] ?? ''}';
    final category = _categories.containsKey(code) ? code : 'other';
    final path = '${issue['path'] ?? ''}';
    groups.putIfAbsent(category, () => {}).add((
      code: code,
      path: path,
      message: text,
    ));
    warnings.remove(text);
  }
  for (final text in warnings) {
    groups.putIfAbsent('other', () => {}).add((
      code: 'other',
      path: '',
      message: text,
    ));
  }
  return groups;
}

class _DiagnosticsBrowser extends StatefulWidget {
  const _DiagnosticsBrowser(this.report);
  final BuildReport report;
  @override
  State<_DiagnosticsBrowser> createState() => _DiagnosticsBrowserState();
}

class _DiagnosticsBrowserState extends State<_DiagnosticsBrowser> {
  final search = TextEditingController();
  String category = '';
  String query = '';

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  void _search(String value) =>
      setState(() => query = value.trim().toLowerCase());

  bool _matches(_Line line) {
    if (query.isEmpty) return true;
    final translated = translateUi(context, line.message);
    return '${line.code} ${line.path} ${line.message} $translated'
        .toLowerCase()
        .contains(query);
  }

  @override
  Widget build(BuildContext context) {
    final groups = _diagnostics(widget.report);
    final selected = groups.containsKey(category) ? category : '';
    final matches = {
      for (final key in _categories.keys)
        if ((selected.isEmpty || selected == key) && groups.containsKey(key))
          key: groups[key]!.where(_matches).toList(),
    }..removeWhere((_, lines) => lines.isEmpty);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (groups.isNotEmpty) _filters(groups, selected),
        const SizedBox(height: 8),
        Expanded(
          child: SingleChildScrollView(
            key: ValueKey((selected, query)),
            primary: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (matches.isEmpty && groups.isNotEmpty)
                  const AppText('Ничего не найдено')
                else if (query.isEmpty &&
                    selected.isEmpty &&
                    widget.report.warnings.isEmpty &&
                    !groups.keys.any(
                      const {
                        'missing',
                        'resource',
                        'unsupported',
                        'other',
                      }.contains,
                    ))
                  const AppText(
                    'Нет пропущенных условий или свойств, известных движку. Сверка с игрой пока не выполнена.',
                  ),
                for (final entry in matches.entries)
                  _group(entry.key, entry.value),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _filters(Map<String, Set<_Line>> groups, String selected) => Row(
    children: [
      Expanded(
        child: TextField(
          controller: search,
          onChanged: _search,
          decoration: InputDecoration(
            hintText: translateUi(context, 'Поиск'),
            prefixIcon: const Icon(Icons.search, size: 18),
            suffixIcon: search.text.isEmpty
                ? null
                : IconButton(
                    tooltip: translateUi(context, 'Очистить поиск'),
                    onPressed: () {
                      search.clear();
                      _search('');
                    },
                    icon: const Icon(Icons.clear, size: 18),
                  ),
          ),
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: DropdownButton<String>(
          value: selected,
          isExpanded: true,
          items: [
            const DropdownMenuItem(value: '', child: AppText('Все')),
            for (final key in _categories.keys)
              if (groups.containsKey(key))
                DropdownMenuItem(
                  value: key,
                  child: AppText(
                    _categories[key]!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
          ],
          onChanged: (key) => setState(() => category = key ?? ''),
        ),
      ),
    ],
  );

  Widget _group(String key, List<_Line> lines) {
    final colors = Spark.of(context);
    final color = switch (key) {
      'missing' || 'estimate' || 'resource' => colors.warning,
      'unsupported' => colors.danger,
      'calculated' => colors.green,
      _ => colors.muted,
    };
    final title = _categories[key]!;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText(
            '$title · ${lines.length}',
            style: TextStyle(fontWeight: FontWeight.w700, color: color),
          ),
          for (final line in lines) ...[
            const SizedBox(height: 10),
            AppText(line.message),
            if (line.path.isNotEmpty)
              SelectableText(
                line.path,
                style: TextStyle(fontSize: 12, color: colors.muted),
              ),
          ],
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
