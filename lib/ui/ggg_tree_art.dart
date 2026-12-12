import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:archive/archive.dart';
import 'package:material_ui/material_ui.dart';

import '../data/client_catalog.dart';
import '../data/game_pack.dart';
import '../domain/tree_geometry.dart';

class _Sheet {
  _Sheet(this.image, this.frames);
  final ui.Image image;
  final Map<String, Rect> frames;

  static Future<_Sheet> load(Archive zip, String name, {int? width}) async {
    const prefix = 'poe2-skilltree-export-1.0.0/assets/';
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

// Общие атласы декодируются один раз, портрет класса принадлежит конкретному дереву.
class _Atlas {
  _Atlas(
    this.zip,
    this.active,
    this.inactive,
    this.frames,
    this.lines,
    this.start,
  );
  final Archive zip;
  final _Sheet active, inactive, frames, lines, start;
  static final shared = load(GamePack(ClientCatalog.profile(), GameFile.tree));

  static Future<_Atlas?> load(GamePack pack) async {
    final file = await pack.verified();
    if (file == null) return null;
    final zip = ZipDecoder().decodeBytes(await file.readAsBytes());
    final sheets = await Future.wait([
      _Sheet.load(zip, 'skills'),
      _Sheet.load(zip, 'skills-disabled'),
      _Sheet.load(zip, 'frame'),
      _Sheet.load(zip, 'line'),
      _Sheet.load(zip, 'group-background', width: 2048),
    ], cleanUp: (sheet) => sheet.image.dispose());
    return _Atlas(zip, sheets[0], sheets[1], sheets[2], sheets[3], sheets[4]);
  }
}

class GggTreeArt {
  GggTreeArt._(this._atlas, this._portrait, this._className);
  final _Atlas _atlas;
  final _Sheet _portrait;
  final String _className;
  final _paint = Paint()..filterQuality = FilterQuality.medium;

  static Future<GggTreeArt?> load(String className) async {
    final atlas = await _Atlas.shared;
    if (atlas == null) return null;
    final name = 'background-${className.toLowerCase()}';
    final portrait = await _Sheet.load(atlas.zip, name, width: 2048);
    return GggTreeArt._(atlas, portrait, className);
  }

  void dispose() => _portrait.image.dispose();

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
    final circle = _atlas.start.frames['startNode:MainCircle'];
    if (circle != null) {
      canvas.drawImageRect(
        _atlas.start.image,
        circle,
        Rect.fromCircle(center: center, radius: 1900 * scale),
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
      Rect.fromCircle(center: Offset.zero, radius: 1900 * scale),
      _paint,
    );
    canvas.restore();
  }

  void line(Canvas canvas, Offset a, Offset b, double scale, bool active) {
    final sheet = _atlas.lines;
    final rect =
        sheet.frames[active
            ? 'line:LineConnectorActive'
            : 'line:LineConnectorNormal']!;
    final delta = b - a;
    final height = rect.height * scale * 2;
    canvas.save();
    canvas.translate(a.dx, a.dy);
    canvas.rotate(delta.direction);
    canvas.drawImageRect(
      sheet.image,
      rect,
      Rect.fromLTWH(0, -height / 2, delta.distance, height),
      _paint,
    );
    canvas.restore();
  }

  static String frameKey(TreeNode node, bool reachable) {
    if (node.kind == 'Normal') {
      if (node.allocated) return 'frame:PSSkillFrameActive';
      return reachable ? 'frame:PSSkillFrameHighlighted' : 'frame:PSSkillFrame';
    }
    final type = node.kind == 'Socket' ? 'Jewel' : node.kind;
    final state = node.allocated
        ? 'Allocated'
        : reachable
        ? 'CanAllocate'
        : 'Unallocated';
    return 'frame:${type}Frame$state';
  }

  Rect? _icon(TreeNode node, _Sheet sheet) {
    final state = node.allocated ? 'Active' : 'Inactive';
    final suffix = '$state:${node.icon}';
    return sheet.frames['${node.kind.toLowerCase()}$suffix'] ??
        sheet.frames['normal$suffix'];
  }

  bool node(
    Canvas canvas,
    TreeNode node,
    Offset point,
    double scale,
    bool reachable,
  ) {
    if (node.kind == 'ClassStart') return true;
    final frame = _atlas.frames.frames[frameKey(node, reachable)];
    if (frame == null) return false;
    final sheet = node.allocated ? _atlas.active : _atlas.inactive;
    final icon = _icon(node, sheet);
    if (icon == null && node.kind != 'Socket') return false;
    canvas.drawCircle(
      point,
      frame.width * scale * .8,
      Paint()..color = const Color(0xff141214),
    );
    if (icon != null) {
      final diameter = frame.width * scale * 1.35;
      canvas.drawImageRect(
        sheet.image,
        icon,
        Rect.fromCenter(center: point, width: diameter, height: diameter),
        _paint,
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
