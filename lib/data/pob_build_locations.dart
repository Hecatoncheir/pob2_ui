import 'dart:io';

import 'pob_window_repository.dart';

class PobBuildLocations {
  PobBuildLocations(this.read);

  final Future<PobBuildFolders> Function() read;

  Future<Directory?> defaultWithoutWine() async {
    final folder = (await read()).suggested;
    return folder == null ? null : Directory(folder);
  }

  Future<String?> find() async {
    final folders = (await read()).paths;
    if (folders.length > 1) {
      throw StateError('Найдено несколько папок PoB. Выберите нужную вручную.');
    }
    return folders.singleOrNull;
  }
}
