import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as path;

import '../data/league_service.dart';
import '../domain/build_report.dart';
import '../domain/game_version.dart';
import 'core/motion.dart';
import 'core/markdown_label.dart';
import 'core/search_query_bloc.dart';
import 'league_cubit.dart';
import 'workshop_cubit.dart';

class LeagueButton extends StatelessWidget {
  const LeagueButton(this.model, {super.key});
  final WorkshopCubit model;

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    key: const Key('league-button'),
    icon: const Icon(Icons.sync_alt, size: 18),
    label: const Text('Смена лиги'),
    onPressed: model.state.busy
        ? null
        : () => sparkDialog<void>(
            context,
            BlocProvider(
              create: (_) => LeagueCubit(
                LeagueService(
                  model.components.engineExecutable ?? model.engine.executable,
                  model.components.store.root,
                ),
              )..checkArchive(),
              child: LeagueDialog(model: model),
            ),
            barrierDismissible: false,
          ),
  );
}

class LeagueDialog extends StatelessWidget {
  const LeagueDialog({super.key, this.model});
  final WorkshopCubit? model;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<LeagueCubit>();
    final state = context.watch<LeagueCubit>().state;
    return PopScope(
      canPop: !state.busy,
      child: AlertDialog(
        title: const Text('Смена лиги'),
        scrollable: true,
        content: SizedBox(
          width: 660,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Текущая лига · ${GameVersion.league} · дерево ${GameVersion.tree}',
              ),
              const SizedBox(height: 14),
              const Text(
                'Мастерская сохраняет данные каждого выпуска автоматически. Чтобы сохранить ещё и сборку, заметки и показатели до обновления, выберите XML и нажмите «Сохранить снимок».',
              ),
              const SizedBox(height: 10),
              _buildRow(state, cubit),
              const Divider(height: 28),
              const Text(
                'После обновления выберите прежний снимок. Если он уже содержит сборку, оставьте выбор XML пустым.',
              ),
              const SizedBox(height: 10),
              _sourceRow(state, cubit),
              if (state.busy) const LinearProgressIndicator(),
              if (state.message case final message?)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: SelectableText(message),
                ),
              if (state.report case final report?) LeagueResult(report),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: state.busy ? null : () => Navigator.pop(context),
            child: const Text('Закрыть'),
          ),
          FilledButton(
            onPressed: state.busy ? null : cubit.compare,
            child: const Text('Сравнить'),
          ),
          if (state.report?['preview'] is String)
            FilledButton(
              onPressed: state.busy ? null : () => cubit.save(false),
              child: const Text('Сохранить копию XML'),
            ),
        ],
      ),
    );
  }

  Widget _buildRow(LeagueState state, LeagueCubit cubit) {
    final active = model?.state.library.active;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        OutlinedButton(
          onPressed: state.busy ? null : () => cubit.open(false),
          child: MarkdownLabel(state.build?.name ?? 'Выбрать XML'),
        ),
        if (state.build != null)
          TextButton(
            onPressed: state.busy ? null : () => cubit.selectBuild(null),
            child: const Text('Убрать XML'),
          )
        else if (active != null)
          TextButton(
            onPressed: state.busy
                ? null
                : () => cubit.selectBuild((
                    name: active.title,
                    read: () => model!.library.read(active.id),
                  )),
            child: const Text('Текущая сохранённая сборка'),
          ),
        OutlinedButton(
          onPressed: state.busy ? null : () => cubit.save(true),
          child: const Text('Сохранить снимок'),
        ),
      ],
    );
  }

  Widget _sourceRow(LeagueState state, LeagueCubit cubit) => Wrap(
    spacing: 8,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      Text(
        state.source == null
            ? 'Архив GGG ${GameVersion.previousTree} · только дерево'
            : path.basename(state.source!),
      ),
      OutlinedButton(
        onPressed: state.busy ? null : () => cubit.open(true),
        child: const Text('Выбрать снимок'),
      ),
      if (state.source != null)
        TextButton(
          onPressed: state.busy ? null : () => cubit.selectSource(null),
          child: const Text('Вернуть архив GGG'),
        ),
    ],
  );
}

