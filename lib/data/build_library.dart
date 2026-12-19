import 'dart:convert';
import 'dart:io';
import 'dart:math';

import '../domain/build_card_appearance.dart';
import '../domain/build_report.dart';
import '../domain/library_entry.dart';
import 'atomic_text_file.dart';

String newBuildId() {
  final random = Random.secure();
  return List.generate(
    16,
    (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
}

abstract interface class BuildStorage {
  String newId();
  Future<LibraryState> load();
  Future<LibraryState> save(
    LibraryState state,
    BuildReport report,
    String xml, {
    String? title,
    String? league,
  });
  Future<LibraryState> updateAppearance(
    LibraryState state,
    String id,
    BuildCardAppearance appearance,
  );
  Future<({LibraryState builds, LibraryEntry entry})> renameSaved(
    LibraryState state,
    String id,
    String title,
  );
  Future<LibraryState> remove(LibraryState state, String id);
  Future<String> read(String id);
}

class BuildLibrary implements BuildStorage {
  BuildLibrary(Directory data, {AtomicTextFile? files})
    : root = Directory.fromUri(data.uri.resolve('builds/')),
      files = files ?? AtomicTextFile();
  final Directory root;
  final AtomicTextFile files;
  File get _index => File.fromUri(root.uri.resolve('index.json'));
  String newId() => newBuildId();

  void _validateId(String id) {
    if (!RegExp(r'^[a-f0-9]{32}$').hasMatch(id))
      throw const FormatException('Некорректный идентификатор сборки');
  }

  File _revision(String id) {
    _validateId(id);
    return File.fromUri(root.uri.resolve('revisions/$id.xml'));
  }

  Future<LibraryState> load() async {
    if (!await _index.exists() && !await File('${_index.path}.bak').exists())
      return LibraryState();
    try {
      return _decode(await _index.readAsString());
    } on FileSystemException {
      return _recoverIndex();
    } on FormatException {
      return _recoverIndex();
    } on TypeError {
      return _recoverIndex();
    }
  }

  LibraryState _decode(String text) {
    final json = jsonMap(jsonDecode(text));
    if (json['schema'] != 1 || json['entries'] is! List)
      throw const FormatException('Неизвестный формат библиотеки сборок');
    final entries = (json['entries'] as List).map(_decodeEntry).toList();
    if (entries.map((entry) => entry.id).toSet().length != entries.length)
      throw const FormatException('Неизвестный формат библиотеки сборок');
    return LibraryState(
      entries: entries,
      activeId: json['activeId'] as String?,
      skipSessionRecovery: json['skipSessionRecovery'] == true,
    );
  }

  LibraryEntry _decodeEntry(dynamic value) {
    if (value is! Map<String, dynamic>)
      throw const FormatException('Неизвестный формат библиотеки сборок');
    final entry = LibraryEntry.fromJson(value);
    _validateId(entry.id);
    final revision = entry.revision;
    if (revision == null) {
      throw UnsupportedError(
        'В записи отсутствует ревизия сборки. Формат библиотеки не поддерживается.',
      );
    }
    _validateId(revision);
    return entry;
  }

  Future<LibraryState> _recoverIndex() async {
    final state = _decode(await File('${_index.path}.bak').readAsString());
    await writeIndex(state, backup: false);
    return state;
  }

  Future<Set<String>?> referencedRevisions() async {
    final protected = <String>{};
    for (final file in [_index, File('${_index.path}.bak')]) {
      final type = await FileSystemEntity.type(file.path, followLinks: false);
      if (type == FileSystemEntityType.notFound && file.path != _index.path)
        continue;
      if (type != FileSystemEntityType.file) return null;
      final revisions = await _indexRevisions(file);
      if (revisions == null) return null;
      protected.addAll(revisions);
    }
    return protected;
  }

  Future<Iterable<String>?> _indexRevisions(File file) async {
    try {
      return _decode(await file.readAsString()).entries
          .map((entry) => entry.revision)
          .nonNulls;
    } on FormatException {
      return null;
    } on UnsupportedError {
      return null;
    } on TypeError {
      return null;
    } on FileSystemException {
      return null;
    }
  }

  Future<void> writeIndex(LibraryState state, {bool backup = true}) async {
    await files.write(
      _index,
      jsonEncode({
        'schema': 1,
        'activeId': state.activeId,
        if (state.skipSessionRecovery) 'skipSessionRecovery': true,
        'entries': state.entries.map((entry) => entry.toJson()).toList(),
      }),
      backup: backup,
    );
  }

  Future<LibraryState> save(
    LibraryState state,
    BuildReport report,
    String xml, {
    String? title,
    String? league,
  }) async {
    final active = state.active;
    final id = state.activeId ?? newId();
    final entry = LibraryEntry(
      id: id,
      title: title ?? active?.title ?? report.name,
      characterClass: report.characterClass,
      ascendancy: libraryAscendancy(report.character['ascendancy']),
      level: report.level,
      updated: DateTime.now(),
      revision: newId(),
      league: league ?? active?.league,
      appearance: active?.appearance ?? const BuildCardAppearance(),
    );
    await files.write(_revision(entry.revision!), xml);
    final next = LibraryState(
      activeId: id,
      entries: [entry, ...state.entries.where((item) => item.id != id)],
    );
    await writeIndex(next);
    return next;
  }

  @override
  Future<LibraryState> updateAppearance(
    LibraryState state,
    String id,
    BuildCardAppearance appearance,
  ) async {
    final next = state.withAppearance(id, appearance);
    await writeIndex(next);
    return next;
  }

  @override
  Future<({LibraryState builds, LibraryEntry entry})> renameSaved(
    LibraryState state,
    String id,
    String title,
  ) async {
    final entry = state.requireEntry(id).copyWith(title: title);
    final builds = state.replaceEntry(id, entry);
    await writeIndex(builds);
    return (builds: builds, entry: entry);
  }

  Future<LibraryState> remove(LibraryState state, String id) async {
    final entries = state.entries.where((entry) => entry.id != id).toList();
    if (entries.length == state.entries.length)
      throw const FormatException('Сборка не найдена');
    final removedActive = state.activeId == id;
    final next = LibraryState(
      entries: entries,
      activeId: removedActive ? null : state.activeId,
      skipSessionRecovery: removedActive || state.skipSessionRecovery,
    );
    await writeIndex(next);
    return next;
  }

  Future<String> read(String id) {
    _validateId(id);
    return _readEntry(id);
  }

  Future<String> _readEntry(String id) async {
    final state = await load();
    final entry = state.entries.where((entry) => entry.id == id).firstOrNull;
    if (entry == null) throw const FormatException('Сборка не найдена');
    return _revision(entry.revision!).readAsString();
  }
}
