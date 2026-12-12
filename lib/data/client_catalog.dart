import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import '../domain/game_dictionary.dart';
import 'bundled_engine.dart';
import 'file_digest.dart';
import 'installation_store.dart';

class ClientCatalog {
  ClientCatalog(this.root);
  final Directory root;

  static Directory profile() {
    final base = InstallationStore.defaultRoot();
    return Platform.environment.containsKey('POB2_UI_HOME')
        ? base
        : Directory.fromUri(base.uri.resolve('v2/'));
  }

  static const digest =
      'dc8092b9a9f3855aa5f41cb8f3d34c746d1420addaacac0bd8df6f72cae608d0';
  File get installed => File.fromUri(root.uri.resolve('client-data.json'));

  File? get current {
    final path = Platform.environment['POB2_GAME_DATA'];
    if (path != null && path.isNotEmpty) return File(path);
    if (installed.existsSync()) return installed;
    final bundled = File.fromUri(
      File(defaultEngineExecutable()).parent.uri.resolve('client-data.json'),
    );
    return bundled.existsSync() ? bundled : null;
  }

  Future<void> install(File source) async {
    await root.create(recursive: true);
    final temp = await root.createTemp('catalog-');
    try {
      final copy = await source.copy(
        temp.uri.resolve('catalog.json').toFilePath(),
      );
      if (await fileSha256(copy) != digest) {
        throw const FormatException(
          'Требуется пакет client-data.json для версии клиента 27340507',
        );
      }
      await copy.rename(installed.path);
    } finally {
      await temp.delete(recursive: true);
    }
  }

  Future<GameDictionary> dictionary(String language) async {
    final file = current;
    if (file == null || language != 'ru' || await fileSha256(file) != digest) {
      return GameDictionary.english();
    }
    return Isolate.run(() {
      final data = jsonDecode(file.readAsStringSync()) as Map;
      final english = <String, String>{};
      final russian = <String, String>{};
      for (final item in [...data['gems'] as List, ...data['items'] as List]) {
        final key = '${english.length}';
        english[key] = item['name'] as String;
        russian[key] = item['ru'] as String;
      }
      return GameDictionary(language, english, russian);
    });
  }
}
