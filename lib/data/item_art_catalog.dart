import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import '../domain/build_report.dart';
import '../domain/equipment_item.dart';
import 'client_catalog.dart';
import 'game_pack.dart';

class ItemArtCatalog {
  ItemArtCatalog._(this._archive, this._index);
  ItemArtCatalog.empty() : this._(null, const {});
  static final shared = load(
    GamePack(ClientCatalog.profile(), GameFile.pictures),
  );
  final Archive? _archive;
  final Map<String, String> _index;

  static Future<ItemArtCatalog> load(GamePack pack) async {
    InputFileStream? input;
    try {
      final file = await pack.forReading();
      if (file != null) {
        input = InputFileStream(file.path);
        final zip = ZipDecoder().decodeStream(input);
        return ItemArtCatalog.fromArchive(zip);
      }
    } on Exception {
      input?.closeSync();
    }
    return ItemArtCatalog.empty();
  }

  // Рисунки читаются по запросу. Содержимое архива на диск не извлекается.
  factory ItemArtCatalog.fromArchive(Archive zip) {
    final manifest = zip.find('index.json');
    if (manifest == null)
      throw const FormatException('Нет каталога изображений');
    final names = jsonDecode(utf8.decode(manifest.content)) as Map;
    return ItemArtCatalog._(zip, names.cast<String, String>());
  }

  Uint8List? bytes(String key) {
    final path = _index[key];
    return path == null ? null : _archive?.find(path)?.content;
  }

  String? imageFor(EquipmentItem item) => _image(item.name, item.base);
  String? imageForReport(JsonMap item) =>
      _image(item['name'] as String? ?? '', item['base'] as String? ?? '');

  late final _bases = {
    for (final key in _index.keys)
      if (key.startsWith('item/')) key.substring(5).toLowerCase(): key,
  };

  // У магического предмета название базы может быть между двумя свойствами.
  String? _matchingBase(String label) {
    final words = label.toLowerCase().split(' ');
    if (words.length > 24) return null;
    for (var size = words.length; size > 0; size--) {
      for (var start = 0; start + size <= words.length; start++) {
        final key = _bases[words.sublist(start, start + size).join(' ')];
        if (key != null) return key;
      }
    }
    return null;
  }

  String? _image(String name, String base) {
    final title = base.isNotEmpty && name.endsWith(', $base')
        ? name.substring(0, name.length - base.length - 2)
        : name;
    for (final key in ['unique/$title', 'item/$base', 'item/$name']) {
      if (_index.containsKey(key)) return 'client:$key';
    }
    final key = _matchingBase(base.isEmpty ? name : base);
    if (key != null) return 'client:$key';
    if (base.isEmpty) return null;
    return Uri(scheme: 'symbol', path: base).toString();
  }
}
