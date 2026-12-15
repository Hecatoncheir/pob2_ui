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
  'Weapon3Points',
];
const _pointNames = [
  'Общие',
  'Набор I',
  'Набор II',
  'Восхождение',
  'Набор III',
];

class ChargeTable extends StatelessWidget {
  const ChargeTable(this.stats, {super.key});
  final Map<String, Object?> stats;
  static const _pools = ['PowerCharges', 'FrenzyCharges', 'EnduranceCharges'];
  static const _labels = {
    'Initial': 'В начале',
    'Gained': 'Получено',
    'Spent': 'Потрачено',
    'Saved': 'Сохранено',
    'Overflow': 'Сверх лимита',
    'Expired': 'Истекло',
    'Missing': 'Не хватило',
    'Remaining': 'Осталось',
  };
  bool _has(String key) =>
      _pools.any((pool) => (stats['$pool$key'] as num? ?? 0) > 0);
  @override
  Widget build(BuildContext context) {
    if (!_labels.keys.any(_has)) return const SizedBox.shrink();
    return _Values(
      headers: const ['Энергия', 'Ярость', 'Выносл.'],
      rows: [
        ('Предел зарядов', [for (final pool in _pools) stats['Max$pool']]),
        for (final entry in _labels.entries)
          if (entry.key == 'Remaining' || _has(entry.key))
            (
              entry.value,
              [for (final pool in _pools) stats['$pool${entry.key}'] ?? 0],
            ),
      ],
    );
  }
}

class LeechTable extends StatelessWidget {
  const LeechTable(this.stats, {super.key});
  final Map<String, Object?> stats;
  static const _labels = {
    'LeechGenerated': 'До ограничений запаса',
    'Leeched': 'Похищено за бой',
    'Regenerated': 'Регенерация за бой',
  };
  @override
  Widget build(BuildContext context) => _Values(
    headers: const ['Здоровье', 'Мана'],
    rows: [
      for (final entry in _labels.entries)
        (
          entry.value,
          [
            for (final pool in ['Life', 'Mana'])
              formatStat(stats['Rotation$pool${entry.key}'], fractionDigits: 2),
          ],
        ),
      (
        'Похищено в секунду',
        [
          for (final pool in ['Life', 'Mana'])
            formatStat(stats['${pool}LeechPerSecond'], fractionDigits: 2),
        ],
      ),
    ],
  );
}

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

class EncounterTable extends StatelessWidget {
  const EncounterTable(this.stats, {super.key});
  final Map<String, Object?> stats;

  static const _names = {
    'StunThreshold': 'Порог оглушения',
    'AilmentThreshold': 'Порог состояний',
    'ReceivedShockPct': 'Базовый шок на вас, %',
    'CharmSlots': 'Ячеек оберегов',
    'ElementalAilmentThreshold': 'Порог стихийных состояний',
    'ConduitGainPct': 'Дополнительный урон хаосом от Нечестивой мощи, %',
    'LifeRecoupPct': 'Возврат урона в виде здоровья, %',
    'ManaRecoupPct': 'Возврат урона в виде маны, %',
    'EnergyShieldRecoupPct': 'Возврат урона в виде энергощита, %',
    'PhysicalLifeRecoupPct': 'Возврат физического урона в виде здоровья, %',
    'ElementalLifeRecoupPct': 'Возврат стихийного урона в виде здоровья, %',
    'ElementalEnergyShieldRecoupPct':
        'Возврат стихийного урона в виде энергощита, %',
    'RecoupSeconds': 'Длительность возврата, с',
    'LifeRecouped': 'Возвращено здоровья за бой',
    'ManaRecouped': 'Возвращено маны за бой',
    'EnergyShieldRecouped': 'Возвращено энергощита за бой',
    'LifeOnKill': 'Здоровье за убийство',
    'ManaOnKill': 'Мана за убийство',
    'SaveFlaskCharge': 'Шанс сохранить заряды флакона, %',
    'LifeFlaskCost': 'Расход зарядов флакона жизни',
    'LifeFlaskExpectedUses': 'В среднем применений флакона жизни',
    'LifeFlaskDuration': 'Длительность флакона жизни, с',
    'LifeFlaskPerSecond': 'Здоровье в секунду от флакона',
    'LifeFlaskChargesPerSecond': 'Заряды флакона жизни в секунду',
    'ManaFlaskCost': 'Расход зарядов флакона маны',
    'ManaFlaskExpectedUses': 'В среднем применений флакона маны',
    'ManaFlaskDuration': 'Длительность флакона маны, с',
    'ManaFlaskPerSecond': 'Мана в секунду от флакона',
    'ManaFlaskChargesPerSecond': 'Заряды флакона маны в секунду',
    'AdditionalProjectiles': 'Дополнительные снаряды',
    'MovingSkillPenaltyPct': 'Изменение штрафа при движении, %',
    'PinBuildupPct': 'Изменение накопления обездвиживания, %',
    'IncomingCritBonusPct': 'Изменение бонуса вражеского критического удара, %',
    'MeleeRange': 'Дальность ближнего боя сверх базовой',
    'PierceChance': 'Шанс пронзить противника, %',
    'TerrainChainChance': 'Шанс отскока от окружения, %',
    'TerrainArrowChancePct': 'Изменение шанса отскока стрел, %',
    'LifeFlaskUses': 'Применений полного флакона жизни',
    'LifeFlaskAmount': 'Жизнь за применение',
    'ManaFlaskUses': 'Применений полного флакона маны',
    'ManaFlaskAmount': 'Мана за применение',
    'EnemyLevel': 'Уровень противника',
    'EnemyAccuracy': 'Меткость противника',
    'EnemyEvasion': 'Уклонение противника',
    'Distance': 'Расстояние, м',
    'Accuracy': 'Меткость',
    'EffectiveAccuracy': 'Меткость на дистанции',
    'HitChance': 'Шанс попадания',
    'EvadeChance': 'Шанс уклонения',
    'Deflection': 'Рейтинг отклонения',
    'EstimatedDeflectChance': 'Шанс отклонения',
    'BlockChance': 'Шанс блока',
    'BlockChanceMax': 'Предел блока',
    'BlockChanceOverCap': 'Сверх предела',
    'BlockChanceForHit': 'Блок этого удара',
    'EstimatedPhysicalReduction': 'Снижение бронёй',
    'EffectiveHitPool': 'Эфф. здоровье (EHP)',
    'EstimatedAverageHitTaken': 'Урон в среднем',
  };

