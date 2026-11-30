import 'dart:convert';
import 'dart:io';

import '../domain/app_info.dart';
import 'app_http.dart';

class TradeLeagues {
  TradeLeagues({Future<Object?> Function()? fetch}) : _fetch = fetch ?? _load;

  static const standard = 'Standard';
  static const permanent = [standard, 'Hardcore'];
  static const _timeout = Duration(seconds: 5);
  static final _endpoint = Uri.https('api.poe2scout.com', '/poe2/Leagues');

  final Future<Object?> Function() _fetch;
  List<String> _options = permanent;
  DateTime? _expires;
  Future<List<String>>? _pending;

  Future<List<String>> get options {
    if (_expires?.isAfter(DateTime.now()) == true)
      return Future.value(_options);
    return _pending ??= _refresh();
  }

  Future<List<String>> _refresh() async {
    try {
      _options = _current(await Future.sync(_fetch).timeout(_timeout));
      _expires = DateTime.now().add(const Duration(minutes: 15));
    } on Exception {
      _expires = DateTime.now().add(const Duration(minutes: 1));
    } finally {
      _pending = null;
    }
    return _options;
  }

  static List<String> _current(Object? json) {
    if (json is! List || json.isEmpty) throw const FormatException();
    final current = <String>{};
    for (final row in json) {
      if (row case {'Value': final String name, 'IsCurrent': true}) {
        if (name.trim().isNotEmpty && !permanent.contains(name))
          current.add(name);
      }
    }
    return List.unmodifiable([
      ...current.where((name) => !name.startsWith('HC ')),
      ...current.where((name) => name.startsWith('HC ')),
      ...permanent,
    ]);
  }

  static Future<Object?> _load() async {
    final http = AppHttp();
    final client = http.createClient()..connectionTimeout = _timeout;
    try {
      return await _loadResponse(client, http).timeout(_timeout);
    } finally {
      client.close(force: true);
    }
  }

  static Future<Object?> _loadResponse(HttpClient client, AppHttp http) async {
    final request = await client.getUrl(_endpoint);
    request.followRedirects = false;
    request.headers.set(HttpHeaders.userAgentHeader, 'pob2-ui/$appVersion');
    final response = await request.close();
    if (response.statusCode != HttpStatus.ok)
      throw const HttpException('POE2 Scout');
    return jsonDecode(await http.readText(response, limit: 128 * 1024));
  }
}
