part of 'native_planner.dart';

class _Summary extends StatelessWidget {
  const _Summary(this.state);
  final NativeState state;
  @override
  Widget build(BuildContext context) {
    final report = state.report;
    final hit = report.fields('hit');
    final partial = report['status'] == 'partial';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
      decoration: BoxDecoration(
        color: const Color(0xff303e34),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: [
              Text(
                'PoE 2   /   GGG ${report["tree"] ?? "…"}   /   Go',
                style: const TextStyle(color: Colors.white70),
              ),
              Text(
                _status(partial),
                style: const TextStyle(
                  color: Color(0xffd5e7ae),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 28,
              runSpacing: 14,
              children: [
                if (state.plan['hit'] != null) ...[
                  _metric('Урон в секунду', hit['dps']),
                  _metric('Среднее попадание', hit['average']),
                  _metric('Применений в секунду', hit['rate']),
                ],
                _metric('Очков дерева', report['points']),
                _metric('Броня', report.fields('totals')['armour']),
              ],
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Одно попадание до защиты цели. План сохраняется вручную в JSON.',
            style: TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
    );
  }

  String _status(bool partial) {
    if (state.busy) return 'Пересчёт…';
    if (!state.ready) return 'Проверьте данные';
    if (partial) return 'Часть свойств пропущена';
    return identical(state.plan, examplePlan)
        ? 'Пример Воина · без сети'
        : 'Автономный план';
  }

  Widget _metric(String label, Object? value) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: const TextStyle(color: Colors.white70, fontSize: 13)),
      Text(
        state.ready ? _number(value) : '—',
        style: const TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 26,
          color: Colors.white,
        ),
      ),
    ],
  );
}

const _statNames = <String, String>{
  'life': 'Здоровье',
  'mana': 'Мана',
  'spirit': 'Дух',
  'lifePct': 'Здоровье',
  'manaPct': 'Мана',
  'spiritPct': 'Дух',
  'lifeMore': 'Множитель здоровья',
  'manaMore': 'Множитель маны',
  'heraldEfficiency': 'Эффективность резерва вестников',
  'minionEfficiency': 'Эффективность резерва приспешников',
  'otherEfficiency': 'Эффективность резерва умений без приспешников',
  'metaEfficiency': 'Эффективность резерва метаумений',
  'companionEfficiency': 'Эффективность резерва спутников',
  'spiritEfficiency': 'Эффективность резерва духа',
  'fireResist': 'Сопротивление огню',
  'coldResist': 'Сопротивление холоду',
  'lightningResist': 'Сопротивление молнии',
  'chaosResist': 'Сопротивление хаосу',
  'coldResistMax': 'Максимум сопротивления холоду',
  'lightningResistMax': 'Максимум сопротивления молнии',
  'chaosResistMax': 'Максимум сопротивления хаосу',
  'chaosResistMore': 'Множитель сопротивления хаосу',
  'lifeReservedPct': 'Резерв здоровья',
  'lifeOverride': 'Максимум здоровья',
  'manaOverride': 'Максимум маны',
  'spiritOverride': 'Максимум духа',
  'spiritPerLife': 'Единиц здоровья за 1 дух',
  'manaPerLife': 'Единиц здоровья за 1 маны',
  'strength': 'Сила',
  'dexterity': 'Ловкость',
  'intelligence': 'Интеллект',
  'armour': 'Броня',
  'evasion': 'Уклонение',
  'energyShield': 'Энергетический щит',
  'passiveBonus': 'Очки пассивов',
  'weaponConverted': 'Очки, доступные наборам',
  'armourMore': 'Множитель брони',
  'evasionMore': 'Множитель уклонения',
  'armourPct': 'Броня',
  'evasionPct': 'Уклонение',
  'energyShieldPct': 'Энергетический щит',
  'regenPct': 'Регенерация здоровья в секунду',
  'stunPct': 'Накопление оглушения',
  'damage': 'Урон',
  'melee': 'Урон в ближнем бою',
  'attack': 'Урон атак',
  'spell': 'Урон чар',
  'projectile': 'Урон снарядов',
  'physical': 'Физический урон',
  'cold': 'Урон холодом',
  'lightning': 'Урон молнией',
  'fire': 'Урон огнём',
  'chaos': 'Урон хаосом',
  'elemental': 'Урон стихиями',
  'attackSpeed': 'Скорость атак',
  'castSpeed': 'Скорость сотворения чар',
  'skillSpeed': 'Скорость умений',
  'choice': 'Характеристика на выбор',
};
const _flat = {
  'passiveBonus',
  'weaponConverted',
  'life',
  'mana',
  'spirit',
  'lifeOverride',
  'manaOverride',
  'spiritOverride',
  'spiritPerLife',
  'manaPerLife',
  'strength',
  'dexterity',
  'intelligence',
  'armour',
  'evasion',
  'energyShield',
  'choice',
};

