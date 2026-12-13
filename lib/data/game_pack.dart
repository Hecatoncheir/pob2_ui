import 'dart:io';

import '../domain/app_release.dart';
import 'app_http.dart';
import 'bundled_engine.dart';
import 'verified_download.dart';
import 'file_digest.dart';

enum GameFile {
  catalog(
    'client-data.json',
    'POB2_GAME_DATA',
    'a48c4d61c518f2b6c8b7cc0f318632961c13cbe73d75c9008b4bdd809f8dcff6',
  ),
  pictures(
    'client-art.zip',
    'POB2_GAME_ART',
    '5aa079de5dd96f3e8f43b4051b5aa10863fc8acd181214b087fc0b9777c6b6b1',
  ),
  tree(
    'ggg-tree.zip',
    'POB2_TREE_ART',
    '1a72711348b6a5aeca1138986e0977194b6f565044fd2a7630b83690616eb0c3',
  );

  const GameFile(this.name, this.environment, this.sha256);
  final String name, environment, sha256;
}

class GamePack {
  const GamePack(this.root, this.kind);
  final Directory root;
  final GameFile kind;

  File get installed => File.fromUri(root.uri.resolve(kind.name));

  File get backup => File('${installed.path}.previous');

  File? get overrideFile {
    final path = Platform.environment[kind.environment];
    return path == null || path.isEmpty ? null : File(path);
  }

  File? get current {
    if (overrideFile case final explicit?) return explicit;
    if (installed.existsSync()) return installed;
    final parent = File(defaultEngineExecutable()).parent;
    final bundled = File.fromUri(parent.uri.resolve(kind.name));
    if (bundled.existsSync()) return bundled;
    return packaged;
  }

  File? get packaged {
    final packaged = inApplication(
      File(Platform.resolvedExecutable).parent,
      macOS: Platform.isMacOS,
    );
    return packaged.existsSync() ? packaged : null;
  }

  File inApplication(Directory directory, {required bool macOS}) {
    final path = macOS
        ? '../Frameworks/App.framework/Resources/flutter_assets'
        : 'data/flutter_assets';
    return File.fromUri(directory.uri.resolve('$path/assets/ggg/${kind.name}'));
  }

  Future<File?> verified() async {
    final file = current;
    if (await _valid(file)) return file;
    // Явный путь используют разработчики для проверки конкретного выпуска.
    if (overrideFile != null) return null;
    final fallback = packaged;
    if (fallback?.path == file?.path) return null;
    return await _valid(fallback) ? fallback : null;
  }

  Future<bool> _valid(File? file) async {
    if (file == null) return false;
    try {
      return await file.exists() && await fileSha256(file) == kind.sha256;
    } on FileSystemException {
      return false;
    }
  }

  Future<void> restore() async {
    if (!await _valid(backup)) {
      throw const FormatException(
        'Предыдущая копия повреждена или предназначена для другой версии.',
      );
    }
    await backup.rename(installed.path);
  }

  Future<void> remove() async {
    if (await _valid(installed)) {
      await installed.rename(backup.path);
    } else if (await installed.exists()) {
      await installed.delete();
    }
  }

  static Future<void> downloadTree(Directory root) async {
    final pack = GamePack(root, GameFile.tree);
    final asset = AppAsset(
      name: pack.kind.name,
      url: AppHttp.treeArchive,
      size: 8535509,
      sha256: pack.kind.sha256,
    );
    await root.create(recursive: true);
    final temp = await root.createTemp('tree-');
    try {
      final file = await VerifiedDownload().download(
        asset,
        temp,
        onProgress: (_) {},
      );
      await pack.install(file);
    } finally {
      await temp.delete(recursive: true);
    }
  }

  Future<void> install(File source) async {
    await root.create(recursive: true);
    final temp = await root.createTemp('pack-');
    try {
      final copy = await source.copy(temp.uri.resolve(kind.name).toFilePath());
      if (await fileSha256(copy) != kind.sha256) {
        final version = kind == GameFile.tree
            ? 'GGG 1.0.0'
            : 'клиента 27340507';
        throw FormatException('Требуется пакет ${kind.name} для $version');
      }
      if (await _valid(installed)) {
        final previous = await installed.copy('${temp.path}/previous');
        await previous.rename(backup.path);
      }
      await copy.rename(installed.path);
    } finally {
      await temp.delete(recursive: true);
    }
  }
}