class LeagueResult extends StatelessWidget {
  const LeagueResult(this.data, {super.key});
  final LeagueJson data;

  static const _names = {
    'classes': 'Классы',
    'ascendancies': 'Восхождения',
    'nodes': 'Узлы',
    'overrides': 'Варианты узлов',
    'gems': 'Камни',
    'items': 'Базы предметов',
    'rules': 'Правила расчёта',
  };

  @override
  Widget build(BuildContext context) {
    final changes = data['changes'] as LeagueJson;
    final from = data['from'] as LeagueJson;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(height: 24),
        Text(
          '${from["league"]} · ${from["tree"]}  →  ${GameVersion.league} · ${GameVersion.tree}',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        if (data['progressionSteps'] case final int count)
          Text('Проверено этапов прокачки · $count'),
        if (data['stages'] case final List<dynamic> stages)
          _StageList(stages.cast<LeagueJson>()),
        if (data['issueDiff'] case final LeagueJson changes)
          _IssueDiff(changes),
        _messages('Перенос остановлен', data['conflicts']),
        _messages('Изменения в сборке', data['affected']),
        if (data['after'] is LeagueJson) _Numbers(data),
        _messages('Ограничения', data['warnings']),
        const SizedBox(height: 12),
        const Text('Добавлено  /  удалено  /  изменено'),
        for (final entry in _names.entries)
          if (changes[entry.key] case final LeagueJson group)
            _Group(entry.value, group),
      ],
    );
  }

  Widget _messages(String title, Object? values) {
    if (values is! List || values.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: SelectableText('$title\n• ${values.join("\n• ")}'),
    );
  }
}

class _IssueDiff extends StatelessWidget {
  const _IssueDiff(this.diff);
  final LeagueJson diff;

  @override
  Widget build(BuildContext context) {
    final added = (diff['added'] as List).cast<LeagueJson>();
    final removed = (diff['removed'] as List).cast<LeagueJson>();
    if (added.isEmpty && removed.isEmpty)
      return const Text('Состав ограничений не изменился');
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      title: Text(
        'Ограничения · появилось ${added.length}, исчезло ${removed.length}',
      ),
      children: [
        for (final issue in added) _row('+', issue),
        for (final issue in removed) _row('−', issue),
      ],
    );
  }

  Widget _row(String marker, LeagueJson issue) => Align(
    alignment: Alignment.centerLeft,
    child: SelectableText('$marker ${issue["message"]} · ${issue["path"]}'),
  );
}

class _Group extends StatelessWidget {
  const _Group(this.title, this.group);
  String _description(LeagueJson e) => [
    '${e["id"]} · ${(e["fields"] as List).join(", ")}',
    if (e["before"] case final List<dynamic> lines)
      'Было · ${lines.join(" · ")}',
    if (e["after"] case final List<dynamic> lines)
      'Стало · ${lines.join(" · ")}',
  ].join("\n");
  final String title;
  final LeagueJson group;

