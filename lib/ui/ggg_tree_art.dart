import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart' show compute;
import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';

import '../data/client_catalog.dart';
import '../data/game_pack.dart';
import '../data/tree_orbits.dart';
import '../domain/game_version.dart';
import '../domain/tree_geometry.dart';
import 'loaded_tree_artwork.dart';
import 'tree_link.dart';

class _Sheet {
  _Sheet(this.image, this.frames);
  final ui.Image image;
  final Map<String, Rect> frames;

  static Future<_Sheet> load(Archive zip, String name, {int? width}) async {
    const prefix = 'poe2-skilltree-export-${GameVersion.tree}/assets/';
    final data = zip.find('$prefix$name.webp')!.content;
    final metadata =
        jsonDecode(utf8.decode(zip.find('$prefix$name.json')!.content)) as Map;
    final codec = await ui.instantiateImageCodec(data, targetWidth: width);
    try {
      final image = (await codec.getNextFrame()).image;
      final ratio = image.width / (metadata['meta']['size']['w'] as int);
      final frames = <String, Rect>{};
      for (final entry in (metadata['frames'] as Map).entries) {
        final rect = (entry.value['frame'] as Map).cast<String, int>();
        frames[entry.key as String] = Rect.fromLTWH(
          ratio * rect['x']!,
          ratio * rect['y']!,
          ratio * rect['w']!,
          ratio * rect['h']!,
        );
      }
      return _Sheet(image, frames);
    } finally {
      codec.dispose();
    }
  }
}

// Все классы видны одновременно. Текстуры общие для всех сборок.
class _Atlas {
  _Atlas(
    this.active,
    this.inactive,
    this.frames,
    this.start,
    this.effects,
    this.dimEffects,
    this.portraits,
    this.orbits,
  );
  final _Sheet active, inactive, frames, start, effects, dimEffects;
  final Map<String, _Sheet> portraits;
  final TreeOrbits orbits;
  static final shared = load(GamePack(ClientCatalog.profile(), GameFile.tree));

  // В атласе GGG 1.0.0 для Вестника войны повторяется портрет Воина.
  static Future<void> _loadWarbringer(Map<String, _Sheet> portraits) async {
    const key = 'classWarrior:Class2';
    try {
      final bytes = await rootBundle.load('assets/ggg/warbringer.webp');
      final image = await decodeTreeImage(
        Uint8List.sublistView(bytes),
        targetWidth: 960,
      );
      final frame = Rect.fromLTWH(
        0,
        0,
        image.width.toDouble(),
        image.height.toDouble(),
      );
      portraits[key] = _Sheet(image, {key: frame});
    } on FlutterError catch (error) {
      debugPrint('Не найден портрет Вестника войны. $error');
    } on Exception catch (error) {
      debugPrint('Не удалось прочитать портрет Вестника войны. $error');
    }
  }

  static Future<_Atlas?> load(GamePack pack) async {
    final file = await pack.verified();
    if (file == null) return null;
    final zip = ZipDecoder().decodeBytes(await file.readAsBytes());
    const data = 'poe2-skilltree-export-${GameVersion.tree}/data.json';
    final orbits = compute(TreeOrbits.decode, zip.find(data)!.content);
    final names = zip.files
        .map((file) => file.name.split('/').last)
        .where(
          (name) => name.startsWith('background-') && name.endsWith('.webp'),
        )
        .map((name) => name.split('.').first);
    final sheets = await Future.wait([
      _Sheet.load(zip, 'skills'),
      _Sheet.load(zip, 'skills-disabled'),
      _Sheet.load(zip, 'frame'),
      _Sheet.load(zip, 'group-background', width: 2048),
      _Sheet.load(zip, 'mastery-effect-active'),
      _Sheet.load(zip, 'mastery-effect-disabled'),
      for (final name in names)
        _Sheet.load(zip, name, width: name == 'background-witch' ? 2880 : 2048),
    ], cleanUp: (sheet) => sheet.image.dispose());
    final portraits = {
      for (final sheet in sheets.skip(6))
        for (final key in sheet.frames.keys) key: sheet,
    };
    await _loadWarbringer(portraits);
    return _Atlas(
      sheets[0],
      sheets[1],
      sheets[2],
      sheets[3],
      sheets[4],
      sheets[5],
      portraits,
      await orbits,
    );
  }
}

