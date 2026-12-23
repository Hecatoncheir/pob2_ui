import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/build_report.dart';
import '../domain/condition_definition.dart';
import '../domain/encounter_settings.dart';
import 'catalog_cubit.dart';
import 'condition_dialog.dart';
import 'core/app_text.dart';
import 'core/language_scope.dart';
import 'core/panels.dart';
import 'core/spark_theme.dart';
import 'core/ui_translation.dart';
import 'party_effects_dialog.dart';
import 'workshop_cubit.dart';
import 'workshop_state.dart';

class ConditionsView extends StatefulWidget {
  const ConditionsView({super.key, required this.model});
  final WorkshopCubit model;
  @override
  State<ConditionsView> createState() => _ConditionsViewState();
}

class _ConditionsViewState extends State<ConditionsView> {
  String section = '';
  static const rotationKeys = {
    'battleScenario',
    'combatMode',
    'hitRecently',
    'hasEnergyShield',
    'fullEnergyShield',
    'initialShield',
    'incomingInterval',
    'spikeDetonateEvery',
    'wallSegments',
    'wallBreakDelay',
    'iceCrystalDelay',
    'iceCrystalSelf',
    'wallSlam',
    'meleeHitsPerSecond',
    'arcticInitialStages',
    'contagionSpreads',
    'tornadoFire',
    'tornadoCold',
    'tornadoLightning',
    'minionTravelSeconds',
    'minionLifetime',
    'trapKillsPerSecond',
    'trapAilmentsPerKill',
    'electrocuteConsumeRate',
    'selfWitheredStacks',
    'incomingDot',
    'stealthBrokenRecently',
    'inStealth',
    'trapDetonate',
    'trapStealth',
    'trapSecondaryHits',
    'detonateDistance',
    'projectilesThroughGas',
    'spellsEchoedRecently',
    'trapsOnTarget',
    'trapDelay',
    'trapLifetime',
    'trapRearms',
    'trapChilled',
    'stormOrder',
    'rotationSeconds',
    'skipRemnants',
    'independentCooldowns',
    'pickupDelay',
    'singleOrbCast',
    'outsideOrbs',
    'rainCoverage',
    'initialMana',
    'initialLife',
    'physicalHit',
    'lightningHit',
    'coldHit',
    'fireHit',
    'chaosHit',
  };

  Set<String> get missing => widget.model.state.report?.missingConditions ?? {};
  bool _visible(String id) => switch (section) {
    'missing' => missing.contains(id),
    'target' =>
      id.startsWith('enemy') ||
          const {
            'useEnemyArmour',
            'nearbyEnemies',
            'presenceDistance',
            'thresholdMode',
            'shockChance',
            'electrocutionThreshold',
            'freezeThreshold',
          }.contains(id),
    'rotation' => rotationKeys.contains(id),
    _ => true,
  };

  void _filter(String value) {
    setState(() => section = value);
    catalog.configured(value == 'configured');
  }

  Widget _chip(String title, String value) => ChoiceChip(
    label: AppText(title),
    selected: section == value,
    onSelected: (_) => _filter(section == value ? '' : value),
  );

  late final catalog = CatalogCubit(_readConditions);

  Future<List<ConditionDefinition>> _readConditions() async {
    final definitions = widget.model.state.report?.raw['conditionDefinitions'];
    if (definitions is List) {
      return jsonRows(definitions)
          .map(ConditionDefinition.fromJson)
          .toList(growable: false);
    }
    return widget.model.catalogs.conditions();
  }

  bool _hasEngineConditions(WorkshopState state) =>
      state.report?.raw['conditionDefinitions'] is List;
  @override
  void initState() {
    super.initState();
    catalog.load();
  }

