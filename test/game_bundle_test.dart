import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pob2_ui/data/client_catalog.dart';
import 'package:pob2_ui/data/file_digest.dart';
import 'package:pob2_ui/data/game_pack.dart';
import 'package:pob2_ui/domain/build_report.dart';
import 'package:pob2_ui/domain/node_preview.dart';
import 'package:pob2_ui/domain/tree_geometry.dart';
import 'package:pob2_ui/ui/ggg_tree_art.dart';
import 'package:pob2_ui/ui/tree_canvas.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final root = Directory('assets/ggg');

  test('Сборка включает три проверенных пакета GGG', () async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    for (final kind in GameFile.values) {
      expect(manifest.listAssets(), contains('assets/ggg/${kind.name}'));
      final pack = GamePack(root, kind);
      expect(await fileSha256(pack.installed), kind.sha256);
      expect(
        pack.inApplication(Directory('/app'), macOS: false).uri.path,
        endsWith('/data/flutter_assets/assets/ggg/${kind.name}'),
      );
      expect(
        pack.inApplication(Directory('/app/MacOS'), macOS: true).uri.path,
        endsWith(
          '/Frameworks/App.framework/Resources/flutter_assets/assets/ggg/${kind.name}',
        ),
      );
    }
  });

  test('Всем восхождениям соответствуют портрет и русская подпись', () async {
    final archive = ZipDecoder().decodeBytes(
      await GamePack(root, GameFile.tree).installed.readAsBytes(),
    );
    JsonMap read(String name) => jsonDecode(
      utf8.decode(
        archive.find('poe2-skilltree-export-1.0.0/$name.json')!.content,
      ),
    ) as JsonMap;
    final dictionary = await ClientCatalog(root).dictionary('ru');
    var count = 0;
    for (final c in jsonRows(read('data')['classes'])) {
      final branches = jsonRows(c['ascendancies']);
      if (branches.isEmpty) continue;
      final name = c['name'] as String;
      final frames =
          read('assets/background-${name.toLowerCase()}')['frames'] as JsonMap;
      for (final (i, branch) in branches.indexed) {
        final title = branch['name'] as String?;
        if (title == null || title.isEmpty) continue;
        count++;
        expect(frames.containsKey('class$name:Class${i + 1}'), isTrue);
        expect(dictionary.translate(title), isNot(title));
      }
    }
    expect(count, 27);
    expect(dictionary.translate('20% increased Armour'), '20% повышение брони');
    expect(dictionary.translate('Abyssal Lich'), 'Лич Бездны');
    expect(jsonMap(read('assets/mastery-effect-active')['frames']).length, 63);
    expect(
      jsonMap(read('assets/mastery-effect-disabled')['frames']).length,
      63,
    );
  });

  test('Портрет охватывает все узлы ветви, включая гнёзда', () {
    TreeNode node(int id, String type, double x) => TreeNode.fromJson({
      'id': id,
      'x': x,
      'y': 0,
      'name': 'Titan',
      'type': type,
      'portrait': 'classWarrior:Class1',
      'preview': true,
      'allocated': false,
    });
    final start = node(1, 'AscendClassStart', -16000);
    final passive = node(2, 'AscendNotable', -17000);
    final socket = node(3, 'Socket', -18000);
    final scene = TreeScene(
      TreeGeometry.fromNodes(
        '1.0.0',
        [start, passive, socket],
        [(1, 2), (2, 3)],
      ),
    );
    expect(scene.roots.values.single, start);
    expect(
      (scene.branchBounds.values.single.center - scene.points[2]!).distance,
      lessThan(1e-8),
    );
    expect(scene.portraitAt(scene.points[3]!), start.portrait);
    expect(
      GggTreeArt.frameKey(passive, true),
      'frame:AscendancyFrameNotableCanAllocate',
    );
    expect(GggTreeArt.frameKey(start, true), 'frame:AscendancyStartNode');
  });

  test('Подсветка доходит до взятого узла и не включает его в цену', () {
    final preview = NodePreview(
      tooltip: {
        'path': [42, 38, 10],
        'points': 2,
        'origin': 7,
      },
    );
    expect(preview.route, [42, 38, 10, 7]);
    expect(preview.path, [42, 38, 10]);
    expect(preview.points, 2);
    expect(NodePreview(tooltip: {}).route, isEmpty);
  });
}
