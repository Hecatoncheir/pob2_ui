import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../data/market_repository.dart';
import '../data/trade_browser.dart';
import '../domain/build_report.dart';
import '../domain/market_book.dart';
import 'core/app_text.dart';
import 'core/motion.dart';
import 'core/panels.dart';
import 'equipment_presentation.dart';
import 'item_editor_dialog.dart';
import 'market_cubit.dart';
import 'market_currency_panel.dart';
import 'market_forms.dart';
import 'market_price_panel.dart';
import 'trade_search_dialog.dart';
import 'workshop_cubit.dart';

Future<void> showMarket(
  BuildContext context,
  WorkshopCubit model, [
  String? slot,
]) => sparkDialog<void>(
  context,
  MarketDialog(model, model.marketRepository(), slot: slot),
);

class MarketDialog extends StatelessWidget {
  const MarketDialog(this.model, this.repository, {super.key, this.slot});
  final WorkshopCubit model;
  final MarketRepository repository;
  final String? slot;
  @override
  Widget build(BuildContext context) => Dialog(
    insetPadding: const EdgeInsets.all(14),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 1060, maxHeight: 780),
      child: MarketWorkspace(model, repository, slot: slot, dialog: true),
    ),
  );
}

class MarketWorkspace extends StatefulWidget {
  const MarketWorkspace(
    this.model,
    this.repository, {
    super.key,
    this.slot,
    this.dialog = false,
  });
  final WorkshopCubit model;
  final MarketRepository repository;
  final String? slot;
  final bool dialog;

  @override
  State<MarketWorkspace> createState() => _MarketState();
}

String _n(dynamic n) {
  if (n is! num) return '—';
  return n
      .toStringAsFixed(n.abs() < 0.1 ? 6 : 2)
      .replaceFirst(RegExp(r'\.?0+$'), '');
}

String _delta(dynamic n) => n is num && n > 0 ? '+${_n(n)}' : _n(n);

