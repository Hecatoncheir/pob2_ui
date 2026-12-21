import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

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

  late final warrior = GggTreeArt.load(
    'Warrior',
    pack: GamePack(root, GameFile.tree),
  );
  test(
    'Для каждой характеристики в атласе GGG есть значок нужного цвета',
    () async {
      final art = (await warrior)!;
      const names = ['Strength', 'Dexterity', 'Intelligence'];
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);
      for (final (index, name) in names.indexed) {
        final node = TreeNode(
          id: index + 1,
          x: 0,
          y: 0,
          name: name,
          kind: 'Normal',
          allocated: true,
          isAttribute: true,
          icon: 'Art/2DArt/SkillIcons/passives/plus${name.toLowerCase()}.png',
        );
        expect(
          art.node(canvas, node, ui.Offset(50 + index * 100.0, 50), 1, true),
          isTrue,
        );
        final dot = treeNodeColor(node);
        final channels = [dot.r, dot.g, dot.b];
        expect(channels[index], greaterThan(.8));
        expect(channels.where((c) => c > .8), hasLength(1));
      }
      final picture = recorder.endRecording();
      final image = await picture.toImage(300, 100);
      final pixels = (await image.toByteData())!;
      image.dispose();
      picture.dispose();
      // В центре всех значков белый плюс. Сравниваем каналы за его пределами.
      for (var index = 0; index < names.length; index++) {
        final offset = (300 * 60 + index * 100 + 60) * 4;
        final channels = [
          for (var c = 0; c < 3; c++) pixels.getUint8(offset + c),
        ];
        expect(
          channels[index],
          greaterThan(channels[(index + 1) % 3]),
          reason: names[index],
        );
        expect(
          channels[index],
          greaterThan(channels[(index + 2) % 3]),
          reason: names[index],
        );
      }
    },
  );

  test(
    'Рамка восхождения привязана к старту даже при открытии скрытой ветви',
    () async {
      final orbits = (await warrior)!.orbits;
      expect(orbits.branches, hasLength(27));
      expect(orbits.hiddenConnections, hasLength(19));
      expect(orbits.hiddenConnections, containsAll([64962, 32805]));
      expect(orbits.hiddenConnections, isNot(contains(20677)));
      const key = 'classMonk:Class3';
      final art = orbits.branches[key]!;
      expect(art.x, -1153.55);
      expect(art.y, 666);
      expect(orbits.choices, containsAll([3781, 52395]));
      expect(orbits.choices, isNot(contains(34817)));
      TreeNode node(int id, String kind, double x, double y) => TreeNode(
        id: id,
        x: x,
        y: y,
        kind: kind,
        name: '',
        allocated: id == 74,
        portrait: key,
      );
      final start = node(74, 'AscendClassStart', 1153.55, -666);
      final choice = node(3781, 'AscendNotable', 697.65, 475.23);
      final hidden = node(34567, 'AscendNotable', -599.15, -1176.86);
      for (final nodes in [
        [start, choice],
        [start, choice, hidden],
      ]) {
        final scene = TreeScene(
          TreeGeometry.fromNodes('1.0.0', nodes, []),
          orbits: orbits,
        );
        expect(
          (scene.branchBounds[key]!.center - scene.center).distance,
          lessThan(1e-8),
        );
        expect(scene.portraitAt(scene.points[74]!), key);
      }
      expect(
        GggTreeArt.frameKey(choice, false, choice: true),
        'frame:AscendancyFrameMultichoiceUnallocated',
      );
    },
  );

  test('Дуги и прямые соответствуют связям дерева GGG', () async {
    final art = await warrior;
    final orbits = art!.orbits;
    // Развилка у узла характеристик и соседнее кольцо из экспорта GGG.
    expect(orbits.sweep(56045, 24647), closeTo(-1.234, .01));
    expect(orbits.sweep(24647, 56045), -orbits.sweep(56045, 24647));
    expect(orbits.sweep(58182, 7344).abs(), closeTo(1.5708, .001));
    expect(orbits.sweep(56045, 11604), 0);
    // Явная прямая на общем кольце.
    expect(orbits.sweep(10267, 8456), 0);
  });

  test(
    'Вестник войны в обзоре и вблизи получает свой портрет из клиента',
    () async {
      const asset = 'assets/ggg/warbringer.webp';
      expect(
        await fileSha256(File(asset)),
        '14867bf9a28906dbc29b01a5a2ef09e27303df62386e9ebff2e1bc60d2c1abda',
      );
      final art = (await warrior)!;
      for (final overview in [true, false]) {
        final recorder = ui.PictureRecorder();
        final canvas = ui.Canvas(recorder);
        for (final index in [0, 2]) {
          final bounds = ui.Rect.fromLTWH(index * 50.0, 0, 100, 100);
          art.branch(
            canvas,
            bounds,
            'classWarrior:Class$index',
            false,
            overview,
          );
        }
        final picture = recorder.endRecording();
        final image = await picture.toImage(200, 100);
        final pixels = await image.toByteData();
        image.dispose();
        picture.dispose();
        // Справа от головы у Вестника войны светлое небо, у Воина тёмная стена.
        int red(int x) => pixels!.getUint8((200 * 35 + x) * 4);
        expect(red(168), greaterThan(red(68) + 50));
      }
    },
  );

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