class GggTreeArt {
  GggTreeArt._(this._atlas, this._portrait, this._className);
  final _Atlas _atlas;
  TreeOrbits get orbits => _atlas.orbits;
  final _Sheet _portrait;
  final String _className;
  final _paint = Paint()..filterQuality = FilterQuality.medium;

  static Future<GggTreeArt?> load(String className, {GamePack? pack}) async {
    final atlas = await (pack == null ? _Atlas.shared : _Atlas.load(pack));
    final sheet = atlas?.portraits['class$className:Class0'];
    if (atlas == null || sheet == null) return null;
    return GggTreeArt._(atlas, sheet, className);
  }

  void background(Canvas canvas, Offset center, double scale, Offset? start) {
    final picture = _portrait.frames['class$_className:Class0'];
    if (picture != null) {
      canvas.drawImageRect(
        _portrait.image,
        picture,
        Rect.fromCircle(center: center, radius: 1430 * scale),
        _paint,
      );
    }
    _circle(canvas, center, scale, start);
  }

  void _circle(Canvas canvas, Offset center, double scale, Offset? start) {
    final circle = _atlas.start.frames['startNode:MainCircle'];
    if (circle != null) {
      canvas.drawImageRect(
        _atlas.start.image,
        circle,
        Rect.fromCircle(center: center, radius: 2000 * scale),
        _paint,
      );
    }
    final highlight = _atlas.start.frames['startNode:MainCircleActive'];
    if (start == null || highlight == null) return;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate((start - center).direction + math.pi / 2);
    canvas.drawImageRect(
      _atlas.start.image,
      highlight,
      Rect.fromCircle(center: Offset.zero, radius: 2000 * scale),
      _paint,
    );
    canvas.restore();
  }

  void branch(
    Canvas canvas,
    Rect bounds,
    String key,
    bool active,
    bool overview, {
    Offset? start,
  }) {
    final sheet = _atlas.portraits[key];
    if (sheet == null) return;
    final disk = Path()..addOval(bounds);
    canvas.save();
    canvas.clipPath(disk);
    canvas.drawImageRect(
      sheet.image,
      sheet.frames[key]!,
      bounds,
      Paint()
        ..filterQuality = FilterQuality.medium
        ..color = Color(overview ? 0xe0ffffff : 0xacffffff),
    );
    canvas.restore();
    if (!overview || active) {
      _circle(canvas, bounds.center, bounds.width / 3000, start);
      return;
    }
    canvas.drawPath(
      disk,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = const Color(0x80584f42)
        ..strokeWidth = bounds.width * .002,
    );
  }

  void effect(Canvas canvas, TreeNode node, Offset point, double scale) {
    final state = node.allocated ? 'Active' : 'Inactive';
    final sheet = node.allocated ? _atlas.effects : _atlas.dimEffects;
    final rect = sheet.frames['masteryEffect$state:${node.background}'];
    if (rect == null) return;
    canvas.drawImageRect(
      sheet.image,
      rect,
      Rect.fromCenter(
        center: point,
        width: rect.width * scale * 4,
        height: rect.height * scale * 4,
      ),
      node.allocated
          ? _paint
          : (Paint()
              ..filterQuality = FilterQuality.medium
              ..blendMode = BlendMode.plus
              ..color = const Color(0x43ffffff)),
    );
  }

  // Золотая подсветка и тёмная окантовка повторяют профиль соединителя GGG.
  static const _lit = [
    (34.0, Color(0x2466502e)),
    (25.0, Color(0x56776131)),
    (17.0, Color(0x989b7333)),
    (11.0, Color(0xffcca464)),
    (7.0, Color(0xffb79e69)),
    (4.0, Color(0xffdec598)),
    (2.0, Color(0xfffffcdc)),
  ];
  static const _dim = [(11.0, Color(0xff4a4337)), (7.0, Color(0xff1a150c))];
  final _stroke = Paint()..style = PaintingStyle.stroke;