  String _value(String key, num value) {
    final estimate =
        key.startsWith('Estimated') ||
        key == 'EffectiveHitPool' ||
        stats['Estimated$key'] is num;
    final percent =
        key.endsWith('Chance') ||
        key.startsWith('BlockChance') ||
        key == 'EstimatedPhysicalReduction';
    final text = formatStat(
      value,
      fractionDigits: percent ? 2 : null,
      suffix: percent ? '%' : '',
    );
    return estimate ? '≈ $text' : text;
  }

  bool _visible(String key) => switch (key) {
    'BlockChanceOverCap' => stats[key] != 0,
    'BlockChanceForHit' => stats[key] != stats['BlockChance'],
    _ => true,
  };

  @override
  Widget build(BuildContext context) => _Values(
    headers: const ['В бою'],
    rows: [
      if (stats['FreezeCharm'] == 1) ('Оберег от заморозки', ['Есть']),
      if (stats['BleedCharm'] == 1) ('Оберег от кровотечения', ['Есть']),
      if (stats['StunCharm'] == 1) ('Оберег от оглушения', ['Есть']),
      for (final entry in _names.entries)
        if (stats[entry.key] case final num value when _visible(entry.key))
          (entry.value, [_value(entry.key, value)]),
    ],
  );
}

class IncomingHitTable extends StatelessWidget {
  const IncomingHitTable(this.stats, {super.key});
  final Map<String, Object?> stats;

  static const _types = {
    'Physical': 'Физический',
    'Fire': 'Огонь',
    'Cold': 'Холод',
    'Lightning': 'Молния',
    'Chaos': 'Хаос',
  };

  bool _visible(String key) =>
      stats['Incoming${key}Hit'] != 0 ||
      stats['Estimated${key}HitTaken'] is num;

  String _amount(String key) => formatStat(stats[key] ?? 0, fractionDigits: 2);

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SizedBox(height: 8),
      AppText(
        stats['ReferencePhysicalHit'] is num
            ? 'Контрольный удар'
            : 'Заданный удар',
      ),
      _Values(
        headers: const ['До', 'После ≈'],
        rows: [
          for (final entry in _types.entries)
            if (_visible(entry.key))
              (
                entry.value,
                [
                  _amount('Incoming${entry.key}Hit'),
                  _amount('Estimated${entry.key}HitTaken'),
                ],
              ),
          ('Всего', [_amount('IncomingHit'), _amount('EstimatedHitTaken')]),
        ],
      ),
      if (stats['NoExpectedHitDamage'] == 1)
        const AppText(
          'В этом сценарии средний урон равен нулю. EHP не определено.',
        )
      else
        const AppText(
          'EHP учитывает блок, уклонение и отклонение в серии одинаковых ударов без восстановления. В таблице показан прошедший удар.',
          style: TextStyle(fontSize: 11),
        ),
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
      for (final (i, name) in pointKeys.take(list.length).indexed) {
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
        if (i < 4 || stats.containsKey(key))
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
              _cell(
                n is String ? n : formatStat(n),
                _style(context, n, i == values.length - 1),
              ),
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
