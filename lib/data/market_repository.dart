import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

import '../domain/build_report.dart';
import '../domain/market_book.dart';
import 'atomic_text_file.dart';
import 'market_currency_repository.dart';

typedef MarketPreview = Future<JsonMap> Function(String tool, JsonMap args);

class MarketRepository {
  MarketRepository(this.root, this.build, this.league, this.preview);
  final Directory root;
  final String build, league;
  final MarketPreview preview;
  final files = AtomicTextFile();
  late final rates = MarketCurrencyRepository(root);
  late final _id = sha256.convert(utf8.encode(jsonEncode([build, league])));
  late final _file = File.fromUri(root.uri.resolve('market/$_id.json'));

  Future<MarketBook> load() async {
    final raw = await files.read(_file, missing: '');
    if (raw.isEmpty && !await _file.exists()) return MarketBook.empty(league);
    final book = MarketBook.fromJson(jsonDecode(raw) as JsonMap);
    if (book.league != league)
      throw const FormatException('Лига предложений не совпадает с текущей.');
    return book;
  }

  static final _writing = <String>{};
  Future<MarketBook> save(JsonMap args) async {
    if (!_writing.add(_file.path))
      throw const FormatException('Список покупок уже обновляется.');
    try {
      await _file.parent.create(recursive: true);
      final lock = await File('${_file.path}.lock').open(mode: FileMode.append);
      try {
        await lock.lock(FileLock.exclusive);
        final book = (await load()).change(args, DateTime.now());
        await files.write(_file, jsonEncode(book.toJson()), backup: true);
        return book;
      } finally {
        await lock.close();
      }
    } finally {
      _writing.remove(_file.path);
    }
  }

  Future<JsonMap> execute(JsonMap args) async {
    final action = args['action'];
    if (!marketReads.contains(action)) return (await save(args)).summary();
    if (action == 'prices')
      return preview('pob_trade_prices', {
        'league': league,
        for (final key in [
          'category',
          'source',
          'query',
          'base',
          'offset',
          'limit',
          'refresh',
        ])
          if (args.containsKey(key)) key: args[key],
      });
    if (action == 'rates')
      return {
        'league': league,
        'rates': [for (final r in await rates.load(league)) r.toJson()],
      };
    final book = await load();
    if (action == 'read') return book.summary();
    if (action == 'analyze') {
      final result = await preview('pob_trade_analyze_build', {});
      return {
        ...result,
        'slots': _suggestions(book, jsonRows(result['slots'])),
        'currency': book.currency,
      };
    }
    final result = await preview(
      'pob_trade_compare_items',
      book.calculation(action == 'optimize'),
    );
    return {...result, 'bookVersion': book.version, 'currency': book.currency};
  }
}

// Предварительное распределение по числу требований. Точный бюджет подбирается по предложениям.
List<JsonMap> _suggestions(MarketBook book, List<JsonMap> slots) {
  int weight(JsonMap row) {
    final slot = row['slot'] as String;
    if (slot.startsWith('Flask ') || slot.startsWith('Charm ')) return 0;
    return 1 + jsonRows(row['filters']).length;
  }

  final sum = slots.fold(0, (n, s) => n + weight(s));
  final remaining = book.remaining;
  return [
    for (final row in slots)
      {
        ...row,
        'weight': weight(row),
        if (remaining != null && weight(row) > 0)
          'allocation': (remaining * weight(row) / sum * 100).floor() / 100,
      },
  ]..sort((a, b) => weight(b).compareTo(weight(a)));
}
