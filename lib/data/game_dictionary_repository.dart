import 'dart:io';

import '../domain/app_language.dart';
import '../domain/game_dictionary.dart';
import 'client_catalog.dart';

class GameDictionaryRepository {
  GameDictionaryRepository(this.root);
  final Directory root;
  Future<GameDictionary> load(AppLanguage language) =>
      ClientCatalog(root).dictionary(language.code);
}
