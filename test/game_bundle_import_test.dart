import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pob2_ui/data/game_bundle.dart';
import 'package:pob2_ui/data/game_pack.dart';

void main() {
  late Directory root;
  setUp(() async {
    root = await Directory.systemTemp.createTemp('ggg-import-');
  });
  tearDown(() async => root.delete(recursive: true));
  test('Чужая лига не изменяет существующий каталог', () async {
    final catalog = GamePack(root, GameFile.catalog).installed;
    await catalog.writeAsString('old');
    final file = File('${root.path}/unrelated.zip');
    final manifest = ArchiveFile.string(
      'release.json',
      '{"schema":1,"version":{"tree":"other"}}',
    )..compression = CompressionType.none;
    await file.writeAsBytes(ZipEncoder().encode(Archive()..addFile(manifest)));
    await expectLater(GameBundle(root).install(file), throwsFormatException);
    expect(await catalog.readAsString(), 'old');
    expect(root.listSync(), hasLength(2));
  });

  final pack = Platform.environment['POB2_BUNDLE_TEST'];
  test(
    'Полный комплект pob2-data устанавливается только в профиль',
    () async {
      final bundle = GameBundle(root);
      final blocked = GamePack(root, GameFile.tree).installed;
      final catalog = GamePack(root, GameFile.catalog).installed;
      await catalog.writeAsString('old');
      await Directory(blocked.path).create();
      await expectLater(
        bundle.install(File(pack!)),
        throwsA(isA<FileSystemException>()),
      );
      expect(await catalog.readAsString(), 'old');
      expect(
        await GamePack(root, GameFile.pictures).installed.exists(),
        isFalse,
      );
      await Directory(blocked.path).delete();
      await bundle.install(File(pack));
      for (final kind in GameFile.values) {
        expect(await GamePack(root, kind).isInstalledValid(), isTrue);
      }
      expect(root.listSync(), hasLength(3));
    },
    skip: pack == null,
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