  void line(
    Canvas canvas,
    TreeLink link,
    double scale,
    bool active, {
    bool branch = false,
    bool reachable = false,
  }) {
    final strokes = branch && !active
        ? (reachable ? _next : _closed)
        : (active ? _lit : _dim);
    for (final (width, color) in strokes) {
      link.draw(
        canvas,
        _stroke
          ..strokeWidth = width * scale
          ..color = color,
      );
    }
  }

  static const _closed = [(20.0, Color(0x443c3329)), (15.0, Color(0xf0080708))];
  static const _next = [
    (32.0, Color(0x303f3222)),
    (19.0, Color(0xff231912)),
    (10.0, Color(0xff54391f)),
    (5.0, Color(0xff725333)),
  ];

  static String _state(bool allocated, bool reachable) {
    if (allocated) return 'Allocated';
    return reachable ? 'CanAllocate' : 'Unallocated';
  }

  static String frameKey(TreeNode node, bool reachable, {bool choice = false}) {
    if (node.kind == 'AscendClassStart') return 'frame:AscendancyStartNode';
    if (node.kind == 'Normal') {
      if (node.allocated) return 'frame:PSSkillFrameActive';
      return reachable ? 'frame:PSSkillFrameHighlighted' : 'frame:PSSkillFrame';
    }
    if (choice && node.kind == 'AscendNotable') {
      return 'frame:AscendancyFrameMultichoice${_state(node.allocated, reachable)}';
    }
    final type = node.kind == 'Socket' ? 'Jewel' : node.kind;
    final state = _state(node.allocated, reachable);
    if (type.startsWith('Ascend'))
      return 'frame:AscendancyFrame${type.substring(6)}$state';
    return 'frame:${type}Frame$state';
  }

  Rect? _icon(TreeNode node, _Sheet sheet) {
    final state = node.allocated ? 'Active' : 'Inactive';
    final suffix = '$state:${node.icon}';
    final kind = node.kind.replaceFirst('Ascend', '').toLowerCase();
    return sheet.frames['$kind$suffix'] ?? sheet.frames['normal$suffix'];
  }

  final _dimIcon = Paint()
    ..filterQuality = FilterQuality.medium
    ..color = const Color(0x9fffffff);

  void _drawIcon(
    Canvas canvas,
    ui.Image image,
    Rect icon,
    Offset point,
    double diameter,
    bool cropped,
    bool dim,
  ) {
    if (cropped) {
      canvas.save();
      canvas.clipPath(
        Path()..addOval(Rect.fromCircle(center: point, radius: diameter / 2)),
      );
    }
    canvas.drawImageRect(
      image,
      icon,
      Rect.fromCenter(center: point, width: diameter, height: diameter),
      dim ? _dimIcon : _paint,
    );
    if (cropped) canvas.restore();
  }

  bool node(
    Canvas canvas,
    TreeNode node,
    Offset point,
    double scale,
    bool reachable, {
    bool detailed = true,
  }) {
    if (node.kind == 'ClassStart') return true;
    final choice = orbits.choices.contains(node.sourceId ?? node.id);
    final frame =
        _atlas.frames.frames[frameKey(node, reachable, choice: choice)];
    if (frame == null) return false;
    final sheet = node.allocated ? _atlas.active : _atlas.inactive;
    final start = node.kind == 'AscendClassStart';
    final icon = start ? null : _icon(node, sheet);
    if (!start && icon == null && node.kind != 'Socket') return false;
    canvas.drawCircle(
      point,
      frame.width * scale * .8,
      Paint()..color = const Color(0xff141214),
    );
    if (icon != null) {
      _drawIcon(
        canvas,
        sheet.image,
        icon,
        point,
        frame.width * scale * 1.35,
        detailed && node.portrait != null,
        node.portrait != null && !node.allocated && !reachable,
      );
    }
    canvas.drawImageRect(
      _atlas.frames.image,
      frame,
      Rect.fromCenter(
        center: point,
        width: frame.width * scale * 2,
        height: frame.height * scale * 2,
      ),
      _paint,
    );
    return true;
  }
}
