import 'dart:convert';
import 'dart:io';

import '../domain/build_report.dart';

class EngineLibraryMetadata {
  EngineLibraryMetadata(this.executable, Directory profile)
    : _profile = profile.absolute.path;

  final String executable;
  final String _profile;
  Future<bool>? _capability;
  String? _revision;

  Future<bool> get available => _capability ??= _probe();

  Future<bool> _probe() async {
    try {
      return (await Process.run(executable, ['library', '--help'])).exitCode ==
          0;
    } on ProcessException {
      return false;
    }
  }

  Future<JsonMap> read() async {
    final result = await Process.run(
      executable,
      ['library', 'read', '--profile-dir', _profile],
      stdoutEncoding: utf8,
      stderrEncoding: utf8,
    );
    if (result.exitCode != 0) {
      _revision = null;
      throw FormatException('${result.stderr}'.trim());
    }
    return _accept('${result.stdout}');
  }

  Future<void> write(String settings) async {
    final process = await Process.start(executable, [
      'library',
      'write',
      '--profile-dir',
      _profile,
      if (_revision case final revision?) ...['--revision', revision],
    ]);
    final output = process.stdout.transform(utf8.decoder).join();
    final errors = process.stderr.transform(utf8.decoder).join();
    process.stdin.add(utf8.encode(settings));
    await process.stdin.close();
    if (await process.exitCode != 0) {
      throw StateError((await errors).trim());
    }
    _accept(await output);
  }

  JsonMap _accept(String output) {
    final value = jsonDecode(output);
    if (value case {
      'revision': final String revision,
      'settings': final JsonMap settings,
    }) {
      _revision = revision;
      return settings;
    }
    throw const FormatException('Движок не вернул метаданные библиотеки');
  }
}
