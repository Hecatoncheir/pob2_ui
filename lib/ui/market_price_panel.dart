import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../data/market_repository.dart';
import '../domain/build_report.dart';
import '../domain/market_book.dart';
import 'core/app_text.dart';
import 'core/panels.dart';
import 'equipment_presentation.dart';

const _categories = {
  'accessory': 'Украшения и пояса',
  'armour': 'Броня и щиты',
  'weapon': 'Оружие',
  'jewel': 'Самоцветы',
  'flask': 'Флаконы',
  'charm': 'Обереги',
  'sanctum': 'Реликвии',
  'tablet': 'Таблички',
  'map': 'Карты',
};

String _category(String slot) => switch (slot.split(' ').first) {
  'Ring' || 'Amulet' || 'Belt' => 'accessory',
  'Weapon' => 'weapon',
  'Flask' => 'flask',
  'Charm' => 'charm',
  'Jewel' => 'jewel',
  _ => 'armour',
};

final _unique = RegExp(
  r'^(?:Rarity:\s*Unique|Редкость:\s*Уникальн)[^\r\n]*\r?\n([^\r\n]+)',
  multiLine: true,
  caseSensitive: false,
);
bool isUniqueText(String raw) => _unique.hasMatch(raw);

typedef _Prices = ({String category, bool busy, JsonMap report, String? error});

class _PriceCubit extends Cubit<_Prices> {
  _PriceCubit(this.repository, String category)
    : super((category: category, busy: false, report: const {}, error: null));
  final MarketRepository repository;

  Future<void> read(String category, {bool refresh = false}) async {
    if (state.busy) return;
    JsonMap report = state.category == category ? state.report : const {};
    emit((category: category, busy: true, report: report, error: null));
    String? error;
    try {
      report = await repository.execute({
        'action': 'prices',
        'category': category,
        'limit': 2000,
        'refresh': refresh,
      });
    } catch (e) {
      error = 'Не удалось получить цены. $e';
    }
    if (!isClosed)
      emit((category: category, busy: false, report: report, error: error));
  }
}

class MarketPricePanel extends StatefulWidget {
  const MarketPricePanel({
    super.key,
    required this.repository,
    required this.book,
    required this.slot,
    this.offer,
    this.report,
  });
  final MarketRepository repository;
  final MarketBook book;
  final String slot;
  final MarketOffer? offer;
  final BuildReport? report;

  @override
  State<MarketPricePanel> createState() => _PricePanelState();
}

class _PricePanelState extends State<MarketPricePanel> {
  late final prices = _PriceCubit(widget.repository, _category(widget.slot))
    ..read(_category(widget.slot));
  late final search = TextEditingController(text: widget.offer?.title ?? '');
  int shown = 12;

  @override
  void dispose() {
    prices.close();
    search.dispose();
    super.dispose();
  }

  void _select(String category, [String name = '']) {
    setState(() {
      search.text = name;
      shown = 12;
    });
    if (prices.state.category != category) prices.read(category);
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<_PriceCubit, _Prices>(
    bloc: prices,
    builder: (context, state) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText(
          'Цены уникальных предметов',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const AppText(
          'Оценки по лиге. Проверяйте базу, вариант и осквернение. Цена конкретного объявления может отличаться.',
        ),
        const SizedBox(height: 12),
        if (widget.offer case final o?)
          AppText(
            'Ваше предложение · ${o.title} · ${_money(o.price, o.currency)}',
          ),
        _controls(state),
        if (state.busy) const LinearProgressIndicator(),
        if (state.error case final e?)
          AppText(
            e,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        for (final feed in jsonRows(state.report['feeds'])) _feed(feed),
        const SizedBox(height: 12),
        TextField(
          controller: search,
          onChanged: (_) => setState(() => shown = 12),
          decoration: InputDecoration(
            labelText: 'Название или база на английском',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: IconButton(
              tooltip: 'Очистить поиск',
              onPressed: () => _select(state.category),
              icon: const Icon(Icons.clear),
            ),
          ),
        ),
        _worn(state),
        const SizedBox(height: 10),
        ..._results(state),
      ],
    ),
  );

  Widget _controls(_Prices state) => Wrap(
    spacing: 16,
    runSpacing: 6,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      DropdownButton<String>(
        value: state.category,
        items: [
          for (final e in _categories.entries)
            DropdownMenuItem(value: e.key, child: AppText(e.value)),
        ],
        onChanged: state.busy
            ? null
            : (value) {
                if (value != null) _select(value);
              },
      ),
      FilledButton.icon(
        onPressed: state.busy
            ? null
            : () => prices.read(state.category, refresh: true),
        icon: const Icon(Icons.refresh),
        label: const AppText('Обновить цены'),
      ),
    ],
  );

