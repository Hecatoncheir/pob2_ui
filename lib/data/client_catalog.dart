import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import '../domain/game_dictionary.dart';
import 'game_pack.dart';
import 'installation_store.dart';

class ClientCatalog extends GamePack {
  ClientCatalog(Directory root) : super(root, GameFile.catalog);

  static Directory profile() {
    final base = InstallationStore.defaultRoot();
    return Platform.environment.containsKey('POB2_UI_HOME')
        ? base
        : Directory.fromUri(base.uri.resolve('v2/'));
  }

  Future<GameDictionary> dictionary(String language) async {
    final file = await verified();
    if (file == null || language != 'ru') {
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
