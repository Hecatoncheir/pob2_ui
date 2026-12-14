import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pob2_ui/data/ggg_sign_in.dart';

Future<String> freeCallback() async {
  final socket = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
  final url = 'http://127.0.0.1:${socket.port}/callback';
  await socket.close();
  return url;
}

Future<int> callback(Uri redirect, String state, {bool denied = false}) async {
  final http = HttpClient()..findProxy = (_) => 'DIRECT';
  try {
    final url = redirect.replace(
      queryParameters: {
        'state': state,
        if (denied) 'error': 'access_denied' else 'code': 'one_time_code',
      },
    );
    final request = await http.getUrl(url);
    final res = await request.close();
    await res.drain<void>();
    return res.statusCode;
  } finally {
    http.close(force: true);
  }
}

void main() {
  test('Запрещены внешние адреса, фрагменты, секреты и подмена пути', () {
    for (final text in [
      'http://127.0.0.1/',
      'https://ggg.example:8080/',
      'http://127.0.0.1:8080/cb#x',
      'http://foo@127.0.0.1:8080/cb',
      'http://127.0.0.1:8080/cb?a=b',
      'http://127.0.0.1:0/cb',
    ]) {
      expect(() => GggClient('client', text, 'Игрок'), throwsFormatException);
    }
    expect(
      () => GggClient('client', 'http://127.0.0.1:8080/cb', '../x'),
      throwsFormatException,
    );
  });
  test('PKCE проверяет state, использует S256 и передаёт токен только API персонажей', () async {
    final config = GggClient('example', await freeCallback(), 'Мой герой');
    late String challenge;
    late Future<void> browser;
    final signIn = GggSignIn(
      openBrowser: (uri) async {
        expect(uri.origin, 'https://www.pathofexile.com');
        expect(uri.path, '/oauth/authorize');
        final params = uri.queryParameters;
        expect(params['scope'], 'account:characters');
        expect(params['code_challenge_method'], 'S256');
        expect(params['redirect_uri'], config.redirect.toString());
        challenge = params['code_challenge']!;
        browser = Future(() async {
          expect(await callback(config.redirect, 'wrong'), 400);
          expect(await callback(config.redirect, params['state']!), 200);
        });
      },
      request: (uri, {form, token}) async {
        if (form != null) {
          expect(uri.toString(), 'https://www.pathofexile.com/oauth/token');
          expect(form.containsKey('client_secret'), isFalse);
          expect(form['code'], 'one_time_code');
          expect(token, isNull);
          final hash = sha256.convert(ascii.encode(form['code_verifier']!));
          expect(base64Url.encode(hash.bytes).replaceAll('=', ''), challenge);
          return '{"access_token":"once"}';
        }
        expect(uri.origin, 'https://api.pathofexile.com');
        expect(uri.pathSegments, ['character', 'poe2', 'Мой герой']);
        expect(token, 'once');
        return '{"character":{"class":"Warrior"}}';
      },
    );
    final result = await signIn
        .read(config)
        .timeout(const Duration(seconds: 10));
    await browser;
    expect(result, '{"character":{"class":"Warrior"}}');
    final socket = await ServerSocket.bind(
      InternetAddress.loopbackIPv4,
      config.redirect.port,
    );
    await socket.close();
  });
  test('Отказ пользователя не вызывает обмен кода', () async {
    final config = GggClient('example', await freeCallback(), 'Герой');
    final signIn = GggSignIn(
      openBrowser: (uri) async {
        unawaited(
          callback(
            config.redirect,
            uri.queryParameters['state']!,
            denied: true,
          ),
        );
      },
      request: (uri, {form, token}) async => fail('Запрос после отказа'),
    );
    await expectLater(
      signIn.read(config).timeout(const Duration(seconds: 10)),
      throwsFormatException,
    );
  });
}
