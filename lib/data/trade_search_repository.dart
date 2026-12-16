import '../domain/trade_search.dart';
import '../domain/build_report.dart';
import 'workbench_client.dart';

class TradeSearchRepository {
  TradeSearchRepository(this.engine, {WorkbenchPreviewCall? preview})
    : _preview = preview ?? engine.call;
  final WorkbenchClient engine;
  final WorkbenchPreviewCall _preview;
  bool get available =>
      engine.tools.containsAll({'pob_trade_catalog', 'pob_trade_search'});

  Future<TradeCatalog> catalog(String slot, {String? itemText}) async {
    if (!available)
      throw const FormatException('Обновите MCP для поиска на рынке');
    final first = await _preview('pob_trade_catalog', {
      if (itemText != null && itemText.isNotEmpty) 'itemText': itemText,
      'slot': slot,
      'limit': 1000,
    });
    final stats = [...jsonRows(first['stats'])];
    final total = first['total'] as int? ?? stats.length;
    while (stats.length < total) {
      final page = await _preview('pob_trade_catalog', {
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
    final result = await _preview('pob_trade_search', arguments);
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