String _bonus(String key, Object? value) {
  final absolute = key.endsWith('Override') || key.endsWith('PerLife');
  final sign = !absolute && value is num && value > 0 ? '+' : '';
  return '${_statNames[key] ?? key} $sign${_number(value)}${_flat.contains(key) ? "" : "%"}';
}

bool _inDefenceTable(PlanJson report, String key) =>
    report.fields('defenceBase').isNotEmpty &&
    const {'armour', 'evasion', 'energyShield'}.contains(key);

class _Report extends StatelessWidget {
  const _Report(this.state);
  final NativeState state;
  @override
  Widget build(BuildContext context) {
    final report = state.report;
    final hit = report.fields('hit');
    final totals = report.fields('totals');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (report.strings('issues').isNotEmpty) ...[
          _Section('Что ещё нужно учесть', [
            for (final message in report.strings('issues')) Text(message),
          ]),
          const SizedBox(height: 14),
        ],
        _Section('Итоги', [
          if (!state.ready)
            const Text('Ожидание расчёта')
          else ...[
            Wrap(
              spacing: 18,
              runSpacing: 8,
              children: [
                for (final entry in totals.entries)
                  if (!const {'life', 'mana', 'spirit'}.contains(entry.key) &&
                      !_inDefenceTable(report, entry.key))
                    Text(
                      '${_statNames[entry.key] ?? entry.key}  ${_number(entry.value)}',
                    ),
              ],
            ),
            if (totals.containsKey('life')) ...[
              const Divider(height: 24),
              ResourceTable.fromPlan(report),
            ],
            if (report.fields('defenceBase').isNotEmpty) ...[
              const Divider(height: 24),
              const Text('Защита'),
              DefenceTable.fromPlan(report),
            ],
            if (report.fields('pointBudget').isNotEmpty) ...[
              const Divider(height: 24),
              const Text('Очки дерева'),
              PointTable.fromPlan(report.fields('pointBudget')),
            ],
            if (report.fields('resistances').isNotEmpty) ...[
              const Divider(height: 24),
              const Text('Сопротивления'),
              ResistanceTable(report.fields('resistances')),
            ],
            if (hit.isNotEmpty) ...[
              const Divider(height: 24),
              _line(
                'Обычное попадание',
                '${_number(hit["min"])} – ${_number(hit["max"])}',
              ),
              _line('Увеличение урона', '${_number(hit["increasedDamage"])}%'),
              _line('Итоговый множитель', '×${_number(hit["multiplier"])}'),
              _line(
                'Увеличение скорости',
                '${_number(hit["increasedSpeed"])}%',
              ),
            ],
          ],
        ]),
        const SizedBox(height: 14),
        _Section('Путь от старта ${report["start"] ?? "…"}', [
          if (state.plan.targets.isEmpty)
            const Text('Выберите цель в списке дерева.'),
          for (final node in report.rows('nodes')) _node(context, node),
        ]),
        if (report.fields('stats').isNotEmpty && state.ready) ...[
          const SizedBox(height: 14),
          _Section('Вклад дерева', [
            for (final stat in report.fields('stats').entries)
              Text(_bonus(stat.key, stat.value)),
          ]),
        ],
      ],
    );
  }

  Widget _line(String name, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      children: [
        Expanded(child: Text(name)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
      ],
    ),
  );

  Widget _node(BuildContext context, PlanJson node) {
    final position = node['position'] as int;
    final target = state.plan.targets.contains(position);
    final stats = node.fields('stats');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Icon(
            target ? Icons.flag_outlined : Icons.circle_outlined,
            size: target ? 19 : 12,
            color: Spark.of(context).green,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$position  ·  ${node["name"]}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                if (stats.isNotEmpty)
                  Text(
                    stats.entries
                        .map((s) => _bonus(s.key, s.value))
                        .join('  ·  '),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
              ],
            ),
          ),
          if (stats.containsKey('choice')) _attribute(context, position),
        ],
      ),
    );
  }

  Widget _attribute(BuildContext context, int position) =>
      DropdownButton<String>(
        key: ValueKey('attribute-$position'),
        hint: const Text('Выбрать'),
        value: state.plan.fields('choices')['$position'] as String?,
        items: [
          for (final key in ['strength', 'dexterity', 'intelligence'])
            DropdownMenuItem(value: key, child: Text(_statNames[key]!)),
        ],
        onChanged: state.ready
            ? (value) {
                if (value != null)
                  context.read<NativePlanCubit>().field(
                    'choices',
                    '$position',
                    value,
                  );
              }
            : null,
      );
}
