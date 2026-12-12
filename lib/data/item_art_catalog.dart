import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

import '../domain/build_report.dart';
import '../domain/equipment_item.dart';
import 'client_catalog.dart';

class ItemArtCatalog {
  const ItemArtCatalog._(this.directory);
  static final shared = _load();
  final Directory? directory;

  static Future<ItemArtCatalog> _load() async {
    final catalog = ClientCatalog(ClientCatalog.profile()).current;
    if (catalog == null) return const ItemArtCatalog._(null);
    final folder = Directory.fromUri(catalog.parent.uri.resolve('item-art/'));
    return ItemArtCatalog._(await folder.exists() ? folder : null);
  }

  String? imageFor(EquipmentItem item) => _image(item.base);
  String? imageForReport(JsonMap item) => _image(item['base'] as String? ?? '');
  String? _image(String base) {
    final root = directory;
    if (base.isEmpty) return null;
    final symbol = Uri(scheme: 'symbol', path: base).toString();
    if (root == null) return symbol;
    final hash = sha256.convert(utf8.encode(base));
    final file = File.fromUri(root.uri.resolve('$hash.png'));
    return file.existsSync() ? file.path : symbol;
  }
}
