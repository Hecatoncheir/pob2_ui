import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as path;
import 'package:xml/xml.dart';

import '../domain/build_card_appearance.dart';
import '../domain/build_report.dart';
import '../domain/library_entry.dart';
import '../domain/tree_progression.dart';
import 'atomic_text_file.dart';
import 'build_library.dart';
import 'engine_library_metadata.dart';
import 'pob_build_document.dart';
import 'pob_engine_bindings.dart';
import 'session_repository.dart';
import 'tree_progression_repository.dart';

typedef PobBuildVersion = ({
  LibraryEntry entry,
  String xml,
  PobBuildDocument document,
});

class PobBuildSaveConflict extends StateError {
  PobBuildSaveConflict(this.copy)
    : super(
        'Сборка изменена в PoB. Правки PoB II сохранены отдельно: ${copy.title}',
      );
  final LibraryEntry copy;
}

class PobBuildLibrary implements BuildStorage, BuildNotesStorage {
  PobBuildLibrary(this._profile, {EngineLibraryMetadata? metadata})
    : _settings = File(path.join(_profile.path, 'pob-builds.json')),
      _recovery = Directory(path.join(_profile.path, 'pob-build-recovery')),
      _legacy = BuildLibrary(_profile),
      _legacySession = SessionRepository(_profile),
      engineBindings = PobEngineBindings(_profile),
      _metadata = metadata;

  final Directory _profile;
  final PobEngineBindings engineBindings;
  final File _settings;
  final EngineLibraryMetadata? _metadata;
  final Directory _recovery;
  final BuildLibrary _legacy;
  final SessionRepository _legacySession;
  final _files = AtomicTextFile();
  Directory? _directory;
  String? _active;
  bool _migrated = false;
  var _appearances = <String, BuildCardAppearance>{};
  var _leagues = <String, String>{};
  String? get directory => _directory?.path;
  final _notes = <String, String>{};
  final _pendingNotes = <String, String>{};
  Future<void> _notesQueue = Future.value();
  Future<void> _writes = Future.value();

