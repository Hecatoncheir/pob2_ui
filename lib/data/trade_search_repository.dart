import '../domain/trade_search.dart';
import '../domain/build_report.dart';
import 'workbench_client.dart';

class TradeSearchRepository {
  TradeSearchRepository(this.engine, {this.openWorker});
  final WorkbenchClient engine;
  final Future<WorkbenchClient> Function()? openWorker;
  Future<WorkbenchClient>? _worker;
  bool _closed = false;
  ({String slot, String? itemText, TradeCatalog catalog})? _lastCatalog;

  bool get available =>
      !_closed &&
      engine.tools.containsAll({'pob_trade_catalog', 'pob_trade_search'});

  Future<TradeCatalog> catalog(String slot, {String? itemText}) async {
    _requireOpen();
    if (!available)
      throw const FormatException('Обновите MCP для поиска на рынке');
    final cached = _lastCatalog;
    if (cached != null && cached.slot == slot && cached.itemText == itemText) {
      return cached.catalog;
    }
    final catalog = await _load(await _client(), slot, itemText);
    _requireOpen();
    _lastCatalog = (slot: slot, itemText: itemText, catalog: catalog);
    return catalog;
  }

  Future<WorkbenchClient> _client() async {
    _requireOpen();
    final open = openWorker;
    if (open == null || engine.connected) return engine;
    final pending = _worker;
    if (pending != null) {
      final client = await pending;
      _requireOpen();
      if (client.connected) return client;
    }
    if (identical(_worker, pending)) _worker = _start(open);
    return _worker!;
  }

  Future<WorkbenchClient> _start(
    Future<WorkbenchClient> Function() open,
  ) async {
    try {
      final client = await Future.sync(open);
      if (!_closed) return client;
      await client.close();
      throw StateError('Рабочая копия поиска закрыта');
    } catch (_) {
      _worker = null;
      rethrow;
    }
  }

  void _requireOpen() {
    if (_closed) throw StateError('Рабочая копия поиска закрыта');
  }

  Future<void> close() async {
    _closed = true;
    _lastCatalog = null;
    final pending = _worker;
    _worker = null;
    final client = await pending?.then<WorkbenchClient?>(
      (client) => client,
      onError: (Object _, StackTrace _) => null,
    );
    await client?.close();
  }

  Future<TradeCatalog> _load(
    WorkbenchClient client,
    String slot,
    String? itemText,
  ) async {
    final first = await client.call('pob_trade_catalog', {
      if (itemText != null && itemText.isNotEmpty) 'itemText': itemText,
      'slot': slot,
      'limit': 1000,
    });
    final stats = [...jsonRows(first['stats'])];
    final total = first['total'] as int? ?? stats.length;
    while (stats.length < total) {
      final page = await client.call('pob_trade_catalog', {
        'slot': slot,
        'offset': stats.length,
        'limit': 1000,
      });
      final next = jsonRows(page['stats']);
      if (page['offset'] != stats.length ||
          page['total'] != total ||
          next.isEmpty) {
        throw const FormatException('Ожидался торговый каталог');
      }
      stats.addAll(next);
    }
    return TradeCatalog.fromJson({...first, 'stats': stats});
  }

  Future<Uri> prepare(JsonMap arguments) async {
    final client = await _client();
    final result = await client.call('pob_trade_search', arguments);
    _requireOpen();
    if (result case {'source': 'ggg-native', 'url': final String text}) {
      final uri = Uri.tryParse(text);
      if (uri != null && validTradeLink(uri)) return uri;
    }
    throw const FormatException('Движок не вернул корректную ссылку поиска');
  }
}

bool validTradeLink(Uri uri) =>
    uri.scheme == 'https' &&
    uri.host == 'www.pathofexile.com' &&
    !uri.hasPort &&
    uri.userInfo.isEmpty &&
    uri.fragment.isEmpty &&
    uri.path.startsWith('/trade2/search/poe2/') &&
    uri.queryParametersAll.length == 1 &&
    uri.queryParametersAll['q']?.length == 1;
