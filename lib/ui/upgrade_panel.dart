import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/build_report.dart';
import '../domain/engine_session.dart';
import '../domain/node_power.dart';
import '../domain/skill_gem.dart';
import '../domain/upgrade_plan.dart';
import 'core/app_text.dart';
import 'core/panels.dart';
import 'item_editor_dialog.dart';
import 'node_power_cubit.dart';
import 'trade_search_dialog.dart';
import 'workshop_cubit.dart';

class UpgradePanel extends StatefulWidget {
  const UpgradePanel(this.model, this.report, {super.key});
  final WorkshopCubit model;
  final BuildReport report;
  @override
  State<UpgradePanel> createState() => _UpgradePanelState();
}

class _UpgradePanelState extends State<UpgradePanel> {
  WorkshopCubit get model => widget.model;
  BuildReport get report => widget.report;
  late final power = NodePowerCubit(
    model.engine,
    model.loadTreeSceneImages,
    sharedMetrics: model.readSharedPowerMetrics,
    sharedPower: model.watchSharedPower,
    withPreview: model.withWorkbenchPreview,
    loadPreviewImages: model.loadPreviewTreeSceneImages,
  );
  String slot = 'Ring 1';
  String? status;
  bool loading = false;
  List<String> supports = [];
  @override
  void dispose() {
    power.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: PanelExpansionTile(
      title: 'Улучшения сборки',
      children: [
        ...resourceNeeds(report).map((text) => AppText(text)),
        for (final row in jsonRows(report.raw['equipmentNeeds']))
          _attribute(row),
        const Divider(height: 24),
        _equipment(),
        const Divider(height: 24),
        _paths(),
        const Divider(height: 24),
        _supports(),
      ],
    ),
  );
  Widget _attribute(JsonMap row) {
    final key = row['stat'];
    final name =
        const {'Str': 'Сила', 'Dex': 'Ловкость', 'Int': 'Интеллект'}[key] ??
        key;
    final amount = row['missing'] as num;
    return AppText(
      '$name · ${report.stats[key]} / ${row['minimum']} · не хватает $amount',
    );
  }

