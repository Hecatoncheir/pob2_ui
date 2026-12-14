import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pob2_ui/data/file_digest.dart';
import 'package:pob2_ui/data/game_pack.dart';
import 'package:pob2_ui/domain/app_release.dart';

class _LocalPack extends GamePack {
  _LocalPack(Directory root, [GameFile kind = GameFile.tree])
    : super(root, kind);
  @override
  File? get overrideFile => null;
  @override
  File get packaged => File('assets/ggg/${kind.name}');
}

void main() {
  test('Пакеты из другой категории не заменяют установленные данные и резервную копию', () async {
    final dir = await Directory.systemTemp.createTemp('ggg-rollback-');
    addTearDown(() => dir.delete(recursive: true));
    final catalog = _LocalPack(dir, GameFile.catalog);
    final tree = _LocalPack(dir, GameFile.tree);
    await catalog.install(catalog.packaged);
    await catalog.install(catalog.packaged);
    for (final kind in GameFile.values) {
      final pack = _LocalPack(dir, kind);
      await expectLater(
        pack.install(
          kind == GameFile.catalog ? tree.packaged : catalog.packaged,
        ),
        throwsFormatException,
      );
    }
    expect(await fileSha256(catalog.installed), GameFile.catalog.sha256);
    expect(await fileSha256(catalog.backup), GameFile.catalog.sha256);
    await catalog.installed.writeAsString('повреждено');
    expect((await catalog.verified())?.path, catalog.packaged.path);
    await catalog.restore();
    expect((await catalog.verified())?.path, catalog.installed.path);
  });

  test(
    'Профиль восстанавливает проверенную копию и пропускает повреждённую',
    () async {
      final dir = await Directory.systemTemp.createTemp('profile-v2-');
      addTearDown(() => dir.delete(recursive: true));
      final pack = _LocalPack(dir);
      await pack.install(pack.packaged);
      await pack.remove();
      final bundled = (await pack.verified())!;
      expect(bundled.path, isNot(pack.installed.path));
      expect(await fileSha256(bundled), GameFile.tree.sha256);
      await pack.restore();
      expect((await pack.verified())?.path, pack.installed.path);
      await pack.install(pack.packaged);
      await pack.installed.writeAsString('повреждено');
      expect((await pack.verified())?.path, pack.packaged.path);
      await pack.restore();
      expect((await pack.verified())?.path, pack.installed.path);
      await pack.backup.writeAsString('нет данных');
      await expectLater(pack.restore(), throwsFormatException);
      expect((await pack.verified())?.path, pack.installed.path);
    },
  );
  test('Отключение копии дожидается завершения чтения в Windows', () async {
    final dir = await Directory.systemTemp.createTemp('profile-lock-');
    addTearDown(() => dir.delete(recursive: true));
    final pack = _LocalPack(dir);
    await pack.install(pack.packaged);
    final handle = await pack.installed.open();
    final close = Future<void>.delayed(
      const Duration(milliseconds: 200),
      () async {
        await handle.close();
      },
    );
    try {
      await pack.remove();
    } finally {
      await close;
    }
    expect(await pack.installed.exists(), isFalse);
    expect(await fileSha256(pack.backup), GameFile.tree.sha256);
  }, skip: !Platform.isWindows);
  test(
    'Ветка v2 обновляет кандидата до стабильного выпуска и исключает 1.x',
    () {
      final stable = AppVersion.parse('v2.0.0');
      expect(stable.updates('2.0.0-dev.1'), isTrue);
      expect(stable.updates('2.0.0-rc.3+329'), isTrue);
      expect(stable.updates('2.0.0'), isFalse);
      expect(stable.updates('2.0.1-rc.1'), isFalse);
      expect(AppVersion.parse('v1.9.9').updates('0.0.0'), isFalse);
    },
  );
}
