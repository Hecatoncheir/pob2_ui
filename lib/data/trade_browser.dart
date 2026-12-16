import 'trade_search_repository.dart';
import 'web_link.dart';

class TradeBrowser {
  Future<void> open(Uri uri) async {
    if (!validTradeLink(uri))
      throw const FormatException('Некорректная ссылка поиска');
    await openWebLink(uri);
  }
}
