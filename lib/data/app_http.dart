import '../domain/game_version.dart';

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../domain/app_info.dart';

typedef HttpClientFactory = HttpClient Function();

class AppHttp {
  AppHttp({HttpClientFactory? clientFactory, String? apiToken})
    : _factory = clientFactory ?? HttpClient.new,
      _apiToken = apiToken ?? Platform.environment['POB2_GITHUB_TOKEN'];
  final HttpClientFactory _factory;
  final String? _apiToken;

  HttpClient createClient() =>
      _factory()..connectionTimeout = const Duration(seconds: 20);

  static final treeArchive = Uri.https(
    'codeload.github.com',
    '/grindinggear/poe2-skilltree-export/zip/refs/tags/${GameVersion.tree}',
  );

  static bool trusted(Uri uri) =>
      uri == treeArchive ||
      uri.scheme == 'https' &&
          uri.userInfo.isEmpty &&
          uri.port == 443 &&
          const {
            'api.github.com',
            'github.com',
            'release-assets.githubusercontent.com',
            'objects.githubusercontent.com',
          }.contains(uri.host);

  Future<HttpClientResponse> get(
    HttpClient client,
    Uri uri, {
    int offset = 0,
  }) async {
    var current = uri;
    for (var attempt = 0; attempt < 6; attempt++) {
      if (!trusted(current))
        throw const HttpException('Небезопасный адрес обновления');
      final response = await _requestWithRetry(client, current, offset);
      if (![301, 302, 303, 307, 308].contains(response.statusCode))
        return response;
      final location = response.headers.value(HttpHeaders.locationHeader);
      await response.drain<void>();
      if (location == null)
        throw const HttpException('У перенаправления нет адреса');
      current = current.resolve(location);
    }
    throw const HttpException('Слишком много перенаправлений');
  }

  Future<HttpClientResponse> _request(
    HttpClient client,
    Uri uri,
    int offset,
  ) async {
    final request = await client
        .getUrl(uri)
        .timeout(const Duration(seconds: 25));
    request.followRedirects = false;
    request.headers.set('User-Agent', 'pob2-ui/$appVersion');
    request.headers.set('Accept', 'application/vnd.github+json');
    if (uri.host == 'api.github.com' && _apiToken != null)
      request.headers.set('Authorization', 'Bearer $_apiToken');
    if (offset > 0)
      request.headers.set(HttpHeaders.rangeHeader, 'bytes=$offset-');
    return request.close().timeout(const Duration(seconds: 30));
  }

  Future<HttpClientResponse> _requestWithRetry(
    HttpClient client,
    Uri uri,
    int offset,
  ) async {
    for (var attempt = 0; attempt < 3; attempt++) {
      final lastAttempt = attempt == 2;
      try {
        final response = await _request(client, uri, offset);
        if (lastAttempt ||
            !const {502, 503, 504}.contains(response.statusCode)) {
          return response;
        }
        await response.drain<void>().timeout(const Duration(seconds: 30));
      } on Exception catch (failure) {
        if (lastAttempt || !_retryableConnection(failure)) rethrow;
      }
      await Future<void>.delayed(Duration(milliseconds: 400 * (attempt + 1)));
    }
    throw const HttpException('Не удалось получить ответ сервера');
  }

  static bool _retryableConnection(Exception failure) =>
      failure is HandshakeException ||
      failure is SocketException ||
      failure is TimeoutException;

  Future<String> readText(
    HttpClientResponse response, {
    int limit = 2 * 1024 * 1024,
  }) async {
    final bytes = <int>[];
    await for (final chunk in response.timeout(const Duration(seconds: 30))) {
      bytes.addAll(chunk);
      if (bytes.length > limit)
        throw const HttpException('Ответ превышает допустимый размер');
    }
    return utf8.decode(bytes);
  }
}
