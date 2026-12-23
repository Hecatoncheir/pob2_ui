import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pob2_ui/data/item_art_catalog.dart';
import 'package:pob2_ui/domain/build_report.dart';
import 'package:pob2_ui/domain/original_tree_scene.dart';
import 'package:pob2_ui/domain/tree_geometry.dart';
import 'package:pob2_ui/ui/attribute_picker.dart';
import 'package:pob2_ui/ui/item_artwork_image.dart';
import 'package:pob2_ui/ui/original_tree_artwork.dart';
import 'package:pob2_ui/ui/tree_canvas.dart';
import 'package:pob2_ui/ui/tree_jewel_artwork.dart';

Future<ui.Image> _whiteImage() async {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawColor(Colors.white, ui.BlendMode.src);
  final picture = recorder.endRecording();
  final image = await picture.toImage(1, 1);
  picture.dispose();
  return image;
}

Map<String, dynamic> _rectangle(double start, double end, List<double> color) =>
    {
      'texture': 'solid',
      'positions': [start, start, end, start, end, end, start, end],
      'uv': [0, 0, 1, 0, 1, 1, 0, 1],
      'color': color,
      'blend': 'ALPHA',
      'clamp': true,
    };

void main() {
  test('Связь с первым узлом видна только для выбранного старта', () {
    final scene = TreeScene(
      TreeGeometry.fromJson({
        'version': '1.0.1',
        'nodes': [
          for (final id in [47175, 3936, 42])
            {
              'id': id,
              'x': id,
              'y': 1,
              'name': '$id',
              'type': id == 3936 ? 'Normal' : 'ClassStart',
              'allocated': id != 42,
            },
        ],
        'edges': [
          [47175, 3936],
          [42, 3936],
        ],
      }),
    );
    expect(scene.drawsEdge(47175, 3936), isTrue);
    expect(scene.drawsEdge(3936, 47175), isTrue);
    expect(scene.drawsEdge(42, 3936), isFalse);
  });

  test('Связи перехода к старту не рисуются даже при подсветке пути', () {
    final tree = TreeGeometry.fromJson({
      'version': '0_5',
      'nodes': [
        for (final id in [4739, 12795, 44871])
          {
            'id': id,
            'x': id / 20,
            'y': (id % 7) * 20,
            'name': '$id',
            'type': 'Normal',
            'allocated': false,
          },
      ],
      'edges': [
        [4739, 12795],
        [4739, 44871],
        [12795, 44871],
      ],
      'hiddenEdges': [
        [4739, 12795],
        [12795, 44871],
      ],
    });
    final transform = TransformationController();
    addTearDown(transform.dispose);
    final painter = TreePainter(
      TreeScene(tree),
      null,
      null,
      '',
      {},
      transform,
      const Size(1800, 1800),
      null,
      null,
      planPath: const [44871, 12795, 4739],
      comparisonPaths: (const [44871, 12795, 4739], const []),
    );
    expect(tree.edges, hasLength(3));
    expect(
      (Canvas canvas) => painter.paint(canvas, const Size(1800, 1800)),
      paintsExactlyCountTimes(#drawLine, 2),
    );
  });

  testWidgets('Миниатюра следует за самоцветом при смене гнезда', (
    tester,
  ) async {
    await tester.runAsync(() async => ItemArtCatalog.shared);
    final scene = TreeScene(
      TreeGeometry.fromJson({
        'nodes': [
          for (final id in [1, 2])
            {
              'id': id,
              'x': id * 70,
              'y': 80,
              'name': 'Jewel Socket',
              'type': 'Socket',
              'allocated': true,
            },
        ],
        'edges': [],
        'scene': {'scale': 1, 'offsetX': 0, 'offsetY': 0, 'commands': []},
      }),
    );
    Future<void> show(int node) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: TreeJewelArtwork(
            scene: scene,
            report: BuildReport.fromJson({
              'source': 'ggg-native',
              'items': [
                {
                  'id': 42,
                  'name': 'Red Spark',
                  'base': 'Ruby',
                  'rarity': 'RARE',
                },
              ],
              'slots': [
                for (final id in [1, 2])
                  {'nodeId': id, 'itemId': id == node ? 42 : 0},
              ],
            }),
            child: const SizedBox(width: 240, height: 180),
          ),
        ),
      );
      await tester.runAsync(() async => ItemArtCatalog.shared);
      await tester.pumpAndSettle();
    }

    await show(1);
    final first = find.byKey(const ValueKey('tree-jewel-1'));
    expect(
      tester.widget<ItemArtworkImage>(first).url,
      anyOf('symbol:Ruby', 'client:item/Ruby'),
    );
    expect(tester.getCenter(first), const Offset(70, 80));
    await show(2);
    expect(first, findsNothing);
    expect(
      tester.getCenter(find.byKey(const ValueKey('tree-jewel-2'))),
      const Offset(140, 80),
    );
    await show(0);
    expect(find.byType(ItemArtworkImage), findsNothing);
  });

  testWidgets('Фон сцены прозрачен, остальные команды PoB сохранены', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final image = await _whiteImage();
      final scene = OriginalTreeScene.fromJson({
        'width': 100,
        'height': 100,
        'scale': 1,
        'offsetX': 0,
        'offsetY': 0,
        'commands': [
          _rectangle(0, 100, [8 / 255, 12 / 255, 17 / 255, 1]),
          _rectangle(40, 60, [1, 0, 0, 1]),
        ],
      });
      final artwork = OriginalTreeArtwork(scene, {'solid': image});
      final output = await artwork.picture.toImage(100, 100);
      final pixels = (await output.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      ))!;
      expect(_pixel(pixels, 10, 10), [0, 0, 0, 0]);
      expect(_pixel(pixels, 50, 50), [255, 0, 0, 255]);
      output.dispose();
      artwork.dispose();
      image.dispose();
    });
  });

  testWidgets('Атрибуты идут горизонтально и передают Lua индексы 1–3', (
    tester,
  ) async {
    int? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 320,
              child: StatefulBuilder(
                builder: (context, setState) => AttributePicker(
                  options: [
                    for (final name in [
                      'Strength',
                      'Dexterity',
                      'Intelligence',
                    ])
                      {'id': 39037, 'name': name},
                  ],
                  value: selected,
                  onChanged: (value) => setState(() => selected = value),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    final positions = [
      for (var index = 1; index <= 3; index++)
        tester.getCenter(find.byKey(ValueKey('attribute-$index'))),
    ];
    expect(positions.map((point) => point.dy).toSet(), hasLength(1));
    expect(positions[0].dx, lessThan(positions[1].dx));
    expect(positions[1].dx, lessThan(positions[2].dx));
    for (var index = 1; index <= 3; index++) {
      await tester.tap(find.byKey(ValueKey('attribute-$index')));
      await tester.pumpAndSettle();
      expect(selected, index);
      expect(tester.takeException(), isNull);
    }
    expect(find.byType(DropdownButtonFormField<int>), findsNothing);
  });
}

List<int> _pixel(ByteData pixels, int x, int y) => [
  for (var channel = 0; channel < 4; channel++)
    pixels.getUint8((y * 100 + x) * 4 + channel),
];