  Widget _list(BuildContext context, List<LeagueJson> entries, String query) {
    final results = query.isEmpty
        ? entries
        : entries
              .where(
                (e) => '${e["name"]} ${_description(e)}'.toLowerCase().contains(
                  query,
                ),
              )
              .toList();
    return Column(
      children: [
        TextField(
          key: const Key('league-search'),
          decoration: const InputDecoration(
            hintText: 'Название, ID или свойство',
          ),
          onChanged: (s) =>
              context.read<SearchQueryBloc>().add(SearchQueryChanged(s.trim())),
        ),
        if (results.isEmpty) const Text('Совпадений нет'),
        Expanded(
          child: ListView.builder(
            itemCount: results.length,
            itemBuilder: (_, i) => ListTile(
              title: Text(results[i]['name'] as String),
              subtitle: SelectableText(_description(results[i])),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final entries = (group['entries'] as List?)?.cast<LeagueJson>() ?? [];
    return TextButton(
      onPressed: entries.isEmpty
          ? null
          : () => sparkDialog<void>(
              context,
              AlertDialog(
                title: Text(title),
                content: SizedBox(
                  width: 640,
                  height: 400,
                  child: BlocProvider(
                    create: (_) => SearchQueryBloc(),
                    child: BlocBuilder<SearchQueryBloc, String>(
                      builder: (context, query) =>
                          _list(context, entries, query),
                    ),
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Закрыть'),
                  ),
                ],
              ),
            ),
      child: Row(
        children: [
          Expanded(child: Text(title)),
          Text(
            '${group["added"]}  /  ${group["removed"]}  /  ${group["changed"]}',
          ),
        ],
      ),
    );
  }
}

class _StageList extends StatelessWidget {
  const _StageList(this.stages);
  final List<LeagueJson> stages;

  @override
  Widget build(BuildContext context) => ExpansionTile(
    tilePadding: EdgeInsets.zero,
    title: const Text('Показатели этапов'),
    children: [for (final (i, stage) in stages.indexed) _stage(i + 1, stage)],
  );

  Widget _stage(int index, LeagueJson stage) {
    final after = stage['after'] as LeagueJson;
    final before = stage['before'] as LeagueJson?;
    final stats = after['stats'] as LeagueJson;
    final dps = stats['FullDPS'];
    final warnings = after['warnings'] as int;
    return ExpansionTile(
      title: Text('Этап $index · уровень ${after["level"]}'),
      subtitle: Text(
        [
          if (dps is num)
            'DPS ротации · ${formatStat(dps, fractionDigits: 2)}'
          else
            'DPS ротации не рассчитан',
          if (warnings != 0) 'Ограничений · $warnings',
        ].join('   '),
      ),
      children: [
        if (stage['issueDiff'] case final LeagueJson changes)
          _IssueDiff(changes),
        _Numbers({
          'before': before?['stats'],
          'after': stats,
          'status': after['status'],
        }),
      ],
    );
  }
}

class _Numbers extends StatelessWidget {
  const _Numbers(this.data);
  final LeagueJson data;
  static const mainStats = {
    'Life',
    'Mana',
    'Spirit',
    'Armour',
    'Evasion',
    'EnergyShield',
    'HitDPS',
    'FullDPS',
    'EffectiveHitPool',
    'ColdResist',
    'FireResist',
    'LightningResist',
    'ChaosResist',
  };

  Iterable<String> metrics(LeagueJson? before, LeagueJson after) sync* {
    final keys = {...?before?.keys, ...after.keys};
    if (before != null) {
      yield* keys.where((key) => before[key] != after[key]);
      keys.removeWhere((key) => before[key] != after[key]);
    }
    yield* mainStats.where(keys.contains);
  }

  String value(String key, Object? n) => formatStat(
    n,
    fractionDigits: n is num && n != n.roundToDouble() ? 2 : 0,
    suffix: resistanceLabels.containsKey(key) ? '%' : '',
  );

  @override
  Widget build(BuildContext context) {
    final before = data['before'] as LeagueJson?;
    final after = data['after'] as LeagueJson;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 14),
        Text(
          before == null ? 'После переноса' : 'До и после переноса',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        if (data['status'] == 'partial')
          const Text('Часть механик не учтена. Проверьте ограничения расчёта.'),
        for (final key in metrics(before, after))
          Row(
            children: [
              Expanded(child: Text(resistanceLabels[key] ?? statLabel(key))),
              if (before != null) Text('${value(key, before[key])}  →  '),
              Text(value(key, after[key])),
            ],
          ),
      ],
    );
  }
}
