import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import '../domain/app_info.dart';

const _scope = 'account:characters';
const _www = 'www.pathofexile.com';
const _api = 'api.pathofexile.com';

class GggClient {
  GggClient(this.id, String callback, this.character)
    : redirect = _redirect(callback) {
    if (!RegExp(r'^[a-zA-Z0-9._-]{1,128}$').hasMatch(id)) {
      throw const FormatException(
        'Укажите публичный client_id, зарегистрированный у GGG.',
      );
    }
    if (character.isEmpty ||
        character.length > 128 ||
        RegExp(r'[\\/\x00-\x1f]').hasMatch(character) ||
        character == '.' ||
        character == '..') {
      throw const FormatException('Проверьте имя персонажа.');
    }
  }

  final String id, character;
  final Uri redirect;

  static Uri _redirect(String text) {
    final uri = Uri.tryParse(text);
    if (uri == null ||
        uri.scheme != 'http' ||
        uri.host != '127.0.0.1' ||
        !uri.hasPort ||
        uri.port < 1 ||
        uri.port > 65535 ||
        uri.hasQuery ||
        uri.hasFragment ||
        uri.userInfo.isNotEmpty ||
        uri.toString() != text) {
      throw const FormatException(
        'Нужен зарегистрированный адрес вида http://127.0.0.1:8080/callback.',
      );
    }
    return uri;
  }
}

typedef GggRequest = Future<String> Function(
  Uri url, {
  Map<String, String>? form,
  String? token,
});

class GggSignIn {
  GggSignIn({this.openBrowser = _open, this.request});
  final Future<void> Function(Uri) openBrowser;
  final GggRequest? request;
  final _http = HttpClient()..connectionTimeout = const Duration(seconds: 15);
  HttpServer? _server;
  bool _closed = false;

  void close() {
    _closed = true;
    _http.close(force: true);
    _server?.close(force: true);
  }

  static Future<void> _open(Uri url) async {
    final program = Platform.isWindows
        ? 'rundll32.exe'
        : Platform.isMacOS
        ? '/usr/bin/open'
        : 'xdg-open';
    await Process.start(program, [
      if (Platform.isWindows) 'url.dll,FileProtocolHandler',
      url.toString(),
    ], mode: ProcessStartMode.detached);
  }

  static String _nonce() {
    final rng = Random.secure();
    return base64Url
        .encode(List.generate(32, (_) => rng.nextInt(256)))
        .replaceAll('=', '');
  }

  Future<String> read(GggClient client) async {
    try {
      final verifier = _nonce();
      final code = await _authorize(client, verifier);
      if (_closed) throw const FormatException('Вход отменён.');
      _http.userAgent =
          'OAuth ${client.id}/$appVersion (contact: https://github.com/$appRepository/issues)';
      final token = await _exchange(client, verifier, code);
      final url = Uri(
        scheme: 'https',
        host: _api,
        pathSegments: ['character', 'poe2', client.character],
      );
      final raw = await (request ?? _send)(
        url,
        token: token,
      ).timeout(const Duration(seconds: 30));
      final body = jsonDecode(raw);
      if (body is! Map || body['character'] is! Map) {
        throw const FormatException(
          'Персонаж не найден. Проверьте имя и аккаунт.',
        );
      }
      return raw;
    } on TimeoutException {
      throw const FormatException(
        'Время ожидания GGG истекло. Повторите вход.',
      );
    } on FormatException catch (error) {
      if (error.source != null)
        throw const FormatException('Некорректный ответ GGG.');
      rethrow;
    } on Exception {
      throw const FormatException(
        'Не удалось войти. Проверьте браузер, свободный порт и соединение с GGG.',
      );
    } finally {
      close();
    }
  }