class _MarketState extends State<MarketWorkspace> {
  late final editor = MarketCubit(widget.repository)..run('read');
  late String slot = widget.slot ?? 'Ring 1';
  static const tabs = [
    'Подбор',
    'Предложения',
    'Сравнение',
    'Валюты',
    'Покупки',
    'Цены',
  ];
  late int page = widget.dialog ? 0 : 5;
  MarketOffer? priceOffer;
  bool byEfficiency = false;
  MarketState get current => editor.state;
  MarketBook get book => current.book!;
  String money(num? value) =>
      value == null ? 'нет курса' : '${_n(value)} ${book.unit}';
  @override
  void dispose() {
    editor.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(18),
    child: BlocBuilder<MarketCubit, MarketState>(
      bloc: editor,
      builder: (context, state) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _header(),
          if (state.busy) const LinearProgressIndicator(),
          if (state.error != null) _error(state.error!),
          if (state.book != null)
            Expanded(
              child: AbsorbPointer(absorbing: state.busy, child: _workspace()),
            ),
        ],
      ),
    ),
  );
  Widget _header() => Row(
    children: [
      Expanded(
        child: AppText(
          [
            'Рынок',
            widget.repository.league,
            if (!widget.dialog && widget.model.state.library.active != null)
              widget.model.state.library.active!.title,
          ].join(' · '),
          style: Theme.of(context).textTheme.titleLarge,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      IconButton(
        tooltip: 'Обновить список',
        onPressed: current.busy ? null : () => editor.run('read'),
        icon: const Icon(Icons.refresh),
      ),
      if (widget.dialog)
        IconButton(
          tooltip: 'Закрыть',
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.close),
        ),
    ],
  );
  Widget _error(String message) => AppText(
    message,
    maxLines: 3,
    overflow: TextOverflow.ellipsis,
    style: TextStyle(color: Theme.of(context).colorScheme.error),
  );

  Widget _workspace() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final index
                in (widget.dialog
                    ? const [0, 1, 2, 3, 4, 5]
                    : const [5, 0, 1, 2, 3, 4]))
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  key: ValueKey('market-tab-$index'),
                  showCheckmark: false,
                  selected: page == index,
                  label: AppText(tabs[index]),
                  onSelected: (_) => setState(() {
                    page = index;
                    priceOffer = null;
                  }),
                ),
              ),
          ],
        ),
      ),
      const SizedBox(height: 10),
      Expanded(
        child: ListView(
          key: ValueKey(page),
          padding: const EdgeInsets.only(right: 8),
          children: [_summary(), const SizedBox(height: 16), ..._page()],
        ),
      ),
    ],
  );
  Widget _summary() => SurfacePanel(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
    child: Wrap(
      spacing: 20,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _metric('Бюджет', book.budget == 0 ? 'Без лимита' : money(book.budget)),
        _metric('В плане', money(book.total('plan'))),
        _metric('Потрачено', money(book.total('bought'))),
        if (book.budget > 0) _metric('Остаток', money(book.remaining)),
        if (book.rate > 0) _metric('Курс', '${_n(book.rate)} ex/div'),
        OutlinedButton.icon(
          key: const Key('market-config'),
          onPressed: () => _form(false),
          icon: const Icon(Icons.tune, size: 18),
          label: const AppText('Бюджет и цели'),
        ),
      ],
    ),
  );
  Widget _metric(String label, String value) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      AppText(label, style: Theme.of(context).textTheme.bodySmall),
      AppText(value, style: Theme.of(context).textTheme.titleMedium),
    ],
  );
  List<Widget> _page() => switch (page) {
    0 => _search(),
    1 => _offers(),
    2 => _compare(),
    3 => [
      MarketCurrencyPanel(
        repository: widget.repository.rates,
        league: book.league,
        onRate: (rate) =>
            editor.run('configure', {'rate': rate.exaltedPerDivine}),
      ),
    ],
    5 => [
      MarketPricePanel(
        repository: widget.repository,
        book: book,
        slot: slot,
        offer: priceOffer,
        report: widget.model.state.report,
      ),
    ],
    _ => _purchases(),
  };

  Future<void> _form(bool importing, {String? initial}) async {
    final args = await marketForm(
      context,
      book,
      slot: importing ? slot : null,
      initial: initial,
    );
    if (args == null || !mounted) return;
    await editor.run(importing ? 'add' : 'configure', args);
    if (mounted && importing && current.error == null) setState(() => page = 1);
  }

  Widget _slot() => DropdownButton<String>(
    value: slot,
    onChanged: (v) => setState(() => slot = v!),
    items: [
      for (final name in _slots())
        DropdownMenuItem(value: name, child: AppText(equipmentLabel(name))),
    ],
  );
  Iterable<String> _slots() {
    final report = widget.model.state.report;
    if (report == null) return {slot, ...equipmentLabels.keys};
    return {
      slot,
      for (final row in equipmentSlots(report)) row['name'] as String,
    };
  }

  Future<void> _find(String name, [JsonMap row = const {}]) async {
    setState(() => slot = name);
    await sparkDialog<void>(
      context,
      TradeSearchDialog(
        repository: widget.model.tradeSearch,
        slot: name,
        initialLeague: book.league,
        initialCurrency: book.currency,
        initialPrice: row['allocation'] == null ? '' : _n(row['allocation']),
        initialBase: row['base'] as String?,
        leagues: widget.model.tradeLeagues,
        searchOnly: true,
        openBrowser: TradeBrowser().open,
        minima: {
          for (final f in jsonRows(row['filters']))
            f['id'] as String: (f['min'] as num).ceil(),
        },
      ),
    );
  }

  List<Widget> _search() => [
    Wrap(
      spacing: 12,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _slot(),
        OutlinedButton(
          onPressed: () => _find(slot),
          child: const AppText('Поиск на Trade2'),
        ),
        FilledButton(
          key: const Key('market-analyze'),
          onPressed: () => editor.run('analyze'),
          child: const AppText('Проверить сборку'),
        ),
      ],
    ),
    const SizedBox(height: 12),
    const AppText(
      'Проверка по очереди снимает предметы в копии сборки. Доля бюджета зависит от числа требований. Проверьте базу и фильтры перед открытием Trade2.',
    ),
    ..._warnings(current.analysis),
    for (final row in jsonRows(current.analysis['slots'])) _suggestion(row),
  ];
  Widget _suggestion(JsonMap row) {
    final filters = jsonRows(row['filters']);
    final name = row['slot'] as String;
    return ListTile(
      onTap: () => _find(name, row),
      contentPadding: EdgeInsets.zero,
      title: AppText(
        [
          equipmentLabel(name),
          if (row['name'] != '') row['name'],
          if (row['allocation'] != null) money(row['allocation'] as num),
        ].join(' · '),
      ),
      subtitle: AppText(
        [
          if (filters.isEmpty) 'Без дополнительных фильтров',
          for (final f in filters)
            '${f['label']}'.replaceAll('#', _n(f['min'])),
          ...jsonStrings(row['warnings']),
        ].join(' · '),
      ),
      trailing: IconButton(
        tooltip: 'Подготовить поиск',
        onPressed: () => _find(name, row),
        icon: const Icon(Icons.search),
      ),
    );
  }

  List<Widget> _offers() => [
    Wrap(
      spacing: 12,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _slot(),
        FilledButton.icon(
          key: const Key('market-add'),
          onPressed: () => _form(true),
          icon: const Icon(Icons.add),
          label: const AppText('Добавить предложение'),
        ),
        if (wornItems(widget.model.state.report)[slot] case final text?)
          OutlinedButton(
            onPressed: () => _form(true, initial: text),
            child: const AppText('Взять надетый предмет'),
          ),
        OutlinedButton(
          onPressed: () => _calculate(false),
          child: const AppText('Сравнить все'),
        ),
      ],
    ),
    const SizedBox(height: 10),
    AppText(
      '${book.pending.length} из 50 · Вставляйте выбранные предметы и цены вручную. Наличие и цены на сайте могут измениться.',
    ),
    for (final o in book.pending.toList().reversed) _offer(o),
  ];
  Widget _offer(MarketOffer o) => ExpansionTile(
    key: ValueKey('${o.id}-${o.status}'),
    tilePadding: EdgeInsets.zero,
    title: AppText(
      '${equipmentLabel(o.slot)} · ${o.title}',
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    ),
    subtitle: AppText(
      [
        _price(o),
        if (o.status == 'plan') 'В плане',
        _date(o.bought ?? o.added),
      ].join(' · '),
    ),
    children: [
      Wrap(
        spacing: 8,
        runSpacing: 6,
        children: [
          OutlinedButton(
            onPressed: () => _inspect(o),
            child: const AppText('Примерить'),
          ),
          if (isUniqueText(o.raw))
            OutlinedButton(
              onPressed: () => setState(() {
                priceOffer = o;
                slot = o.slot;
                page = 5;
              }),
              child: const AppText('Сверить цены'),
            ),
          if (o.status == 'bought')
            _action(o, 'reopen', 'Вернуть в предложения')
          else ...[
            if (o.status == 'plan')
              _action(o, 'unplan', 'Убрать из плана')
            else
              _action(o, 'plan', 'В план'),
            _action(o, 'purchase', 'Отметить покупку'),
            _action(o, 'remove', 'Удалить'),
          ],
        ],
      ),
      SelectableText(o.raw),
      const SizedBox(height: 12),
    ],
  );
  String _price(MarketOffer o) => [
    '${_n(o.price)} ${marketCurrencies[o.currency]}',
    if (o.currency != book.currency) money(book.amount(o)),
  ].join(' ≈ ');
  String _date(DateTime t) => t.toLocal().toString().substring(0, 16);
  Widget _action(MarketOffer o, String action, String label) => TextButton(
    onPressed: () => editor.run(action, {
      'ids': [o.id],
    }),
    child: AppText(label),
  );
  Future<void> _inspect(MarketOffer o) async {
    await showItemEditor(context, widget.model, o.slot, initial: o.raw);
    if (mounted) await editor.run('read');
  }

  Widget _estimate() {
    final estimate = book.estimate(widget.model.state.report);
    final missing = jsonStrings(estimate['unknownSlots']).map(equipmentLabel);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _heading(
          'Стоимость экипировки · ${money(estimate['knownTotal'] as num)}',
        ),
        AppText(
          'Известны цены ${estimate['knownCount']} из ${estimate['count']} предметов. Учитывается последняя цена при точном совпадении текста и слота.',
        ),
        if (missing.isNotEmpty)
          AppText('Нет цены или курса · ${missing.join(', ')}'),
        const Divider(height: 24),
      ],
    );
  }

  List<Widget> _purchases() => [
    _estimate(),
    _heading('План покупок'),
    if (!book.offers.any((o) => o.status == 'plan'))
      const AppText(
        'Добавьте предложения в план вручную или подберите комплект.',
      ),
    if (book.budget > 0 && (book.total('bought') ?? 0) > book.budget)
      _error('Расходы уже превысили бюджет.'),
    if ((book.total('plan') ?? 0) > (book.remaining ?? double.infinity))
      _error('Сумма плана превышает остаток бюджета.'),
    for (final o in book.offers.where((o) => o.status == 'plan')) _offer(o),
    const SizedBox(height: 14),
    _heading('История покупок'),
    const AppText(
      'Покупки отмечаются вручную. Итоги пересчитываются по выбранному курсу. Действия в игре не выполняются.',
    ),
    for (final o in _history()) _offer(o),
  ];
  List<MarketOffer> _history() =>
      book.offers.where((o) => o.status == 'bought').toList()
        ..sort((a, b) => b.bought!.compareTo(a.bought!));
  Widget _heading(String label) =>
      AppText(label, style: Theme.of(context).textTheme.titleMedium);
  Future<void> _calculate(bool optimize) async {
    setState(() => page = 2);
    await editor.run(optimize ? 'optimize' : 'compare');
  }

  List<Widget> _compare() {
    final data = current.comparison;
    return [
      Wrap(
        spacing: 12,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          _heading(marketGoals[book.goal]!),
          OutlinedButton(
            onPressed: () => _calculate(false),
            child: const AppText('Сравнить все'),
          ),
          FilledButton(
            key: const Key('market-optimize'),
            onPressed: () => _calculate(true),
            child: const AppText('Подобрать комплект'),
          ),
        ],
      ),
      AppText(
        [
          for (final e in book.targets.entries)
            '${marketStats[e.key]} ≥ ${_n(e.value)}',
        ].join(' · '),
      ),
      const AppText(
        'Подбор учитывает остаток бюджета и все предложения до отметки о покупке. Оценки зависят от поддержки свойств движком.',
      ),
      AppText(switch (book.goal) {
        'balanced' =>
          'Оценка — средний прирост доступных DPS и EHP в процентах.',
        'damage' => 'Оценка — прирост DPS в процентах.',
        'defense' => 'Оценка — прирост EHP в процентах.',
        'issues' => 'Оценка — на сколько стало меньше предупреждений.',
        _ => 'Оценка равна цене со знаком минус. Сначала идут дешёвые подходящие варианты.',
      }),
      if (book.pending.isEmpty)
        const AppText('Сначала добавьте предметы на вкладке «Предложения».'),
      ..._warnings(data),
      if (data['optimized'] == true) ..._best(data),
      if (data.isNotEmpty) _table(jsonRows(data['items'])),
    ];
  }

  List<Widget> _warnings(JsonMap row) {
    final lines = jsonStrings(row['warnings']);
    if (lines.isEmpty) return [];
    return [
      ExpansionTile(
        tilePadding: EdgeInsets.zero,
        title: AppText('Предупреждения · ${lines.length}'),
        children: [
          for (final line in lines)
            Align(alignment: Alignment.centerLeft, child: AppText(line)),
        ],
      ),
    ];
  }

  MarketOffer _byId(String id) => book.offers.firstWhere((o) => o.id == id);
  List<Widget> _best(JsonMap data) {
    final best = jsonMap(data['best']);
    final ids = jsonStrings(best['ids']);
    return [
      const Divider(height: 24),
      _heading('Проверено вариантов · ${data['evaluated']}'),
      if (data['truncated'] == true)
        const AppText(
          'Перебор ограничен. Возможно, есть более выгодный комплект.',
        ),
      if (best.isEmpty)
        const AppText('Подходящего комплекта среди проверенных вариантов нет.')
      else if (ids.isEmpty)
        const AppText(
          'Лучший вариант среди проверенных — сохранить текущие предметы.',
        )
      else ...[
        AppText(
          [
            money(best['price'] as num),
            for (final id in ids) _byId(id).title,
          ].join(' · '),
        ),
        AppText(_changes(best)),
        ..._warnings(best),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: () => _plan(ids),
            child: const AppText('Добавить комплект в план'),
          ),
        ),
      ],
    ];
  }

  Future<void> _plan(List<String> ids) async {
    await editor.run('plan', {'ids': ids});
    if (mounted && current.error == null) setState(() => page = 4);
  }

  String _changes(JsonMap row) => [
    for (final e in jsonMap(row['delta']).entries)
      if (e.value != 0 && marketStats.containsKey(e.key))
        '${marketStats[e.key]} ${_delta(e.value)}',
  ].join(' · ');
  List<JsonMap> _ranked(List<JsonMap> rows) {
    if (!byEfficiency || book.goal == 'cost') return rows;
    num rank(JsonMap row) =>
        row['efficiency'] as num? ?? double.negativeInfinity;
    return rows.toList()..sort((a, b) => rank(b).compareTo(rank(a)));
  }

  Widget _table(List<JsonMap> rows) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Divider(height: 24),
      if (book.goal != 'cost')
        FilterChip(
          label: const AppText('Сначала лучшие по отдаче за цену'),
          selected: byEfficiency,
          onSelected: (v) => setState(() => byEfficiency = v),
        ),
      const AppText(
        'Изменения относительно текущей сборки. Нажмите строку для подробностей.',
      ),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          horizontalMargin: 8,
          columnSpacing: 22,
          showCheckboxColumn: false,
          columns: [
            for (final title in [
              'Предмет',
              'Цена, ${book.unit}',
              'Δ DPS',
              'Δ EHP',
              'Оценка',
              'За 1 ${book.unit}',
              'Подходит',
            ])
              DataColumn(label: AppText(title)),
          ],
          rows: [for (final row in _ranked(rows)) _result(row)],
        ),
      ),
    ],
  );
  DataRow _result(JsonMap row) {
    final o = _byId(row['id'] as String);
    final changes = jsonMap(row['delta']);
    return DataRow(
      onSelectChanged: (_) => _details(o, row),
      cells: [
        DataCell(
          SizedBox(
            width: 180,
            child: AppText(
              '${equipmentLabel(o.slot)} · ${o.title}',
              overflow: TextOverflow.ellipsis,
              maxLines: 2,
            ),
          ),
        ),
        for (final value in [
          _n(row['price']),
          _delta(changes['FullDPS']),
          _delta(changes['EffectiveHitPool']),
          _n(row['score']),
          _n(row['efficiency']),
          _status(row),
        ])
          DataCell(Text(value)),
      ],
    );
  }

  String _status(JsonMap row) {
    if (row['error'] != null) return 'Ошибка';
    final mark = jsonStrings(row['warnings']).isEmpty ? '' : ' ⚠';
    return (row['eligible'] == true ? 'Да' : 'Нет') + mark;
  }

  void _details(MarketOffer o, JsonMap row) => sparkDialog<void>(
    context,
    AlertDialog(
      title: AppText(o.title),
      content: SingleChildScrollView(
        child: SizedBox(
          width: 550,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              AppText(_changes(row)),
              if (row['error'] != null) _error(row['error'] as String),
              for (final text in jsonStrings(row['warnings'])) AppText(text),
              const SizedBox(height: 12),
              SelectableText(o.raw),
            ],
          ),
        ),
      ),
      actions: [
        Builder(
          builder: (c) => TextButton(
            onPressed: () => Navigator.pop(c),
            child: const AppText('Закрыть'),
          ),
        ),
      ],
    ),
  );
}
