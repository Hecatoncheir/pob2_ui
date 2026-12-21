import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/mcp_error_message.dart';
import '../data/trade_leagues.dart';
import '../data/trade_search_repository.dart';
import '../domain/trade_search.dart';
import '../domain/upgrade_plan.dart';

typedef TradeSearchForm = ({
  String league,
  String price,
  String? base,
  String? currency,
  bool online,
  List<TradeFilterDraft> filters,
});
typedef TradeSearchState = ({
  TradeCatalog? catalog,
  List<String> leagues,
  TradeSearchForm form,
  bool loading,
  bool busy,
  Uri? url,
  String? error,
});

class TradeSearchCubit extends Cubit<TradeSearchState> {
  TradeSearchCubit(
    this.repository,
    this.slot,
    this.openBrowser, {
    this.initialBase,
    this.itemText,
    this.minima = const {},
    TradeLeagues? leagues,
    String? initialLeague,
    String initialPrice = '',
    this.initialCurrency,
  }) : _leagues = leagues ?? TradeLeagues(),
       super((
         catalog: null,
         leagues: const [],
         form: (
           league: initialLeague ?? '',
           price: initialPrice,
           base: null,
           currency: null,
           online: true,
           filters: const [],
         ),
         loading: true,
         busy: false,
         url: null,
         error: null,
       ));
  final TradeSearchRepository repository;
  final String slot;
  final Future<void> Function(Uri) openBrowser;
  final String? initialBase, itemText, initialCurrency;
  final Map<String, int> minima;
  final TradeLeagues _leagues;

  Future<void> load() async {
    try {
      final selection = _leagues.selection(state.form.league);
      final catalog = await repository.catalog(slot, itemText: itemText);
      final (:options, :selected) = await selection;
      if (isClosed) return;
      final form = state.form;
      emit((
        catalog: catalog,
        leagues: options,
        form: (
          league: selected,
          price: form.price,
          base: catalog.bases.contains(initialBase) ? initialBase : null,
          currency: catalog.currencies.any((e) => e.id == initialCurrency)
              ? initialCurrency
              : catalog.currencies.firstOrNull?.id,
          online: form.online,
          filters: List.unmodifiable(
            catalog.itemFilters.isEmpty
                ? suggestedFilters(catalog, minima)
                : catalog.fromItem(),
          ),
        ),
        loading: false,
        busy: false,
        url: null,
        error: null,
      ));
    } catch (error) {
      _emit(loading: false, error: mcpErrorMessage(error));
    }
  }

  void update({
    String? league,
    String? price,
    String? base,
    bool clearBase = false,
    String? currency,
    bool? online,
    List<TradeFilterDraft>? filters,
  }) {
    if (state.busy) return;
    final previous = state.form;
    _emit(
      form: (
        league: league ?? previous.league,
        price: price ?? previous.price,
        base: clearBase ? null : base ?? previous.base,
        currency: currency ?? previous.currency,
        online: online ?? previous.online,
        filters: List.unmodifiable(filters ?? previous.filters),
      ),
    );
  }

  void add(TradeStat stat) {
    if (state.form.filters.length >= 12 ||
        state.form.filters.any((filter) => filter.stat.id == stat.id))
      return;
    update(
      filters: [
        ...state.form.filters,
        TradeFilterDraft(stat, option: stat.options.firstOrNull?.id),
      ],
    );
  }

  void edit(
    String id, {
    String? min,
    String? max,
    String? option,
    bool? enabled,
  }) => update(
    filters: [
      for (final filter in state.form.filters)
        filter.stat.id == id
            ? filter.copyWith(
                min: min,
                max: max,
                option: option,
                enabled: enabled,
              )
            : filter,
    ],
  );
  void remove(String id) => update(
    filters: state.form.filters
        .where((filter) => filter.stat.id != id)
        .toList(),
  );

  Future<Uri?> link() async {
    if (state.busy || state.catalog == null) return null;
    if (state.url case final url?) return url;
    _emit(busy: true);
    try {
      final form = state.form;
      final uri = await repository.prepare({
        'slot': slot,
        'league': form.league.trim(),
        'online': form.online,
        if (form.base != null) 'base': form.base,
        if (form.price.trim().isNotEmpty) 'maxPrice': _price(form.price),
        if (form.currency != null) 'currency': form.currency,
        'filters': [
          for (final filter in form.filters)
            if (filter.enabled) filter.toJson(),
        ],
      });
      _emit(url: uri, busy: false);
      return isClosed ? null : uri;
    } catch (error) {
      _emit(busy: false, error: mcpErrorMessage(error));
      return null;
    }
  }

  Future<void> open() async {
    final uri = await link();
    if (uri == null) return;
    _emit(busy: true, url: uri);
    try {
      await openBrowser(uri);
      _emit(busy: false, url: uri);
    } catch (error) {
      _emit(
        url: uri,
        busy: false,
        error: 'Не удалось открыть браузер: ${mcpErrorMessage(error)}',
      );
    }
  }

  num _price(String text) {
    final value = num.tryParse(text.trim().replaceAll(',', '.'));
    if (value == null || !value.isFinite || value < 0)
      throw const FormatException('Введите корректный бюджет');
    return value;
  }

  void _emit({
    TradeSearchForm? form,
    bool? loading,
    bool? busy,
    Uri? url,
    String? error,
  }) {
    if (isClosed) return;
    emit((
      catalog: state.catalog,
      leagues: state.leagues,
      form: form ?? state.form,
      loading: loading ?? state.loading,
      busy: busy ?? state.busy,
      url: url,
      error: error,
    ));
  }
}