  Future<String> _authorize(GggClient client, String verifier) async {
    final state = _nonce();
    final digest = sha256.convert(ascii.encode(verifier));
    final url = Uri.https(_www, '/oauth/authorize', {
      'client_id': client.id,
      'response_type': 'code',
      'scope': _scope,
      'state': state,
      'redirect_uri': client.redirect.toString(),
      'code_challenge': base64Url.encode(digest.bytes).replaceAll('=', ''),
      'code_challenge_method': 'S256',
    });
    final server = await HttpServer.bind(
      InternetAddress.loopbackIPv4,
      client.redirect.port,
    );
    _server = server;
    if (_closed) throw const FormatException('Вход отменён.');
    try {
      await openBrowser(url);
      return await _callback(
        server,
        client.redirect,
        state,
      ).timeout(const Duration(minutes: 3));
    } finally {
      _server = null;
      await server.close(force: true);
    }
  }

  bool _validRedirect(HttpRequest req, Uri redirect, String state) {
    final params = req.uri.queryParametersAll;
    return req.method == 'GET' &&
        req.uri.path == redirect.path &&
        req.headers.value('host') == redirect.authority &&
        params['state']?.length == 1 &&
        params['state']!.single == state;
  }

  Future<String> _callback(
    HttpServer server,
    Uri redirect,
    String state,
  ) async {
    await for (final req in server) {
      final params = req.uri.queryParametersAll;
      final valid = _validRedirect(req, redirect, state);
      final res = req.response;
      res.headers.set('Cache-Control', 'no-store');
      res.headers.set('Referrer-Policy', 'no-referrer');
      res.headers.contentType = ContentType.text;
      res.statusCode = valid ? 200 : 400;
      res.write(
        valid
            ? 'Вернитесь в PoB II. Эту вкладку можно закрыть.'
            : 'Запрос не принят.',
      );
      await res.close();
      if (!valid) continue;
      return _verifiedCode(params);
    }
    throw const FormatException('Вход отменён.');
  }

  String _verifiedCode(Map<String, List<String>> params) {
    final codes = params['code'];
    if (params.containsKey('error') ||
        codes == null ||
        codes.length != 1 ||
        codes.single.isEmpty) {
      throw const FormatException('GGG не подтвердил доступ к персонажам.');
    }
    return codes.single;
  }

  Future<String> _exchange(
    GggClient client,
    String verifier,
    String code,
  ) async {
    final raw = await (request ?? _send)(
      Uri.https(_www, '/oauth/token'),
      form: {
        'client_id': client.id,
        'grant_type': 'authorization_code',
        'code': code,
        'code_verifier': verifier,
        'scope': _scope,
        'redirect_uri': client.redirect.toString(),
      },
    ).timeout(const Duration(seconds: 30));
    final data = jsonDecode(raw);
    if (data case {'access_token': final String token} when token.isNotEmpty)
      return token;
    throw const FormatException('GGG не выдал разрешение на чтение персонажа.');
  }

  Future<String> _send(
    Uri url, {
    Map<String, String>? form,
    String? token,
  }) async {
    final req = await _http.openUrl(form == null ? 'GET' : 'POST', url);
    req.followRedirects = false;
    req.headers.set('Accept', 'application/json');
    if (token != null) req.headers.set('Authorization', 'Bearer $token');
    if (form != null) {
      req.headers.set('Content-Type', 'application/x-www-form-urlencoded');
      req.write(Uri(queryParameters: form).query);
    }
    final res = await req.close();
    if (res.statusCode != 200) throw FormatException(_failure(res.statusCode));
    final bytes = BytesBuilder(copy: false);
    await for (final chunk in res) {
      if (bytes.length + chunk.length > 1048576)
        throw const FormatException('Ответ GGG превышает 1 МиБ.');
      bytes.add(chunk);
    }
    return utf8.decode(bytes.takeBytes());
  }

  static String _failure(int status) => switch (status) {
    400 || 401 || 403 => 'GGG отклонил запрос. Проверьте client_id, адрес возврата и разрешение account:characters.',
    404 => 'Персонаж не найден.',
    429 => 'Слишком много запросов к GGG. Попробуйте позже.',
    _ => 'Ошибка GGG (HTTP $status).',
  };
}
