import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pob2_ui/data/game_pack.dart';
import 'package:pob2_ui/data/item_art_catalog.dart';
import 'package:pob2_ui/domain/tree_geometry.dart';
import 'package:pob2_ui/ui/ggg_tree_art.dart';

void main() {
  test('Одно изображение подходит русской и английской базе, уникальная вещь имеет своё', () {
    final map = {
      'item/Ring': '1.png',
      'item/Iron Ring': '2.png',
      'item/Кольцо': '1.png',
      'unique/Звезда': '2.png',
      'gem/A': '3.png',
      'inventory/A': '1.png',
    };
    final zip = Archive()
      ..addFile(ArchiveFile.bytes('index.json', utf8.encode(jsonEncode(map))));
    for (final id in [1, 2, 3]) {
      zip.addFile(ArchiveFile.bytes('$id.png', Uint8List.fromList([id])));
    }
    final catalog = ItemArtCatalog.fromArchive(zip);
    for (final base in ['Ring', 'Кольцо']) {
      final url = catalog.imageForReport({'base': base});
      expect(url, 'client:item/$base');
      expect(catalog.bytes('item/$base'), [1]);
    }
    expect(
      catalog.imageForReport({'name': 'Звезда, Кольцо', 'base': 'Кольцо'}),
      'client:unique/Звезда',
    );
    expect(catalog.bytes('unique/Звезда'), [2]);
    expect(
      catalog.imageForReport({
        'name': 'Звезда',
        'base': 'Кольцо',
        'rarity': 'РЕДКОЕ',
      }),
      'client:item/Кольцо',
    );
    expect(
      catalog.imageForReport({
        'name': 'звезда',
        'base': 'Кольцо',
        'rarity': 'УНИКАЛЬНОЕ',
      }),
      'client:unique/Звезда',
    );
    expect(
      catalog.imageForReport({'base': 'Heavy Iron Ring of Light'}),
      'client:item/Iron Ring',
    );
    expect(
      catalog.imageForReport({'base': 'Сияющее кольцо льда'}),
      'client:item/Кольцо',
    );
    expect(catalog.imageForReport({'base': 'Earring'}), 'symbol:Earring');
    expect(catalog.bytes('gem/A'), [3]);
    expect(catalog.bytes('inventory/A'), [1]);
    expect(catalog.bytes('gem/unknown'), isNull);
    expect(() => ItemArtCatalog.fromArchive(Archive()), throwsFormatException);
  });

  test(
    'Неизвестный архив не заменяет пакет и не меняет исходный файл',
    () async {
      final dir = await Directory.systemTemp.createTemp('pack-test-');
      addTearDown(() => dir.delete(recursive: true));
      final source = await File('${dir.path}/test.zip').writeAsString('bad');
      for (final kind in [GameFile.pictures, GameFile.tree]) {
        final pack = GamePack(dir, kind);
        await pack.installed.writeAsString('before');
        await expectLater(pack.install(source), throwsFormatException);
        expect(await pack.installed.readAsString(), 'before');
        expect(await source.readAsString(), 'bad');
      }
      expect(dir.listSync().whereType<Directory>(), isEmpty);
    },
  );

  test('Рамка GGG определяется типом, доступностью и выделением узла', () {
    TreeNode node(String kind, {bool active = false}) =>
        TreeNode(id: 1, x: 0, y: 0, name: '', kind: kind, allocated: active);
    expect(
      GggTreeArt.frameKey(node('Normal'), true),
      'frame:PSSkillFrameHighlighted',
    );
    expect(
      GggTreeArt.frameKey(node('Normal', active: true), false),
      'frame:PSSkillFrameActive',
    );
    expect(
      GggTreeArt.frameKey(node('Keystone'), false),
      'frame:KeystoneFrameUnallocated',
    );
    expect(
      GggTreeArt.frameKey(node('Notable'), true),
      'frame:NotableFrameCanAllocate',
    );
    expect(
      GggTreeArt.frameKey(node('Socket'), false),
      'frame:JewelFrameUnallocated',
    );
  });
}
