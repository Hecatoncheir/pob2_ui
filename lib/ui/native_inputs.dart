part of 'native_planner.dart';

class _Targets extends StatelessWidget {
  const _Targets(this.state);
  final NativeState state;
  @override
  Widget build(BuildContext context) {
    final model = context.read<NativePlanCubit>();
    final classes = state.report.strings('classes');
    final matches = state.report.rows('matches');
    final plan = state.plan;
    return _Section('Дерево пассивных умений', [
      Wrap(
        spacing: 10,
        runSpacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(
            width: 92,
            child: TextFormField(
              key: const Key('native-level'),
              initialValue: (plan['level'] ?? 1).toString(),
              onChanged: (value) => model.level('level', value),
              decoration: const InputDecoration(
                labelText: 'Уровень',
                isDense: true,
                border: OutlineInputBorder(),
              ),
            ),
          ),
          SizedBox(
            width: 146,
            child: TextFormField(
              key: const Key('native-area-level'),
              initialValue: (plan['areaLevel'] ?? 1).toString(),
              onChanged: (value) => model.level('areaLevel', value),
              decoration: const InputDecoration(
                labelText: 'Уровень области',
                isDense: true,
                border: OutlineInputBorder(),
              ),
            ),
          ),
          DropdownButton<String>(
            key: const Key('native-class'),
            value: plan['class'] as String,
            items: [
              for (final name in classes)
                DropdownMenuItem(value: name, child: Text(name)),
            ],
            onChanged: (name) {
              if (name != null) model.changeClass(name);
            },
          ),
          TextButton.icon(
            onPressed: state.ready && plan.targets.isNotEmpty
                ? model.undo
                : null,
            icon: const Icon(Icons.undo, size: 16),
            label: const Text('Отменить цель'),
          ),
          TextButton(
            onPressed: plan.targets.isEmpty ? null : model.clear,
            child: const Text('Сбросить путь'),
          ),
        ],
      ),
      const SizedBox(height: 8),
      TextField(
        key: const Key('native-search'),
        onChanged: model.search,
        maxLength: 100,
        decoration: const InputDecoration(
          prefixIcon: Icon(Icons.search),
          counterText: '',
          hintText: 'Название на английском или номер',
          border: OutlineInputBorder(),
        ),
      ),
      const SizedBox(height: 8),
      if (matches.isEmpty && state.ready)
        const Text('Доступных совпадений нет'),
      if (matches.isNotEmpty)
        SizedBox(
          height: 160,
          child: ListView.builder(
            primary: false,
            itemExtent: 40,
            itemCount: matches.length,
            itemBuilder: (_, index) => _match(model, matches[index]),
          ),
        ),
      const SizedBox(height: 8),
      const Text(
        'Цели добавляются по порядку. Для каждой выбирается ближайший путь от уже взятых узлов.',
      ),
    ]);
  }

  Widget _match(NativePlanCubit model, PlanJson match) => ListTile(
    dense: true,
    contentPadding: EdgeInsets.zero,
    title: Text(
      match['name'] as String,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    ),
    leading: Text(match['position'].toString(), style: Spark.mono),
    trailing: Text('+${match["cost"]} очк.'),
    enabled: state.ready && state.plan.targets.length < 32,
    onTap: () => model.add(match['position'] as int),
  );
}

class _Inputs extends StatelessWidget {
  const _Inputs(this.state);
  final NativeState state;