  Future<T> _write<T>(Future<T> Function() action) {
    final result = _writes.then((_) => action());
    _writes = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  @override
  String newId() => _legacy.newId();

  @override
  Future<LibraryState> load() => _write(_load);

  Future<LibraryState> _load() async {
    final saved = await _restoreSettings();
    if (saved case {'directory': final String folder}) {
      final root = Directory(folder);
      final builds = await _scan(root, saved['active'] as String?);
      _directory = root;
      _active = builds.activeId;
      return builds;
    }
    return LibraryState(skipSessionRecovery: true);
  }

  Future<JsonMap> _restoreSettings() async {
    final metadata = _metadata;
    final saved = metadata != null && await metadata.available
        ? await metadata.read()
        : jsonMap(jsonDecode(await _files.read(_settings, missing: '{}')));
    _migrated = saved['migrated'] == true;
    _appearances = {
      for (final entry in jsonMap(saved['appearances']).entries)
        entry.key: BuildCardAppearance.fromJson(jsonMap(entry.value)),
    };
    _leagues = {
      for (final entry in jsonMap(saved['leagues']).entries)
        if (entry.value case final String league) entry.key: league,
    };
    return saved;
  }

  Future<LibraryState> configure(String folder) =>
      _write(() => _configure(folder));

  Future<LibraryState> _configure(String folder) async {
    if (_directory == null) {
      try {
        await _restoreSettings();
      } on FormatException {
        // Выбор папки восстанавливает повреждённые настройки библиотеки.
      }
    }
    final selected = Directory(await Directory(folder).resolveSymbolicLinks());
    final sameFolder = path.equals(selected.path, directory ?? '');
    final active = _migrated
        ? (sameFolder ? _active : null)
        : await _migrate(selected);
    final builds = await _scan(selected, active);
    await _writeSettings(selected, builds.activeId);
    if (!sameFolder) _notes.clear();
    _directory = selected;
    _migrated = true;
    _active = builds.activeId;
    return builds;
  }

  Future<LibraryState> scan() async {
    final root = _directory;
    return root == null
        ? LibraryState(skipSessionRecovery: true)
        : _scan(root, _active);
  }

  Future<LibraryState> _scan(Directory root, String? active) async {
    await _checkRoot(root);
    final entries = <LibraryEntry>[];
    await for (final file in root.list(recursive: true, followLinks: false)) {
      if (file is! File || !_isBuild(file.path)) continue;
      if (await _scanEntry(root, file) case final entry?) entries.add(entry);
    }
    entries.sort((first, second) => second.updated.compareTo(first.updated));
    return LibraryState(
      entries: entries,
      activeId: entries.any((entry) => entry.id == active) ? active : null,
      skipSessionRecovery: true,
    );
  }

  Future<LibraryEntry?> _scanEntry(Directory root, File file) async {
    try {
      return (await _readFile(root, file)).entry;
    } on XmlException {
      return null;
    } on FormatException {
      return null;
    } on PathNotFoundException {
      return null;
    }
  }

  bool _isBuild(String file) =>
      path.extension(file).toLowerCase() == '.xml' &&
      path.basename(file) != '~~temp~~.xml';

  Directory get _root =>
      _directory ??
      (throw StateError('Выберите папку сборок Path of Building.'));

  Future<void> _checkRoot(Directory root) async {
    if (!path.equals(root.path, await root.resolveSymbolicLinks()))
      throw FileSystemException('Папка сборок PoB изменилась.', root.path);
  }

  File _buildPath(Directory root, String id) {
    final file = File(path.normalize(path.join(root.path, id)));
    if (!_isBuild(file.path) || !path.isWithin(root.path, file.path)) {
      throw const FormatException('Некорректный путь к сборке PoB.');
    }
    return file;
  }

  Future<File> _file(Directory root, String id) async {
    final file = _buildPath(root, id);
    final parent = await file.parent.resolveSymbolicLinks();
    if (!path.equals(file.parent.path, parent)) {
      throw const FormatException('Некорректный путь к сборке PoB.');
    }
    final type = await FileSystemEntity.type(file.path, followLinks: false);
    if (type != FileSystemEntityType.file) {
      throw StateError('Сборка PoB больше недоступна. Обновите список сборок.');
    }
    return file;
  }

  Future<PobBuildVersion> _readFile(Directory root, File file) async =>
      _version(root, file, await file.readAsString());

  Future<PobBuildVersion> _version(
    Directory root,
    File file,
    String xml,
  ) async {
    final document = PobBuildDocument(xml);
    return (
      xml: xml,
      document: document,
      entry: _entry(root, file, document, await file.lastModified()),
    );
  }

  LibraryEntry _entry(
    Directory root,
    File file,
    PobBuildDocument document,
    DateTime updated,
  ) => LibraryEntry(
    id: path.relative(file.path, from: root.path),
    title: path.basenameWithoutExtension(file.path),
    characterClass: document.characterClass,
    level: document.level,
    updated: updated,
    revision: document.revision,
    league: _leagues[path.canonicalize(file.path)],
    appearance:
        _appearances[path.canonicalize(file.path)] ??
        const BuildCardAppearance(),
  );

  String _appearanceKey(Directory root, String id) =>
      path.canonicalize(path.join(root.path, id));

  Future<PobBuildVersion> open(String id) async {
    final root = _root;
    return _readFile(root, await _file(root, id));
  }

  Stream<FileSystemEvent> watchBuild(String id) async* {
    if (!FileSystemEntity.isWatchSupported) return;
    final file = _buildPath(_root, id);
    yield* file.parent.watch().where((event) => _isBuildEvent(file, event));
  }

  bool _isBuildEvent(File file, FileSystemEvent event) {
    if (path.equals(event.path, file.path)) return true;
    if (path.equals(event.path, file.parent.path)) return true;
    if (event case FileSystemMoveEvent(destination: final destination?)) {
      return path.equals(destination, file.path);
    }
    return false;
  }

  Future<PobBuildVersion?> changed(String id, String? seenXml) async {
    final root = _root;
    try {
      final file = await _file(root, id);
      final xml = await file.readAsString();
      return xml == seenXml ? null : await _version(root, file, xml);
    } on FileSystemException {
      return null;
    } on StateError {
      return null;
    } on FormatException {
      return null;
    } on XmlException {
      return null;
    }
  }

  Future<LibraryEntry?> preserveLocal(PobBuildVersion disk) => _write(() async {
    final file = await _file(_root, disk.entry.id);
    // Снимок наблюдателя мог предшествовать нашей записи, стоявшей в очереди.
    return _preserveLocal(file, await _readFile(_root, file));
  });

  File _recoveryFile(File file) {
    final key = sha256.convert(utf8.encode(path.canonicalize(file.path)));
    return File(path.join(_recovery.path, '$key.xml'));
  }

  Future<LibraryEntry?> _preserveLocal(File file, PobBuildVersion disk) async {
    final saved = _recoveryFile(file);
    if (!await saved.exists()) return null;
    final xml = await saved.readAsString();
    final document = PobBuildDocument(xml);
    if (document.revision == disk.entry.revision &&
        document.notes == disk.document.notes) {
      return null;
    }
    final copy = await _recoveryCopy(disk.entry, xml, document);
    await saved.delete();
    return copy;
  }

  Future<LibraryEntry> _recoveryCopy(
    LibraryEntry source,
    String xml,
    PobBuildDocument document,
  ) async {
    final root = _root;
    await _checkRoot(root);
    final file = await _create(
      root,
      _stem('${source.title} · правки PoB II'),
      xml,
    );
    return _entry(root, file, document, DateTime.now());
  }

  @override
  Future<String> read(String id) async => (await open(id)).xml;

  String? idForPath(String filePath) {
    final root = _directory;
    final absolute = path.normalize(path.absolute(filePath));
    if (root == null ||
        !path.isWithin(root.path, absolute) ||
        !_isBuild(absolute)) {
      return null;
    }
    return path.relative(absolute, from: root.path);
  }

  Future<void> checkExport(File file) async {
    final parent = await file.parent.resolveSymbolicLinks();
    final target = path.join(parent, path.basename(file.path));
    if (idForPath(target) != null && await _occupied(file)) {
      throw StateError(
        'Эта сборка уже есть в библиотеке PoB. Выберите другое имя для копии.',
      );
    }
  }

  Future<String> withCurrentNotes(String id, String xml) async {
    try {
      final disk = PobBuildDocument(await read(id));
      final working = PobBuildDocument(xml);
      return disk.notes == working.notes ? xml : working.withNotes(disk.notes);
    } on FileSystemException {
      return xml;
    } on StateError {
      return xml;
    }
  }

  Future<void> activate(String? id) => _write(() => _activate(id));

  Future<void> _activate(String? id, {bool saveMetadata = false}) async {
    if (_active == id && !saveMetadata) return;
    _active = id;
    try {
      await _writeSettings(_root, id);
    } on FileSystemException {
      // Выбор последней сборки не влияет на уже сохранённый XML.
    }
  }

  Future<void> _writeSettings(
    Directory root,
    String? active, {
    Map<String, BuildCardAppearance>? appearances,
  }) async {
    final settings = jsonEncode({
      'directory': root.path,
      'active': active,
      'migrated': true,
      'appearances': appearances ?? _appearances,
      if (_leagues.isNotEmpty) 'leagues': _leagues,
    });
    final metadata = _metadata;
    if (metadata != null && await metadata.available) {
      await metadata.write(settings);
      return;
    }
    await _files.write(_settings, settings, backup: true);
  }

  @override
  Future<LibraryState> updateAppearance(
    LibraryState state,
    String id,
    BuildCardAppearance appearance,
  ) {
    final root = _root;
    return _write(() async {
      if (!path.equals(root.path, _root.path)) {
        throw StateError('Папка сборок PoB изменилась.');
      }
      final next = state.withAppearance(id, appearance);
      await _checkRoot(root);
      await _file(root, id);
      final key = _appearanceKey(root, id);
      final appearances = Map.of(_appearances);
      if (appearance.isDefault) {
        appearances.remove(key);
      } else {
        appearances[key] = appearance;
      }
      await _writeSettings(root, _active, appearances: appearances);
      _appearances = appearances;
      return next;
    });
  }

  Future<String> prepareRename(String id, String title) async {
    final source = _buildPath(_root, id);
    final stem = _stem(title);
    final target = _renameTarget(source, stem);
    if (source.path != target.path &&
        await _occupied(target) &&
        !await _sameBuild(source, target)) {
      throw StateError('Сборка с таким именем уже существует.');
    }
    return stem;
  }

  @override
  Future<({LibraryState builds, LibraryEntry entry})> renameSaved(
    LibraryState state,
    String id,
    String title,
  ) {
    final root = _root;
    return _write(() async {
      if (!path.equals(root.path, _root.path)) {
        throw StateError('Папка сборок PoB изменилась.');
      }
      state.requireEntry(id);
      final file = await _file(root, id);
      final saved = await _readFile(root, file);
      final stem = _stem(title);
      if (stem == saved.entry.title) {
        return (
          builds: state.replaceEntry(id, saved.entry),
          entry: saved.entry,
        );
      }
      final renamed = await _rename(
        file,
        saved.xml,
        stem,
        saved.xml,
        _savedProgressionKey(root, saved),
      );
      final nextId = path.relative(renamed.path, from: root.path);
      await _moveBuildMetadata(root, id, nextId, pendingTitle: stem);
      final entry = _entry(
        root,
        renamed,
        saved.document,
        await renamed.lastModified(),
      );
      final builds = state.replaceEntry(id, entry);
      await _activate(builds.activeId, saveMetadata: true);
      return (builds: builds, entry: entry);
    });
  }

  TreeProgressionKey? _savedProgressionKey(
    Directory root,
    PobBuildVersion saved,
  ) {
    final version = saved.document.treeVersion;
    if (version == null ||
        version.isEmpty ||
        saved.entry.characterClass.isEmpty) {
      return null;
    }
    return (
      folder: root.path,
      build: saved.entry.id,
      version: version,
      characterClass: saved.entry.characterClass,
    );
  }

  @override
  Future<LibraryState> save(
    LibraryState state,
    BuildReport report,
    String xml, {
    String? title,
    String? league,
    TreeProgressionKey? progressionSource,
    String? expectedXml,
  }) => _write(
    () => _save(
      state,
      report,
      xml,
      title,
      league,
      progressionSource,
      expectedXml,
    ),
  );

  Future<LibraryState> _save(
    LibraryState state,
    BuildReport report,
    String xml,
    String? title,
    String? league,
    TreeProgressionKey? progressionSource,
    String? expectedXml,
  ) async {
    final root = _root;
    await _checkRoot(root);
    final document = PobBuildDocument(xml);
    final previous = state.active;
    final file = previous == null
        ? await _create(
            root,
            _stem(title ?? report.name),
            xml,
            progressionSource: progressionSource,
          )
        : await _saveExisting(
            root,
            previous,
            document,
            xml,
            title,
            progressionSource,
            expectedXml,
          );
    final id = path.relative(file.path, from: root.path);
    final renamed = previous != null && previous.id != id;
    if (renamed) await _moveBuildMetadata(root, previous.id, id);
    if (league != null) _leagues[_appearanceKey(root, id)] = league;
    await _activate(id, saveMetadata: renamed || league != null);
    final entry = _entry(root, file, document, DateTime.now());
    return LibraryState(
      entries: [
        entry,
        ...state.entries.where(
          (item) => item.id != previous?.id && item.id != entry.id,
        ),
      ],
      activeId: entry.id,
      skipSessionRecovery: true,
    );
  }

  Future<void> _moveBuildMetadata(
    Directory root,
    String from,
    String to, {
    String? pendingTitle,
  }) async {
    await engineBindings.move(
      (folder: root.path, id: from),
      (folder: root.path, id: to),
      pendingTitle: pendingTitle,
    );
    _moveMetadata(root, from, to);
    _notes.remove(from);
    _notes.remove(to);
  }

  void _moveMetadata(Directory root, String previous, String current) {
    final oldKey = _appearanceKey(root, previous);
    final newKey = _appearanceKey(root, current);
    if (oldKey == newKey) return;
    final appearance = _appearances.remove(oldKey);
    _appearances.remove(newKey);
    if (appearance != null) _appearances[newKey] = appearance;
    final league = _leagues.remove(oldKey);
    _leagues.remove(newKey);
    if (league != null) _leagues[newKey] = league;
  }

  Future<File> _saveExisting(
    Directory root,
    LibraryEntry previous,
    PobBuildDocument document,
    String xml,
    String? title,
    TreeProgressionKey? progressionSource,
    String? expectedXml,
  ) async {
    final file = _buildPath(root, previous.id);
    final current = await changed(previous.id, null);
    if (current == null || current.entry.revision != previous.revision) {
      await _preserveAttempt(file, previous, xml, document);
      throw _conflict();
    }
    if (expectedXml != null && current.xml != expectedXml) throw _conflict();
    final updated = _mergeSavedNotes(current, document, xml, expectedXml);
    if (title != null && title != previous.title) {
      return _rename(
        file,
        current.xml,
        _stem(title),
        updated,
        progressionSource,
      );
    }
    if (expectedXml == null
        ? current.entry.revision != document.revision
        : current.xml != updated) {
      await _saveLocal(file, current, updated);
    }
    return file;
  }

  String _mergeSavedNotes(
    PobBuildVersion current,
    PobBuildDocument document,
    String xml,
    String? expectedXml,
  ) => expectedXml != null || current.document.notes == document.notes
      ? xml
      : document.withNotes(current.document.notes);

  Future<void> _preserveAttempt(
    File file,
    LibraryEntry previous,
    String xml,
    PobBuildDocument document,
  ) async {
    if (document.revision == previous.revision) return;
    final saved = _recoveryFile(file);
    final notes = await saved.exists()
        ? PobBuildDocument(await saved.readAsString()).notes
        : document.notes;
    final contents = notes == document.notes ? xml : document.withNotes(notes);
    throw PobBuildSaveConflict(
      await _recoveryCopy(previous, contents, document),
    );
  }

  Future<void> _saveLocal(File file, PobBuildVersion before, String xml) async {
    await _preserveLocal(file, before);
    // PoB может заменить общий XML сразу после нашей записи.
    await _files.write(_recoveryFile(file), xml);
    await _replace(file, before.xml, xml);
  }

  Future<File> _rename(
    File source,
    String before,
    String stem,
    String xml,
    TreeProgressionKey? progressionSource,
  ) async {
    final renamed = _renameTarget(source, stem);
    if (source.path == renamed.path) {
      await _replace(source, before, xml);
      return source;
    }
    if (await _occupied(renamed) && await _sameBuild(source, renamed)) {
      return _renameCase(source, renamed, before, xml, progressionSource);
    }
    await _writeNew(renamed, xml);
    var retired = false;
    try {
      return await _transferProgression(
        progressionSource,
        renamed,
        () async {
          await _retire(source, before);
          retired = true;
          return renamed;
        },
        restoreSource: () async {
          await _writeNew(source, before);
          retired = false;
        },
      );
    } catch (_) {
      if (!retired && await renamed.readAsString() == xml) {
        await renamed.delete();
      }
      rethrow;
    }
  }

  File _renameTarget(File source, String stem) =>
      File(path.join(source.parent.path, '$stem.xml'));

  Future<bool> _sameBuild(File source, File target) async =>
      path.basename(source.path).toLowerCase() ==
          path.basename(target.path).toLowerCase() &&
      await FileSystemEntity.identical(source.path, target.path);

  Future<File> _renameCase(
    File source,
    File renamed,
    String before,
    String xml,
    TreeProgressionKey? progressionSource,
  ) {
    Future<void> restoreSource() => _writeNew(source, before);

    return _transferProgression(
      progressionSource,
      renamed,
      () async {
        await _retire(source, before);
        try {
          await _writeNew(renamed, xml);
        } catch (_) {
          await restoreSource();
          rethrow;
        }
        return renamed;
      },
      restoreSource: () async {
        await _check(renamed, xml);
        await renamed.delete();
        await restoreSource();
      },
    );
  }

  Future<File> _create(
    Directory root,
    String stem,
    String xml, {
    TreeProgressionKey? progressionSource,
  }) async {
    var number = 1;
    var file = File(path.join(root.path, '$stem.xml'));
    while (await _occupied(file)) {
      number++;
      file = File(path.join(root.path, '$stem ($number).xml'));
    }
    return _transferProgression(progressionSource, file, () async {
      await _writeNew(file, xml);
      return file;
    });
  }

  Future<File> _transferProgression(
    TreeProgressionKey? source,
    File target,
    Future<File> Function() commit, {
    Future<void> Function()? restoreSource,
  }) {
    if (source == null) return commit();
    final destination = (
      folder: _root.path,
      build: path.relative(target.path, from: _root.path),
      version: source.version,
      characterClass: source.characterClass,
    );
    return TreeProgressionRepository(_profile, source).transferTo(
      TreeProgressionRepository(_profile, destination),
      commit,
      restoreSource: restoreSource,
    );
  }

  Future<bool> _occupied(File file) async =>
      await FileSystemEntity.type(file.path, followLinks: false) !=
      FileSystemEntityType.notFound;

  Future<void> _writeNew(File file, String xml) async {
    if (await _occupied(file))
      throw StateError('Сборка с таким именем уже существует.');
    await file.create(exclusive: true);
    try {
      await _files.writeChecked(
        file,
        xml,
        beforeReplace: () => _check(file, ''),
      );
    } catch (_) {
      await _clearReservation(file);
      rethrow;
    }
  }

  Future<void> _clearReservation(File file) async {
    if (await FileSystemEntity.type(file.path, followLinks: false) ==
            FileSystemEntityType.file &&
        await file.length() == 0) {
      await file.delete();
    }
  }

  Future<void> _replace(File file, String before, String xml) async {
    await _files.write(File('${file.path}.bak'), before);
    await _files.writeChecked(
      file,
      xml,
      beforeReplace: () => _check(file, before),
    );
  }

  Future<void> _check(File file, String before) async {
    if (await FileSystemEntity.type(file.path, followLinks: false) !=
        FileSystemEntityType.file) {
      throw _conflict();
    }
    if (await file.readAsString() != before) throw _conflict();
  }

  StateError _conflict() =>
      StateError('Сборка изменилась на диске. Дождитесь обновления из PoB.');

  Future<void> _retire(File file, String before) async {
    await _check(file, before);
    await file.rename('${file.path}.pob2-${newId()}.bak');
  }

  @override
  Future<LibraryState> remove(LibraryState state, String id) =>
      _write(() => _remove(state, id));

  Future<LibraryState> _remove(LibraryState state, String id) async {
    final expected = state.entries.firstWhere((entry) => entry.id == id);
    final file = await _file(_root, id);
    final current = await _readFile(_root, file);
    if (expected.revision != current.entry.revision) throw _conflict();
    await _retire(file, current.xml);
    await engineBindings.forget((folder: _root.path, id: id));
    final key = _appearanceKey(_root, id);
    final appearance = _appearances.remove(key);
    final league = _leagues.remove(key);
    await _activate(
      state.activeId == id ? null : _active,
      saveMetadata: appearance != null || league != null,
    );
    return LibraryState(
      entries: state.entries.where((entry) => entry.id != id).toList(),
      activeId: _active,
      skipSessionRecovery: true,
    );
  }

  String _stem(String name) {
    final value = name
        .replaceAll(RegExp(r'[<>:"/\\|?*\x00-\x1f]'), '_')
        .trim()
        .replaceFirst(RegExp(r'[ .]+$'), '');
    if (value.isEmpty) return 'PoB II';
    if (RegExp(
      r'^(con|prn|aux|nul|com[1-9]|lpt[1-9])(\.|$)',
      caseSensitive: false,
    ).hasMatch(value)) {
      return '_$value';
    }
    return value;
  }

  Future<String?> _migrate(Directory root) async {
    final old = await _legacy.load();
    String? active;
    for (final entry in old.entries) {
      final id = await _migrateEntry(root, entry);
      final key = _appearanceKey(root, id);
      if (!entry.appearance.isDefault) {
        _appearances[key] = entry.appearance;
      }
      if (entry.league case final league?) _leagues[key] = league;
      if (entry.id == old.activeId) active = id;
    }
    if (old.entries.isEmpty &&
        !old.skipSessionRecovery &&
        await _legacySession.exists()) {
      final xml = await _legacySession.read();
      PobBuildDocument(xml);
      active = await _migrateFile(
        root,
        'Восстановленная сборка',
        'session',
        xml,
      );
    }
    return active;
  }

  Future<String> _migrateEntry(Directory root, LibraryEntry entry) async {
    final xml = await _legacy.read(entry.id);
    final document = PobBuildDocument(xml);
    final notes = await _legacySession.readNotes(entry.id);
    final merged = [
      document.notes,
      notes,
    ].where((text) => text.isNotEmpty).join('\n\n');
    final contents = notes.isEmpty || notes == document.notes
        ? xml
        : document.withNotes(merged);
    return _migrateFile(root, _stem(entry.title), entry.id, contents);
  }

  Future<String> _migrateFile(
    Directory root,
    String stem,
    String id,
    String xml,
  ) async {
    var destination = File(path.join(root.path, '$stem.xml'));
    if (await _occupied(destination) && !await _hasContents(destination, xml)) {
      destination = File(path.join(root.path, '$stem (PoB II $id).xml'));
    }
    if (!await _hasContents(destination, xml))
      await _writeNew(destination, xml);
    return path.relative(destination.path, from: root.path);
  }

  Future<bool> _hasContents(File file, String xml) async =>
      await FileSystemEntity.type(file.path, followLinks: false) ==
          FileSystemEntityType.file &&
      await file.readAsString() == xml;

  @override
  Future<String> readNotes(String id) async {
    final document = PobBuildDocument(await read(id));
    return _notes[id] = document.notes;
  }

  @override
  Future<void> saveNotes(String id, String text) {
    _pendingNotes[id] = text;
    return flushText();
  }

  Future<void> discardNotes(String id) async {
    await _notesQueue.catchError((Object _) {});
    _pendingNotes.remove(id);
    _notes.remove(id);
    _notesQueue = Future.value();
  }

  @override
  Future<void> flushText() {
    if (_pendingNotes.isEmpty) return _notesQueue;
    _notesQueue = _notesQueue
        .catchError((Object _) {})
        .then((_) => _write(_savePendingNotes));
    return _notesQueue;
  }

  Future<void> _savePendingNotes() async {
    while (_pendingNotes.isNotEmpty) {
      final pending = _pendingNotes.entries.first;
      await _saveNote(pending.key, pending.value);
      if (_pendingNotes[pending.key] == pending.value)
        _pendingNotes.remove(pending.key);
    }
  }

  Future<void> _saveNote(String id, String text) async {
    final file = await _file(_root, id);
    final current = await _readFile(_root, file);
    final document = current.document;
    if (document.notes != _notes[id]) throw _conflict();
    if (document.notes != text) {
      await _saveLocal(
        file,
        current,
        PobBuildDocument(current.xml).withNotes(text),
      );
    }
    _notes[id] = text;
  }
}