  Widget _equipment() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Wrap(
        spacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          DropdownButton<String>(
            value: slot,
            onChanged: (v) => setState(() => slot = v ?? slot),
            items: [
              for (final pair in const {
                'Ring 1': 'Кольцо I',
                'Ring 2': 'Кольцо II',
                'Helmet': 'Шлем',
                'Boots': 'Обувь',
                'Belt': 'Пояс',
                'Amulet': 'Амулет',
              }.entries)
                DropdownMenuItem(value: pair.key, child: AppText(pair.value)),
            ],
          ),
          OutlinedButton(
            onPressed: () => showItemEditor(context, model, slot),
            child: const AppText('Сравнить предмет'),
          ),
        ],
      ),
      const AppText(
        'До предела сопротивления. При замене учтите потерю свойств старого предмета.',
      ),
      Wrap(
        spacing: 8,
        runSpacing: 6,
        children: [
          for (final need in resistanceNeeds(report))
            ActionChip(
              label: AppText('${need.element} +${need.amount}%'),
              onPressed: model.tradeSearch.available
                  ? () => showTradeSearch(
                      context,
                      model,
                      slot,
                      minima: {need.stat: need.amount},
                    )
                  : null,
            ),
        ],
      ),
      if (resistanceNeeds(report).isNotEmpty)
        const AppText(
          'Нажмите на сопротивление, чтобы подготовить фильтр торговли.',
        ),
    ],
  );
  Future<void> _rank(String stat) async {
    await power.configure((stat: stat, distance: 3, allocation: 'unallocated'));
    if (mounted) await power.calculate();
  }

  Widget _paths() => BlocBuilder<NodePowerCubit, NodePowerState>(
    bloc: power,
    builder: (context, state) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AppText('Лучшие пути в пределах трёх очков'),
        Wrap(
          spacing: 8,
          children: [
            for (final metric in const {
              'FullDPS': 'DPS на очко',
              'EffectiveHitPool': 'EHP на очко',
              'Str': 'Сила',
              'Dex': 'Ловкость',
              'Int': 'Интеллект',
            }.entries)
              OutlinedButton(
                onPressed: state.progress == null
                    ? () => _rank(metric.key)
                    : null,
                child: AppText(metric.value),
              ),
          ],
        ),
        if (state.progress != null) const LinearProgressIndicator(),
        if (state.error case final String error) AppText(error),
        if (state.report case final NodePowerReport result)
          _pathResults(result, state.options.stat),
      ],
    ),
  );
  Widget _pathResults(NodePowerReport value, String stat) {
    final allocated = (report.raw['allocatedNodes'] as List? ?? [])
        .whereType<int>()
        .toSet();
    final paths = bestPaths(value, allocated);
    if (paths.isEmpty)
      return const AppText('Нет путей с положительным приростом');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText('$stat · суммарно и на одно очко'),
        for (final p in paths)
          AppText(
            "${p['name']} №${p['id']} · +${pathTotal(p).toStringAsFixed(2)} за ${p['pathDist']} очк. · ${p['pathPowerStr']}",
          ),
      ],
    );
  }

  Widget _supports() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      OutlinedButton(
        onPressed: loading || model.skillSupportSource == null ? null : _find,
        child: const AppText('Подобрать поддержки основного умения'),
      ),
      if (loading) const LinearProgressIndicator(),
      if (status case final String text) AppText(text),
      for (final line in supports) AppText(line),
    ],
  );
  Future<void> _find() async {
    setState(() {
      loading = true;
      supports = [];
      status = null;
    });
    try {
      await _compare();
    } catch (e) {
      if (mounted) setState(() => status = e.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _compare() async {
    final source = model.skillSupportSource!;
    final group = report.skillGroups
        .where((g) => g['id'] == report.groupSelector['selected'])
        .firstOrNull;
    if (group == null) throw const FormatException('Выберите основное умение');
    final gems = groupGemDrafts(group).toList();
    if (gems.isEmpty || !gems.first.enabled || gems.first.gem.support)
      throw const FormatException('Нет активного камня');
    final limit = gems.first.gem.supportSocketCount;
    final replace = limit != null && limit > 0 && gems.length - 1 == limit;
    if (replace) gems.removeLast();
    final EngineSupportDraft draft = (
      groupId: group['id'] as int,
      targetIndex: 1,
      gems: groupGemRequests(gems, group),
    );
    final opts = await model.readSkillSupports(source, draft, saved: !replace);
    final names = {
      for (final gem in await model.catalogs.gems()) gem.id: gem.name,
    };
    final rows = await _batches(source, draft, opts.ids.toList());
    if (!mounted) return;
    setState(() {
      status = replace
          ? 'Замена последней поддержки. Прирост от группы без неё.'
          : 'Прирост DPS одного умения. Проверьте стоимость и вместимость.';
      supports = _ranked(rows, names);
    });
  }

  Future<List<EngineSupportVariant>> _batches(
    WorkshopSkillSource source,
    EngineSupportDraft draft,
    List<String> ids,
  ) async {
    final results = <EngineSupportVariant>[];
    for (int i = 0; i < ids.length && mounted; i += 8) {
      final batch = ids.skip(i).take(8).toList();
      final result = await model.compareSkillSupports(source, draft, batch);
      results.addAll(result.results);
      if (mounted)
        setState(
          () => status =
              'Проверено поддержек · ${results.length} / ${ids.length}',
        );
    }
    return results;
  }

  List<String> _ranked(
    List<EngineSupportVariant> rows,
    Map<String, String> names,
  ) {
    final ok = rows
        .where((v) => v.error == null && (v.delta ?? 0) > 0)
        .toList();
    if (ok.isEmpty) return ['Нет рассчитанных улучшений'];
    return [
      for (final v in orderedSupportResults(ok, bestFirst: true).take(5))
        '${names[v.id] ?? v.id} · +${v.delta!.toStringAsFixed(2)} DPS',
    ];
  }
}