  @override
  Widget build(BuildContext context) {
    final model = context.read<NativePlanCubit>();
    final hit = state.plan['hit'] != null;
    return _Section('Исходные значения', [
      _fields(model, 'base', const {
        'armour': 'Броня',
        'evasion': 'Уклонение',
        'energyShield': 'Энерг. щит',
        'strength': '+ Сила',
        'dexterity': '+ Ловкость',
        'intelligence': '+ Интеллект',
        'life': '+ Здоровье',
        'mana': '+ Мана',
        'spirit': '+ Дух',
      }),
      const SizedBox(height: 8),
      const Text('Зарезервировано'),
      const SizedBox(height: 10),
      _fields(model, 'reserved', const {
        'life': 'Здоровье',
        'mana': 'Мана',
        'spirit': 'Дух',
      }),
      ExpansionTile(
        title: const Text('Сопротивления'),
        tilePadding: EdgeInsets.zero,
        children: [
          _resistanceInputs(
            model,
            'resistances',
            'Прибавки к сопротивлениям, %',
          ),
          _resistanceInputs(model, 'maxResistances', 'Изменения максимумов, %'),
        ],
      ),
      ExpansionTile(
        title: const Text('Награды за задания и испытания'),
        tilePadding: EdgeInsets.zero,
        children: [
          const Text(
            'Укажите обычные очки отдельно от очков наборов. Каждое испытание даёт пару очков восхождения.',
          ),
          const SizedBox(height: 12),
          _fields(model, 'rewards', const {
            'passives': 'Обычные',
            'weapon': 'Для наборов',
            'trials': 'Испытания',
          }),
        ],
      ),
      SwitchListTile(
        title: const Text('Расчёт одного попадания'),
        contentPadding: EdgeInsets.zero,
        value: hit,
        onChanged: model.toggleHit,
      ),
      if (hit) ...[
        Wrap(
          spacing: 12,
          children: [
            _select(model, 'kind', const {
              'melee': 'Ближний бой',
              'projectileAttack': 'Атака снарядом',
              'spell': 'Чары',
              'projectileSpell': 'Чары со снарядом',
            }),
            _select(model, 'element', const {
              'physical': 'Физический',
              'cold': 'Холод',
              'fire': 'Огонь',
              'lightning': 'Молния',
              'chaos': 'Хаос',
            }),
          ],
        ),
        const SizedBox(height: 12),
        _fields(model, 'hit', const {
          'min': 'Мин. урон',
          'max': 'Макс. урон',
          'seconds': 'Время, с',
          'increasedDamage': 'Урон, +%',
          'increasedSpeed': 'Скорость, +%',
          'critChance': 'Шанс крита, %',
          'critBonus': 'Бонус крита, %',
          'moreDamage': 'Множители, %',
        }),
        const SizedBox(height: 12),
        const Text(
          'Множители указывайте через пробел. Например, 20 и −10 применяются как ×1,2 и ×0,9.',
        ),
      ],
    ]);
  }

  Widget _resistanceInputs(NativePlanCubit model, String key, String label) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label),
          const SizedBox(height: 10),
          _fields(model, key, const {
            'fire': 'Огонь',
            'cold': 'Холод',
            'lightning': 'Молния',
            'chaos': 'Хаос',
          }),
          const SizedBox(height: 12),
        ],
      );

  Widget _select(
    NativePlanCubit model,
    String key,
    Map<String, String> labels,
  ) => DropdownButton<String>(
    value: state.plan.fields('hit')[key] as String?,
    items: [
      for (final name in labels.entries)
        DropdownMenuItem(value: name.key, child: Text(name.value)),
    ],
    onChanged: (value) {
      if (value != null) model.field('hit', key, value);
    },
  );

  Widget _fields(
    NativePlanCubit model,
    String section,
    Map<String, String> labels,
  ) => LayoutBuilder(
    builder: (_, constraints) => Wrap(
      spacing: 10,
      runSpacing: 13,
      children: [
        for (final item in labels.entries)
          SizedBox(
            width: constraints.maxWidth >= 410
                ? (constraints.maxWidth - 20) / 3
                : (constraints.maxWidth - 10) / 2,
            child: TextFormField(
              key: ValueKey('$section.${item.key}'),
              initialValue: _initial(section, item.key),
              onChanged: (text) =>
                  model.field(section, item.key, _value(item.key, text)),
              decoration: InputDecoration(
                isDense: true,
                border: const OutlineInputBorder(),
                labelText: item.value,
              ),
            ),
          ),
      ],
    ),
  );

  String _initial(String section, String key) {
    final n = state.plan.fields(section)[key];
    if (n is List<Object?>) return n.join(' ');
    return n?.toString() ?? (key == 'moreDamage' ? '' : '0');
  }

  Object _value(String key, String text) {
    final s = text.trim().replaceAll(',', '.').replaceAll('−', '-');
    if (key == 'moreDamage') {
      if (s.isEmpty) return <num>[];
      return s.split(RegExp(r'\s+')).map(_parse).toList();
    }
    return s.isEmpty ? 0 : _parse(s);
  }

  Object _parse(String text) {
    final n = num.tryParse(text);
    return n != null && n.isFinite ? n : text;
  }
}
