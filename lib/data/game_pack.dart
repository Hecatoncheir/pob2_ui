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
    'dc8092b9a9f3855aa5f41cb8f3d34c746d1420addaacac0bd8df6f72cae608d0',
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

  File? get current {
    final path = Platform.environment[kind.environment];
    if (path != null && path.isNotEmpty) return File(path);
    if (installed.existsSync()) return installed;
    final parent = File(defaultEngineExecutable()).parent;
    final bundled = File.fromUri(parent.uri.resolve(kind.name));
    return bundled.existsSync() ? bundled : null;
  }

  Future<File?> verified() async {
    final file = current;
    if (file == null || !await file.exists()) return null;
    return await fileSha256(file) == kind.sha256 ? file : null;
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
      await file.rename(pack.installed.path);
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
      await copy.rename(installed.path);
    } finally {
      await temp.delete(recursive: true);
    }
  }
}
