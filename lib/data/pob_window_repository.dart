import 'dart:convert';
import 'dart:io';

import '../domain/build_report.dart';
import '../domain/component.dart';
import '../domain/pob_character.dart';
import 'bundled_engine.dart';
import 'process_service.dart';

typedef PobBuildFolders = ({List<String> paths, String? suggested});

class PobWindowRepository {
  PobWindowRepository({String? engineExecutable})
    : engineExecutable = engineExecutable ?? defaultEngineExecutable();

  final String engineExecutable;
  final _launched = <String, JsonMap>{};
  bool _windowBusy = false;

  bool get supported => Platform.isWindows || Platform.isLinux;
  bool get canRestart => Platform.isWindows || _launched.isNotEmpty;

  Future<List<String>> findInstallations(Installation pob) async {
    final result = await _discover();
    return List.unmodifiable((result['paths'] as List).cast<String>());
  }

  Future<PobBuildFolders> discoverBuildFolders() async {
    final result = _decode(await _native('build-locations'));
    return (
      paths: List<String>.unmodifiable(result['paths'] as List),
      suggested: result['default'] as String?,
    );
  }

  Future<JsonMap> _discover() => _native('discover').then(_decode);

  Future<String> _launchDirectory(Installations components) async {
    final result = await _discover();
    if (result['preferred'] case final String preferred) return preferred;
    final paths = (result['paths'] as List).cast<String>();
    if (paths.length == 1) return paths.single;
    final pob = components[Component.pob];
    if (Platform.isWindows && paths.isEmpty && pob != null)
      return pob.directory;
    throw StateError('Выберите установку в разделе «Настроить мост PoB».');
  }

  Future<void> installBridge(Installation pob, String directory) async {
    await _native('install', directory: directory);
  }

  Future<void> restartAndCheckBridge(Installation pob, String directory) =>
      _windowOperation(() => _changeWindow(directory, restart: true));

  Future<void> _changeWindow(String directory, {required bool restart}) async {
    final key = await _windowKey(directory);
    final result = _decode(
      await _native(
        restart ? 'restart' : 'start',
        directory: directory,
        arguments: [
          if ((restart ? _launched[key] : null) case final JsonMap window) ...[
            '--window',
            jsonEncode(window),
          ],
        ],
      ),
    );
    if (result['window'] case final JsonMap window) _launched[key] = window;
    if (result['error'] case final JsonMap error) {
      throw StateError(jsonEncode(error));
    }
  }

  Future<String> _windowKey(String directory) async {
    final path = await Directory(directory).resolveSymbolicLinks();
    return Platform.isWindows ? path.toLowerCase() : path;
  }

  Future<void> closeLaunchedWindows() => _windowOperation(() async {
    for (final entry in _launched.entries.toList()) {
      await _native('close', arguments: ['--window', jsonEncode(entry.value)]);
      _launched.remove(entry.key);
    }
  });

  Future<T> _windowOperation<T>(Future<T> Function() action) async {
    if (_windowBusy) throw StateError('Дождитесь завершения текущей операции');
    _windowBusy = true;
    try {
      return await action();
    } finally {
      _windowBusy = false;
    }
  }

  Future<String?> checkBridge(Installation pob, String directory) async {
    await _native('check', directory: directory);
    final status = _decode(
      await _native('build-directory', directory: directory),
    );
    return status['directory'] as String?;
  }

  Future<String> readXml(Installations components) async =>
      switch (await _windowTool(components, 'pob_export_xml')) {
        {'xml': final String xml} when xml.trim().isNotEmpty => xml,
        _ => throw const FormatException('Lua не вернул XML сборки'),
      };

  Future<List<PobCharacter>> listCharacters(Installations components) async {
    final response = await _windowTool(components, 'pob_list_characters');
    if (response case {'characters': final List<Object?> characters}) {
      return List.unmodifiable(
        characters.map(readPobCharacter).toList()..sort(
          (first, second) =>
              first.name.toLowerCase().compareTo(second.name.toLowerCase()),
        ),
      );
    }
    throw const FormatException('PoB вернул неверный список персонажей.');
  }

  Future<JsonMap> readCharacter(Installations components, String name) async {
    final response = await _windowTool(components, 'pob_get_character', {
      'name': name,
    });
    return switch (response) {
      {'character': final JsonMap character} => character,
      _ => throw const FormatException('PoB вернул неверные данные персонажа.'),
    };
  }

  Future<String> buildDirectory(Installations components) async {
    final response = await _windowTool(components, 'pob_get_build_directory');
    return switch (response) {
      {'directory': final String directory} when directory.isNotEmpty =>
        directory,
      _ => throw const FormatException('PoB не сообщил путь к папке сборок.'),
    };
  }

  Future<JsonMap> _windowTool(
    Installations components,
    String tool, [
    JsonMap arguments = const {},
  ]) => _windowOperation(() async {
    try {
      return await _readNativeWindow(tool, arguments);
    } on StateError catch (error) {
      if (!_bridgeUnavailable(error) || !supported) rethrow;
    }
    final directory = await _launchDirectory(components);
    await _changeWindow(directory, restart: false);
    return _readNativeWindow(tool, arguments, directory: directory);
  });

  Future<JsonMap> _readNativeWindow(
    String tool,
    JsonMap arguments, {
    String? directory,
  }) {
    final command = switch (tool) {
      'pob_export_xml' => 'export',
      'pob_get_build_directory' => 'build-directory',
      'pob_list_characters' => 'characters',
      'pob_get_character' => 'character',
      _ => throw ArgumentError.value(tool),
    };
    return _native(
      command,
      directory: directory,
      arguments: [
        if (arguments['name'] case final String name) ...['--name', name],
      ],
    ).then(_decode);
  }

  JsonMap _decode(String value) => jsonDecode(value) as JsonMap;

  Future<String> _native(
    String command, {
    String? directory,
    List<String> arguments = const [],
  }) async {
    try {
      return await ProcessService().run(engineExecutable, [
        'pob-window',
        if (directory != null) ...['--pob-dir', directory],
        ...arguments,
        command,
      ], timeout: const Duration(seconds: 120));
    } on ProcessException catch (error) {
      final match = RegExp(
        r'^([A-Z][A-Z_]+): (.*)',
        multiLine: true,
      ).firstMatch(error.message);
      throw StateError(
        jsonEncode({
          'code': match?.group(1) ?? 'BRIDGE_ERROR',
          'message': match?.group(2) ?? error.message.trim(),
        }),
      );
    }
  }

  bool _bridgeUnavailable(StateError error) {
    try {
      return switch (jsonDecode(error.message.toString())) {
        {
          'code':
              'BRIDGE_NOT_RUNNING' ||
              'BRIDGE_RESTART_REQUIRED' ||
              'ENGINE_STOPPED',
        } =>
          true,
        _ => false,
      };
    } on FormatException {
      return false;
    }
  }
}