  Widget _worn(_Prices state) => Wrap(
    spacing: 6,
    children: [
      for (final item in wornItems(widget.report).entries)
        if (_unique.firstMatch(item.value)?.group(1) case final name?)
          ActionChip(
            label: AppText(
              '${equipmentLabel(item.key)} · $name',
              overflow: TextOverflow.ellipsis,
            ),
            onPressed: state.busy
                ? null
                : () => _select(_category(item.key), name.trim()),
          ),
    ],
  );

  Widget _feed(JsonMap feed) {
    final status = switch (feed['status']) {
      'updated' => 'обновлено',
      'cached' => 'сохранено',
      'stale' => 'данные устарели',
      _ => 'нет сохранённых цен',
    };
    final details = [
      _brand(feed),
      status,
      if (feed['checkedAt'] case final String time) 'проверено ${_local(time)}',
      if (feed['nextCheck'] case final String time)
        if (DateTime.parse(time).isAfter(DateTime.now()))
          'обновление после ${_local(time)}',
      if (feed['warning'] case final String warning) warning,
    ];
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: AppText(details.join(' · ')),
    );
  }

  Iterable<Widget> _results(_Prices state) sync* {
    final rows = jsonRows(state.report['quotes']);
    if (rows.isEmpty) {
      if (!state.busy && state.error == null)
        yield const AppText(
          'Нет цен для этой категории. Нажмите «Обновить цены» или выберите другую категорию.',
        );
      return;
    }
    final groups = _groups(rows, search.text.trim().toLowerCase());
    if (groups.isEmpty)
      yield const AppText(
        'Совпадений нет. Проверьте категорию и английское название.',
      );
    for (final group in groups.values.take(shown)) {
      yield _card(group);
    }
    if (groups.length > shown)
      yield TextButton(
        onPressed: () => setState(() => shown += 12),
        child: AppText('Показать ещё · осталось ${groups.length - shown}'),
      );
  }

  Widget _card(List<JsonMap> group) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: SurfacePanel(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText(
            "${group.first['name']} · ${group.first['base']}",
            style: Theme.of(context).textTheme.titleMedium,
          ),
          for (final row in group)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Wrap(
                spacing: 14,
                runSpacing: 3,
                children: [
                  SizedBox(width: 110, child: AppText(_brand(row))),
                  AppText(
                    _price(row),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  if (row['variant'] case final String variant)
                    AppText(variant),
                  AppText(switch (row['corrupted']) {
                    true => 'Осквернено',
                    false => 'Без осквернения',
                    _ => 'Осквернение неизвестно',
                  }),
                  if (row['listings'] case final int count)
                    AppText('Объявлений · $count'),
                ],
              ),
            ),
        ],
      ),
    ),
  );

  String _price(JsonMap row) {
    final price = row['price'] as num;
    final unit = row['currency'] as String;
    final native = _money(price, unit);
    final book = widget.book;
    if (book.rate <= 0 ||
        unit == book.currency ||
        !marketCurrencies.containsKey(unit))
      return native;
    final converted = unit == 'divine' ? price * book.rate : price / book.rate;
    return '$native ≈ ${_money(converted, book.currency)}';
  }
}

String _local(String iso) =>
    DateTime.parse(iso).toLocal().toString().substring(0, 16);
String _brand(JsonMap row) =>
    row['source'] == 'scout' ? 'POE2 Scout' : 'poe.ninja';
String _money(num price, String currency) {
  var text = price.toStringAsPrecision(5);
  if (text.contains('.') && !text.contains('e'))
    text = text.replaceFirst(RegExp(r'0+$'), '');
  return '${text.replaceFirst(RegExp(r'\.$'), '').replaceAll('.', ',')} ${marketCurrencies[currency] ?? currency}';
}

Map<(String, String), List<JsonMap>> _groups(
  List<JsonMap> rows,
  String needle,
) {
  final groups = <(String, String), List<JsonMap>>{};
  for (final row in rows) {
    final name = row['name'] as String;
    final base = row['base'] as String;
    final text = "$name $base ${row['variant'] ?? ''}";
    if (text.toLowerCase().contains(needle))
      (groups[(name, base)] ??= []).add(row);
  }
  return groups;
}
