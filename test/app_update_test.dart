import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pob2_ui/data/app_http.dart';
import 'package:pob2_ui/data/app_installer.dart';
import 'package:pob2_ui/data/app_release_service.dart';
import 'package:pob2_ui/data/file_digest.dart';
import 'package:pob2_ui/data/installation_store.dart';
import 'package:pob2_ui/data/managed_installation.dart';
import 'package:pob2_ui/data/session_repository.dart';
import 'package:pob2_ui/data/verified_download.dart';
import 'package:pob2_ui/domain/app_release.dart';
import 'package:pob2_ui/ui/app_update_cubit.dart';
import 'package:pob2_ui/ui/app_update_state.dart';

import 'support/temporary_directory.dart';

const digestAbc =
    'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad';
const releaseAssetsHost = 'release-assets.githubusercontent.com';
const handshakeFailure = HandshakeException(
  'Connection terminated during handshake',
);

class RoutedClient implements HttpClient {
  RoutedClient(this.server, {this.beforeGet});
  final HttpServer server;
  final void Function(Uri)? beforeGet;
  final HttpClient inner = HttpClient();
  @override
  Future<HttpClientRequest> getUrl(Uri url) async {
    beforeGet?.call(url);
    return inner.getUrl(Uri.http('127.0.0.1:${server.port}', url.path));
  }

  @override
  set connectionTimeout(Duration? value) => inner.connectionTimeout = value;
  @override
  void close({bool force = false}) => inner.close(force: force);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeInstaller extends AppInstaller {
  ManagedInstallation? installation;
  @override
  Future<ManagedInstallation?> detect() async => installation;
  bool started = false;
  @override
  Future<void> start(
    File package,
    ManagedInstallation installation, {
    required String version,
  }) async {
    started = true;
  }
}

class TestReleases extends AppReleaseService {
  int calls = 0;
  @override
  Future<AppRelease?> latest(String target) async {
    calls++;
    return AppRelease(version: const AppVersion(999, 0, 0), notes: 'Проверка');
  }
}

void main() {
  late Directory temporary;
  setUp(() async {
    temporary = await Directory.systemTemp.createTemp('pob2-update-test-');
  });
  tearDown(() async {
    await removeTemporaryDirectory(temporary);
  });

  test('Версии сравниваются числами; нестабильные теги отклоняются', () {
    expect(
      AppVersion.parse('v0.10.0').compareTo(AppVersion.parse('0.9.9')),
      greaterThan(0),
    );
    expect('${AppVersion.parse('1.2.3+4')}', '1.2.3');
    for (final value in ['v01.2.3', 'v1.2.3-beta', '../1.2.3', '1.2']) {
      expect(() => AppVersion.parse(value), throwsFormatException);
    }
  });

  test('Подмена источника и неподходящий пакет не принимаются', () {
    final name = installerName('1.2.3', 'windows-x64');
    final json = <String, dynamic>{
      'tag_name': 'v1.2.3',
      'assets': [
        {
          'name': name,
          'size': 3,
          'browser_download_url': 'https://evil.example/$name',
        },
      ],
    };
    expect(() => AppRelease.parse(json, 'windows-x64'), throwsFormatException);
    expect(AppRelease.parse(json, 'linux-x64')!.installer, isNull);
    expect(
      AppRelease.parse({...json, 'prerelease': true}, 'windows-x64'),
      isNull,
    );
    for (final url in [
      'http://github.com/a',
      'https://github.com.evil.test/a',
      'https://user@github.com/a',
      'https://github.com:444/a',
    ]) {
      expect(AppHttp.trusted(Uri.parse(url)), isFalse);
    }
  });

  test(
    'SHA-256 проверяет реальное содержимое, включая путь с пробелами',
    () async {
      final file = await File.fromUri(
        temporary.uri.resolve('данные%20с%20пробелом'),
      ).writeAsString('abc');
      expect(await fileSha256(file), digestAbc);
      final asset = AppAsset(
        name: 'test.run',
        url: Uri.https('github.com', '/test'),
        size: 3,
        sha256: digestAbc,
      );
      expect(await VerifiedDownload().verify(file, asset), isTrue);
      await file.writeAsString('abd');
      expect(await VerifiedDownload().verify(file, asset), isFalse);
    },
  );

  test('Загрузка продолжает Range и отклоняет неверную сумму', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    var range = '';
    server.listen((request) async {
      range = request.headers.value('range') ?? '';
      request.response.statusCode = 206;
      request.response.headers.set('content-range', 'bytes 1-2/3');
      request.response.write('bc');
      await request.response.close();
    });
    final http = AppHttp(clientFactory: () => RoutedClient(server));
    final asset = AppAsset(
      name: 'test.run',
      url: Uri.https('github.com', '/test'),
      size: 3,
      sha256: digestAbc,
    );
    await File.fromUri(temporary.uri.resolve('test.run.part'))
        .writeAsString('a');
    final result = await VerifiedDownload(http: http)
        .download(asset, temporary, onProgress: (_) {});
    expect(range, 'bytes=1-');
    expect(await result.readAsString(), 'abc');
    await result.delete();
    await File.fromUri(temporary.uri.resolve('test.run.part'))
        .writeAsString('x');
    await expectLater(
      VerifiedDownload(http: http)
          .download(asset, temporary, onProgress: (_) {}),
      throwsFormatException,
    );
    expect(
      await File.fromUri(temporary.uri.resolve('test.run.part')).exists(),
      isFalse,
    );
  });

