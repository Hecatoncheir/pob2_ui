import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';

import '../domain/game_version.dart';
import 'game_pack.dart';

/// Читаем только три известных файла, не извлекая каталог в произвольные пути.
class GameBundle {
  const GameBundle(this.root);
  final Directory root;

  Future<void> install(File source) async {
    await root.create(recursive: true);
    final staging = await root.createTemp('ggg-');
    try {
      await Isolate.run(() => _prepare(staging, source));
      await _replace(staging);
    } finally {
      if (await staging.exists()) await staging.delete(recursive: true);
    }
  }

  static void _prepare(Directory staging, File source) {
    if (source.lengthSync() > 160 * 1024 * 1024) {
      throw const FormatException('Превышен размер комплекта GGG.');
    }
    final stream = InputFileStream(source.path);
    try {
      final zip = ZipDirectory()..read(stream);
      final manifest = jsonDecode(
        utf8.decode(_bytes(zip, 'release.json', 64 * 1024)),
      );
      _checkVersion(manifest);
      for (final kind in GameFile.values) {
        final data = _bytes(
          zip,
          'pob2_ui/assets/ggg/${kind.name}',
          110 * 1024 * 1024,
        );
        if (sha256.convert(data).toString() != kind.sha256 ||
            manifest['sha256']['ui/${kind.name}'] != kind.sha256) {
          throw FormatException('Не совпала контрольная сумма ${kind.name}.');
        }
        GamePack(staging, kind).installed.writeAsBytesSync(data, flush: true);
      }
    } on FormatException {
      rethrow;
    } on FileSystemException {
      rethrow;
    } catch (_) {
      throw const FormatException('Повреждён комплект данных GGG.');
    } finally {
      stream.closeSync();
    }
  }

  static void _checkVersion(Object? data) {
    if (data case {
      'schema': 1,
      'version': {
        'tree': GameVersion.tree,
        'client': GameVersion.client,
        'league': GameVersion.league,
      },
      'sha256': Map(),
    }) {
      return;
    }
    throw const FormatException('Комплект несовместим с этой версией движка.');
  }

  static Uint8List _bytes(ZipDirectory zip, String name, int limit) {
    final matches = zip.fileHeaders.where((h) => h.filename == name);
    if (matches.length != 1) throw FormatException('Ожидался один файл $name.');
    final header = matches.single;
    final file = header.file;
    if (file == null ||
        file.filename != name ||
        file.compressionMethod != CompressionType.none ||
        header.compressionMethod != 0 ||
        header.compressedSize != header.uncompressedSize ||
        header.uncompressedSize > limit) {
      throw FormatException('Неизвестный формат файла $name.');
    }
    return file.getStream().toUint8List();
  }

  // Действующие проверенные файлы уже идентичны. Их можно оставить открытыми
  // на Windows. Для прочих заранее сохраняем копии на случай ошибки записи.
  Future<void> _replace(Directory staging) async {
    final undo = <File, File?>{};
    try {
      for (final kind in GameFile.values) {
        final pack = GamePack(root, kind);
        final dest = pack.installed;
        if (await pack.isInstalledValid()) continue;
        final backup = await dest.exists()
            ? await dest.copy('${staging.path}/old-${kind.name}')
            : null;
        await GamePack(staging, kind).installed.rename(dest.path);
        undo[dest] = backup;
      }
    } on FileSystemException {
      await _rollback(undo);
      rethrow;
    }
  }

  Future<void> _rollback(Map<File, File?> undo) async {
    for (final item in undo.entries.toList().reversed) {
      if (item.value case final copy?) {
        await copy.rename(item.key.path);
      } else {
        await item.key.delete();
      }
    }
  }
}
