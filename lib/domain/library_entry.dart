import 'build_card_appearance.dart';
import 'build_report.dart';

class LibraryEntry {
  const LibraryEntry({
    required this.id,
    required this.title,
    required this.characterClass,
    required this.level,
    required this.updated,
    this.revision,
    this.league,
    this.ascendancy,
    this.appearance = const BuildCardAppearance(),
  });
  factory LibraryEntry.fromJson(JsonMap json) => LibraryEntry(
    id: json['id'] as String,
    title: json['title'] as String,
    characterClass: json['class'] as String,
    level: json['level'] as int,
    updated: DateTime.parse(json['updated'] as String),
    revision: json['revision'] as String?,
    league: json['league'] as String?,
    ascendancy: libraryAscendancy(json['ascendancy']),
    appearance: BuildCardAppearance.fromJson(jsonMap(json['appearance'])),
  );
  final String id, title, characterClass;
  final int level;
  final DateTime updated;
  final String? revision;
  final String? league;
  final String? ascendancy;
  final BuildCardAppearance appearance;

  LibraryEntry copyWith({
    String? title,
    String? revision,
    BuildCardAppearance? appearance,
  }) => LibraryEntry(
    id: id,
    title: title ?? this.title,
    characterClass: characterClass,
    level: level,
    updated: updated,
    revision: revision ?? this.revision,
    league: league,
    ascendancy: ascendancy,
    appearance: appearance ?? this.appearance,
  );
  JsonMap toJson() => {
    'id': id,
    'title': title,
    'class': characterClass,
    'level': level,
    'updated': updated.toUtc().toIso8601String(),
    if (revision != null) 'revision': revision,
    if (league != null) 'league': league,
    if (ascendancy != null) 'ascendancy': ascendancy,
    if (!appearance.isDefault) 'appearance': appearance.toJson(),
  };
}

String? libraryAscendancy(Object? value) => switch (value) {
  final String name when name.trim().isNotEmpty && name.trim() != 'None' =>
    name.trim(),
  _ => null,
};

class LibraryState {
  LibraryState({
    List<LibraryEntry> entries = const [],
    this.activeId,
    this.skipSessionRecovery = false,
  }) : entries = List.unmodifiable(entries);
  final List<LibraryEntry> entries;
  final String? activeId;
  final bool skipSessionRecovery;
  LibraryEntry? get active =>
      entries.where((entry) => entry.id == activeId).firstOrNull;

  LibraryState withAppearance(String id, BuildCardAppearance appearance) {
    final entry = requireEntry(id);
    return replaceEntry(id, entry.copyWith(appearance: appearance));
  }

  LibraryEntry requireEntry(String id) =>
      entries.where((entry) => entry.id == id).firstOrNull ??
      (throw const FormatException('Сборка не найдена'));

  LibraryState replaceEntry(String id, LibraryEntry replacement) =>
      LibraryState(
        entries: [
          for (final entry in entries)
            if (entry.id == id) replacement else entry,
        ],
        activeId: activeId == id ? replacement.id : activeId,
        skipSessionRecovery: skipSessionRecovery,
      );
}