  test('Перенаправление за пределы GitHub блокируется', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((request) async {
      request.response.statusCode = 302;
      request.response.headers.set('location', 'https://evil.example/file');
      await request.response.close();
    });
    final http = AppHttp(clientFactory: () => RoutedClient(server));
    final client = http.createClient();
    addTearDown(() => client.close(force: true));
    await expectLater(
      http.get(client, Uri.https('github.com', '/test')),
      throwsA(isA<HttpException>()),
    );
  });

  test('Временные 504 повторяются ограниченно и сохраняют Range', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    var calls = 0;
    final ranges = <String?>[];
    server.listen((request) async {
      ranges.add(request.headers.value('range'));
      request.response.statusCode = ++calls < 3 ? 504 : 206;
      await request.response.close();
    });
    final http = AppHttp(clientFactory: () => RoutedClient(server));
    final client = http.createClient();
    addTearDown(() => client.close(force: true));
    final response = await http.get(
      client,
      Uri.https('github.com', '/test'),
      offset: 5,
    );
    await response.drain<void>();
    expect(response.statusCode, 206);
    expect(ranges, ['bytes=5-', 'bytes=5-', 'bytes=5-']);
  });

  test(
    'Разовый обрыв TLS после перенаправления сохраняет Range и SHA-256',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      final ranges = <String?>[];
      server.listen((request) async {
        ranges.add(request.headers.value(HttpHeaders.rangeHeader));
        if (request.uri.path == '/test') {
          request.response.statusCode = HttpStatus.found;
          request.response.headers.set(
            HttpHeaders.locationHeader,
            'https://$releaseAssetsHost/asset',
          );
        } else {
          request.response.statusCode = HttpStatus.partialContent;
          request.response.headers.set(
            HttpHeaders.contentRangeHeader,
            'bytes 1-2/3',
          );
          request.response.write('bc');
        }
        await request.response.close();
      });
      var assetAttempts = 0;
      final http = AppHttp(
        clientFactory: () => RoutedClient(
          server,
          beforeGet: (uri) {
            if (uri.host == releaseAssetsHost && ++assetAttempts == 1) {
              throw handshakeFailure;
            }
          },
        ),
      );
      final asset = AppAsset(
        name: 'test.run',
        url: Uri.https('github.com', '/test'),
        size: 3,
        sha256: digestAbc,
      );
      final part = File.fromUri(temporary.uri.resolve('test.run.part'));
      await part.writeAsString('a');

      final result = await VerifiedDownload(http: http)
          .download(asset, temporary, onProgress: (_) {});

      expect(assetAttempts, 2);
      expect(ranges, everyElement('bytes=1-'));
      expect(await fileSha256(result), digestAbc);
      expect(await part.exists(), isFalse);
    },
  );

  test('Постоянный обрыв TLS прекращает загрузку после трёх попыток', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((request) async {
      request.response.statusCode = HttpStatus.found;
      request.response.headers.set(
        HttpHeaders.locationHeader,
        'https://$releaseAssetsHost/asset',
      );
      await request.response.close();
    });
    var assetAttempts = 0;
    final http = AppHttp(
      clientFactory: () => RoutedClient(
        server,
        beforeGet: (uri) {
          if (uri.host == releaseAssetsHost) {
            assetAttempts++;
            throw handshakeFailure;
          }
        },
      ),
    );
    final client = http.createClient();
    addTearDown(() => client.close(force: true));

    await expectLater(
      http.get(client, Uri.https('github.com', '/test')),
      throwsA(isA<HandshakeException>()),
    );

    expect(assetAttempts, 3);
  });

  test('404 означает отсутствие релиза, 500 — ошибку проверки', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    var status = 404;
    server.listen((request) async {
      request.response.statusCode = status;
      await request.response.close();
    });
    final service = AppReleaseService(
      http: AppHttp(clientFactory: () => RoutedClient(server)),
    );
    expect(await service.latest('windows-x64'), isNull);
    status = 500;
    await expectLater(
      service.latest('windows-x64'),
      throwsA(isA<HttpException>()),
    );
  });

  test('Неудачное сохранение сборки блокирует запуск установщика', () async {
    final file = await File.fromUri(temporary.uri.resolve('update.run'))
        .writeAsString('abc');
    final installer = FakeInstaller();
    final model = AppUpdateCubit(
      root: temporary,
      installer: installer,
      initialState: AppUpdateState(
        release: AppRelease(
          version: AppVersion.parse('9.0.0'),
          notes: '',
          installer: AppAsset(
            name: 'update.run',
            url: Uri.https('github.com', '/test'),
            size: 3,
            sha256: digestAbc,
          ),
        ),
        installation: ManagedInstallation(root: temporary, kind: 'linux-run'),
        package: file,
        phase: UpdatePhase.ready,
      ),
    );
    addTearDown(model.close);
    expect(
      await model.install(() async {
        throw StateError('Сохранение невозможно');
      }),
      isFalse,
    );
    expect(installer.started, isFalse);
    expect(await model.install(() async {}), isTrue);
    expect(installer.started, isTrue);
  });

  test('Черновик XML сохраняется отдельно от рассчитанной сборки', () async {
    final sessions = SessionRepository(temporary);
    await sessions.save('<build/>');
    await sessions.saveDraft('<незаконченный');
    expect(await sessions.read(), '<build/>');
    expect(await sessions.readDraft(), '<незаконченный');
  });

  test('Каталоги данных соответствуют каждой ОС', () {
    expect(
      InstallationStore.defaultRoot(
        system: 'linux',
        environment: {'HOME': '/home/test'},
      ).uri.path,
      endsWith('/home/test/.local/share/pob2_ui/'),
    );
    expect(
      InstallationStore.defaultRoot(
        system: 'linux',
        environment: {'HOME': '/home/test', 'XDG_DATA_HOME': '/data'},
      ).uri.path,
      endsWith('/data/pob2_ui/'),
    );
    expect(
      Uri.decodeComponent(
        InstallationStore.defaultRoot(
          system: 'macos',
          environment: {'HOME': '/Users/test'},
        ).uri.path,
      ),
      endsWith('/Users/test/Library/Application Support/pob2_ui/'),
    );
    expect(
      InstallationStore.defaultRoot(
        environment: {'POB2_UI_HOME': temporary.path},
      ).path,
      temporary.absolute.path,
    );
  });

  test(
    'После запуска проверяется выпуск и читается настройка загрузки',
    () async {
      final releases = TestReleases();
      final installer = FakeInstaller()
        ..installation = ManagedInstallation(
          root: temporary,
          kind: 'linux-run',
        );
      final model = AppUpdateCubit(
        root: temporary,
        installer: installer,
        releases: releases,
      );
      addTearDown(model.close);
      await Directory.fromUri(temporary.uri.resolve('versions/')).create();
      await model.preferences.writeAsString('{"autoDownload":true}');
      await model.initialize();
      expect(releases.calls, 1);
      expect(model.state.installation, installer.installation);
      expect(model.state.autoDownload, isTrue);
      expect(model.state.phase, UpdatePhase.available);
      expect(temporary.listSync(recursive: true), hasLength(2));
    },
  );

  test(
    'Переносная копия и --offline обходятся без запросов к GitHub',
    () async {
      final releases = TestReleases();
      final installer = FakeInstaller();
      final model = AppUpdateCubit(
        root: temporary,
        installer: installer,
        releases: releases,
      );
      addTearDown(model.close);
      await model.initialize();
      expect(model.state.message, contains('Переносные'));
      expect(model.state.message, isNot(contains('запись')));
      installer.installation = ManagedInstallation(
        root: temporary,
        kind: 'linux-run',
      );
      await model.initialize(offline: true);
      expect(model.state.message, contains('--offline'));
      await model.check();
      expect(releases.calls, 0);
      expect(temporary.listSync(), isEmpty);
    },
  );

  test('Отдельное сообщение при недоступном каталоге версий', () async {
    final releases = TestReleases();
    final installer = FakeInstaller()
      ..installation = ManagedInstallation(root: temporary, kind: 'linux-run');
    final model = AppUpdateCubit(
      root: temporary,
      installer: installer,
      releases: releases,
    );
    addTearDown(model.close);
    await File.fromUri(temporary.uri.resolve('versions')).create();
    await model.initialize();
    expect(model.state.message, contains('права на запись'));
    expect(model.state.error, isNotNull);
    expect(model.state.installation, isNull);
    expect(releases.calls, 0);
  });

  test('Маркер должен принадлежать именно установленной версии', () async {
    final folder = await Directory.fromUri(
      temporary.uri.resolve('versions/2.0.3/'),
    ).create(recursive: true);
    final app = await File.fromUri(folder.uri.resolve('pob2_ui')).create();
    expect(await ManagedInstallation.detect(executable: app.path), isNull);
    final kind = Platform.isWindows ? 'windows-inno' : 'linux-run';
    final marker = File.fromUri(temporary.uri.resolve('pob2-install.json'));
    await marker.writeAsString(
      jsonEncode({'id': 'dev.hecatoncheir.pob2Ui', 'schema': 1, 'kind': kind}),
    );
    final detected = await ManagedInstallation.detect(executable: app.path);
    expect(detected?.kind, kind);
    await detected!.checkWritable();
  }, skip: Platform.isMacOS);

  test(
    'Автоматическая загрузка выключена по умолчанию и сохраняется явно',
    () async {
      final model = AppUpdateCubit(root: temporary);
      addTearDown(model.close);
      expect(model.state.autoDownload, isFalse);
      await model.setAutoDownload(true);
      expect(jsonDecode(await model.preferences.readAsString()), {
        'autoDownload': true,
      });
    },
  );
}
