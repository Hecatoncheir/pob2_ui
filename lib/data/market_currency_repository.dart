import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import '../domain/app_info.dart';
import '../domain/market_currency_rate.dart';
import 'app_http.dart';
import 'atomic_text_file.dart';

export '../domain/market_currency_rate.dart';

typedef _Rates = List<MarketCurrencyRate>;

class MarketCurrencyRepository {
  MarketCurrencyRepository(
    Directory root, {
    Future<String> Function(int)? fetch,
    DateTime Function()? clock,
  }) : _file = File.fromUri(root.uri.resolve('market-currency.json')),
       _fetch = fetch ?? _download,
       _clock = clock ?? DateTime.now;

  final File _file;
  final Future<String> Function(int) _fetch;
  final DateTime Function() _clock;
  static final _pending = <String, Future<_Rates>>{};
  static DateTime? _retryAt;
  DateTime? _nextRequest;

  int get _current => _clock().millisecondsSinceEpoch ~/ 3600000 * 3600;

  Future<_Rates> load(String league) async =>
      _forLeague((await _read()).rates, league);

  Future<_Rates> refresh(String league) async {
    final path = _file.absolute.path;
    final rates = await (_pending[path] ??= _update().whenComplete(() {
      _pending.remove(path);
    }));
    return _forLeague(rates, league);
  }

  _Rates _forLeague(_Rates rates, String league) {
    final current = _current;
    final result = rates
        .where((r) => r.league == league && r.hour < current)
        .toList();
    result.sort((a, b) => a.hour.compareTo(b.hour));
    return List.unmodifiable(result);
  }

  Future<_History> _read() async {
    if (!await _file.exists()) return _History();
    if (await _file.length() > 4 * 1024 * 1024) {
      throw const FormatException('Слишком большой файл курсов');
    }
    return _History.fromJson(jsonDecode(await _file.readAsString()));
  }

  Future<_Rates> _update() async {
    final history = await _readForUpdate();
    final current = _current;
    history.prune(current);
    // В каждой сводке есть все лиги. Повторно завершённые часы не запрашиваем.
    for (var i = 1; i <= 3; i++) {
      final hour = current - i * 3600;
      if (history.hours.contains(hour)) continue;
      final rates = await _requestHour(hour);
      history.add(hour, rates);
      await AtomicTextFile().write(
        _file,
        jsonEncode(history.toJson()),
        backup: history.rebuilt,
      );
      history.rebuilt = false;
    }
    return history.rates;
  }

  Future<_History> _readForUpdate() async {
    try {
      return await _read();
    } on FormatException {
      // Пересоздаём только по явной команде. Старая копия останется в .bak.
      return _History()..rebuilt = true;
    }
  }

  Future<_Rates> _requestHour(int hour) async {
    if (_nextRequest?.isAfter(_clock()) == true) {
      throw const FormatException('Подождите до следующей сводки GGG.');
    }
    final raw = await _fetch(hour);
    final rates = await Isolate.run(() => _parse(raw, hour));
    if (rates != null) return rates;
    _nextRequest = DateTime.fromMillisecondsSinceEpoch(
      (_current + 3600) * 1000,
      isUtc: true,
    );
    throw const FormatException('GGG ещё не опубликовала почасовую сводку');
  }

  static _Rates? _parse(String raw, int hour) {
    final data = jsonDecode(raw);
    if (data case {'next_change_id': final int next} when next == hour)
      return null;
    if (data
        case {
          'next_change_id': final int next,
          'markets': final List<dynamic> markets,
        }
        when next == hour + 3600) {
      return [
        for (final market in markets)
          if (MarketCurrencyRate.fromMarket(market, hour) case final rate?)
            rate,
      ];
    }
    throw const FormatException('Не удалось распознать сводку GGG');
  }

  static Future<String> _download(int hour) async {
    if (_retryAt?.isAfter(DateTime.now()) == true) {
      throw const FormatException('Лимит запросов GGG. Повторите позже.');
    }
    final client = AppHttp().createClient();
    try {
      return await _request(client, hour).timeout(const Duration(seconds: 25));
    } finally {
      client.close(force: true);
    }
  }

  static Future<String> _request(HttpClient client, int hour) async {
    final uri = Uri.https(
      'web.poecdn.com',
      '/api/currency-exchange/poe2/$hour',
    );
    final request = await client.getUrl(uri);
    request.followRedirects = false;
    request.headers.set(
      'User-Agent',
      'OAuth pob2-ui/$appVersion (contact: https://github.com/$appRepository/issues)',
    );
    final response = await request.close();
    if (response.statusCode == 429) {
      final retry = response.headers.value(HttpHeaders.retryAfterHeader);
      final seconds = int.tryParse(retry ?? '') ?? 60;
      _retryAt = DateTime.now().add(Duration(seconds: seconds.clamp(1, 86400)));
      throw const FormatException('Лимит запросов GGG. Повторите позже.');
    }
    if (response.statusCode != 200) {
      throw HttpException('GGG HTTP ${response.statusCode}');
    }
    return AppHttp().readText(response, limit: 32 * 1024 * 1024);
  }
}

class _History {
  _History();
  bool rebuilt = false;
  final hours = <int>{};
  final _Rates rates = [];

  factory _History.fromJson(Object? data) {
    if (data case {
      'schema': 1,
      'hours': final List<dynamic> hours,
      'rates': final List<dynamic> rows,
    }) {
      return _History()
        ..hours.addAll(hours.whereType<int>())
        ..rates.addAll(rows.map(MarketCurrencyRate.fromJson));
    }
    throw const FormatException('Неверный формат истории обмена');
  }

  void prune(int current) {
    final oldest = current - 168 * 3600;
    hours.removeWhere((hour) => hour < oldest || hour >= current);
    rates.removeWhere((rate) => !hours.contains(rate.hour));
  }

  void add(int hour, _Rates list) {
    hours.add(hour);
    rates.addAll(list);
  }

  Map<String, dynamic> toJson() => {
    'schema': 1,
    'hours': hours.toList(),
    'rates': rates.map((r) => r.toJson()).toList(),
  };
}