  @override
  void dispose() {
    catalog.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      BlocListener<WorkshopCubit, WorkshopState>(
        bloc: widget.model,
        listenWhen: (previous, current) =>
            _hasEngineConditions(previous) != _hasEngineConditions(current),
        listener: (_, _) => catalog.load(),
        child:
            BlocBuilder<
              CatalogCubit<ConditionDefinition>,
              CatalogState<ConditionDefinition>
            >(
              bloc: catalog,
              builder: (context, state) => Padding(
                padding: EdgeInsets.all(_short(context) ? 12 : 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!_short(context))
                      const SectionHeading(
                        'Условия расчёта',
                        subtitle: 'Эти настройки влияют на показатели сборки',
                      ),
                    _search(context),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _chip('Все', ''),
                        _chip('Заданные', 'configured'),
                        if (_hasEngineConditions(widget.model.state)) ...[
                          _chip('Противник', 'target'),
                          _chip('Ротация', 'rotation'),
                          if (missing.isNotEmpty || section == 'missing')
                            _chip('Уточнить · ${missing.length}', 'missing'),
                        ],
                        if (!_compact(context))
                          _partyButton(context, compact: false),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Expanded(child: _results(context, state)),
                  ],
                ),
              ),
            ),
      );

  bool _short(BuildContext context) => MediaQuery.sizeOf(context).height < 550;

  bool _compact(BuildContext context) =>
      MediaQuery.sizeOf(context).width < 620 || _short(context);

  Widget _search(BuildContext context) => Row(
    children: [
      Expanded(
        child: TextField(
          key: const Key('condition-search'),
          onChanged: catalog.search,
          decoration: const InputDecoration(
            hint: AppText('Найти условие'),
            prefixIcon: Icon(Icons.search, size: 19),
          ),
        ),
      ),
      if (_compact(context)) ...[
        const SizedBox(width: 4),
        _partyButton(context, compact: true),
      ],
    ],
  );

  Widget _partyButton(BuildContext context, {required bool compact}) {
    const key = Key('party-effects');
    final open = widget.model.canEditParty
        ? () => showPartyEffects(context, widget.model)
        : null;
    if (compact) {
      return IconButton(
        key: key,
        tooltip: translateUi(context, 'Эффекты союзников'),
        icon: const Icon(Icons.groups_outlined),
        onPressed: open,
      );
    }
    return OutlinedButton(
      key: key,
      onPressed: open,
      child: const AppText('Эффекты союзников'),
    );
  }

  Widget _results(
    BuildContext context,
    CatalogState<ConditionDefinition> state,
  ) {
    if (state.loading) return const Center(child: CircularProgressIndicator());
    if (state.error != null)
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppText('Не удалось прочитать каталог: ${state.error}'),
            TextButton(
              onPressed: catalog.load,
              child: const AppText('Повторить загрузку'),
            ),
          ],
        ),
      );
    final entries = _entries(context, state);
    if (entries.isEmpty)
      return const Center(child: AppText('Условия не найдены'));
    return ListView.builder(
      key: const Key('condition-catalog'),
      itemCount: entries.length,
      itemBuilder: (context, index) => _entry(context, entries[index]),
    );
  }

  List<ConditionDefinition> _entries(
    BuildContext context,
    CatalogState<ConditionDefinition> state,
  ) {
    final query = state.query.trim().toLowerCase();
    final configured = widget.model.state.report!.config;
    final entries = state.entries.where((entry) {
      if (!_visible(entry.id)) return false;
      if (state.configuredOnly && !configured.containsKey(entry.id))
        return false;
      return '${entry.id} ${entry.name} ${translateGame(context, entry.label)}'
          .toLowerCase()
          .contains(query);
    }).toList();
    entries.sort((a, b) => _order(a).compareTo(_order(b)));
    return entries;
  }

  String _order(ConditionDefinition entry) {
    const priority = [
      'battleScenario',
      'combatMode',
      'enemyProfile',
      'thresholdMode',
      'enemyAilmentThreshold',
      'electrocutionThreshold',
      'initialShield',
      'incomingInterval',
      'hitRecently',
      'hasEnergyShield',
      'fullEnergyShield',
      'enemyLevel',
      'areaLevel',
      'enemyLife',
      'useEnemyArmour',
      'enemyArmour',
      'enemyArmourBreak',
      'enemyArmourBreakRemaining',
      'enemyBrokenArmour',
      'enemySunderedArmour',
      'enemyPhysicalReduction',
      'stormOrder',
      'rotationSeconds',
    ];
    final index = priority.indexOf(entry.id);
    return index >= 0
        ? index.toString().padLeft(2, '0')
        : '99${entry.name.toLowerCase()}';
  }

  String _subtitle(ConditionDefinition entry) {
    final report = widget.model.state.report!;
    final id = entry.id;
    if (missing.contains(id)) return 'Требуются данные';
    final hint =
        report.inactiveCondition(id) ??
        report.thresholdLabel(id) ??
        report.baselineLabel(id);
    if (hint != null) return hint;
    if (report.config.containsKey(id)) return _value(entry, report.config[id]);
    return _automatic(entry);
  }

  Widget _entry(BuildContext context, ConditionDefinition entry) {
    final report = widget.model.state.report!;
    final config = report.config;
    final inactive = report.inactiveCondition(entry.id) != null;
    return ListTile(
      enabled: !inactive,
      key: ValueKey('condition-${entry.id}'),
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      title: AppText(
        entry.label,
        game: true,
        style: const TextStyle(fontSize: 13),
      ),
      subtitle: AppText(
        _subtitle(entry),
        game: true,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 12,
          color: missing.contains(entry.id)
              ? Spark.of(context).warning
              : config.containsKey(entry.id)
              ? Spark.of(context).green
              : Spark.of(context).muted,
        ),
      ),
      trailing: const Icon(Icons.chevron_right, size: 18),
      onTap: widget.model.state.busy || !entry.editable || inactive
          ? null
          : () => showConditionEditor(context, widget.model, entry),
    );
  }

  String _automatic(ConditionDefinition entry) => switch (entry.id) {
    'battleScenario' => entry.choices.firstOrNull?['label'] as String? ?? '—',
    'combatMode' =>
      'Авто · ${widget.model.state.report!.combatLabel ?? 'Начало боя'}',
    'thresholdMode' => 'Оценивать незаданные пороги',
    'electrocutionThreshold' => 'Не задано',
    'useEnemyArmour' => 'Авто по уровню цели',
    'enemyProfile' => 'По условиям сборки',
    'stormOrder' => 'Гроза → сферы → прямые чары',
    'enemyResistanceVariant' => 'Вариант 1',
    _ => _automaticTarget(entry),
  };

  String _automaticTarget(ConditionDefinition entry) {
    final r = widget.model.state.report!;
    if (entry.id == 'enemyBrokenArmour' &&
        r.stats.containsKey('EnemyPhysicalHitTakenPct')) {
      return 'Да';
    }
    if (entry.id == 'enemyArmour' && r.stats.containsKey('EnemyArmour')) {
      return 'Авто · ${formatStat(r.stats["EnemyBaseArmour"])}';
    }
    if (!entry.id.startsWith('enemy')) return 'По умолчанию';
    final key = 'E${entry.id.substring(1)}';
    final value = r.stats[key];
    if (value is! num) return 'Не задано';
    if (entry.id.endsWith('Resist')) {
      return r.opponentSources[entry.id] == 'template'
          ? 'Шаблон GGG · ${formatStat(value)}%'
          : 'По умолчанию · ${formatStat(value)}%';
    }
    return 'Авто · ${formatStat(value)}';
  }

  String _value(ConditionDefinition entry, dynamic value) {
    if (value is bool) return value ? 'Включено' : 'Выключено';
    final choice = entry.choices
        .where((choice) => choice['value'] == value)
        .firstOrNull;
    return choice == null ? '$value' : '${choice['label']}';
  }
}
