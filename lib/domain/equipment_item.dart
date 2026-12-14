import 'build_report.dart';
import 'item_comparison.dart';
import 'item_name.dart';

class EquipmentItem {
  EquipmentItem.fromJson(JsonMap json)
    : id = json['id'] as int?,
      name = json['name'] as String,
      base = json['base'] as String? ?? '',
      raw = json['raw'] as String,
      rarity = json['rarity'] as String? ?? 'NORMAL',
      baseLine = json['baseLine'] as int?,
      insertBase = json['insertBase'] == true,
      runes = jsonMap(json['runes']),
      defenceValues = jsonMap(json['defenceValues']),
      weapon = jsonMap(json['weapon']),
      definition = jsonMap(json['definition']),
      candidates = List.unmodifiable(jsonRows(json['candidates'])),
      unsupported = List.unmodifiable(jsonRows(json['unsupported']));
  final int? id;
  final String name, base, raw, rarity;
  final JsonMap definition, weapon, runes, defenceValues;
  final int? baseLine;
  final bool insertBase;

  String withRunes(int count, Iterable<String> ids) {
    final line = RegExp(
      r'^\s*(rune sockets|гнёзда рун|руна|rune)\s*:',
      caseSensitive: false,
    );
    return [
      ...raw.split('\n').where((value) => !line.hasMatch(value)),
      if (count > 0) 'Rune sockets: $count',
      for (final id in ids)
        if (id.isNotEmpty) 'Rune: $id',
    ].join('\n');
  }

  String selectBase(JsonMap base) {
    final lines = raw.split('\n');
    final index = (baseLine ?? 0) - 1;
    if (index >= 0 && index < lines.length) {
      final name = base['name'] as String;
      if (insertBase) {
        lines.insert(index + 1, name);
      } else {
        lines[index] = name;
      }
    }
    final id = RegExp(r'^\s*(base id|код базы)\s*:', caseSensitive: false);
    lines.removeWhere(id.hasMatch);
    lines.add('Base ID: ${base["id"]}');
    return lines.join('\n');
  }

  final List<JsonMap> unsupported, candidates;
  String get displayName => readableItemName(name, base);
}

class ItemInspection {
  ItemInspection.fromJson(JsonMap json)
    : item = EquipmentItem.fromJson(jsonMap(json['item'])),
      slots = List.unmodifiable(jsonStrings(json['slots'])),
      compatible = json['compatible'] == true,
      lines = List.unmodifiable(jsonRows(json['lines'])),
      buildRevision = null,
      comparison = json['comparison'] is JsonMap
          ? ItemComparison.fromJson(json['comparison'] as JsonMap)
          : null {
    if (json['source'] != 'ggg-native')
      throw const FormatException('Ожидалось описание предмета от движка');
  }
  ItemInspection.withBuildRevision(ItemInspection source, this.buildRevision)
    : item = source.item,
      slots = source.slots,
      compatible = source.compatible,
      lines = source.lines,
      comparison = source.comparison;

  final int? buildRevision;
  final EquipmentItem item;
  final List<String> slots;
  final List<JsonMap> lines;
  final bool compatible;
  final ItemComparison? comparison;

  String displayText(String text) {
    final clean = cleanPoB(text);
    if (clean.isEmpty || clean != cleanPoB(item.name)) return text;
    return text.replaceFirst(clean, item.displayName);
  }
}
