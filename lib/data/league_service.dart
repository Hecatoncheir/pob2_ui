import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

import '../domain/game_version.dart';
import 'client_catalog.dart';

typedef LeagueJson = Map<String, dynamic>;
typedef LeagueBuild = ({String name, Future<String> Function() read});

class LeagueService {
  const LeagueService(this.executable, this.profile);
  final String executable;
  final Directory profile;

  Directory get archive =>
      Directory.fromUri(profile.uri.resolve('league-snapshots/'));

  // Один снимок на редакцию данных. Пользовательские сборки здесь не читаются.
  Future<void> remember() async {
    final version = await run(['version']);
    final revision = version['revision'];
    final rules = version['rules'];
    final valid = RegExp(r'^[0-9a-f]{64}$');
    if (revision is! String ||
        !valid.hasMatch(revision) ||
        rules is! String ||
        !valid.hasMatch(rules)) {
      throw const FormatException('Неизвестная редакция данных или правил.');
    }
    final hash = sha256.convert(utf8.encode('$revision:$rules'));
    await archive.create(recursive: true);
    final file = File.fromUri(
      archive.uri.resolve(
        'ggg-${GameVersion.tree}-${GameVersion.client}-$hash.json',
      ),
    );
    if (await file.exists()) return;
    await run(['snapshot', '--out', file.path]);
  }

  Future<void> rememberAtStartup() async {
    try {
      await remember();
    } on Exception {
      // Не прерываем запуск. При открытии диалога повторим с выводом причины.
    }
  }

  Future<LeagueJson> run(List<String> args, {LeagueBuild? build}) async {
    final catalog = await ClientCatalog(profile).resolveCatalog();
    final xml = await build?.read();
    final process = await Process.start(
      executable,
      [
        'league',
        ...args,
        if (xml != null) ...['--file', '-'],
      ],
      environment: {if (catalog != null) 'POB2_GAME_DATA': catalog.path},
    );
    try {
      final values = await Future.wait<Object?>([
        process.exitCode,
        process.stdout.transform(utf8.decoder).join(),
        process.stderr.transform(utf8.decoder).join(),
        _send(process.stdin, xml),
      ]).timeout(const Duration(seconds: 45));
      if (values[0] != 0) {
        final error = (values[2] as String).trim();
        if (error.contains('неизвестная команда')) {
          throw const FormatException(
            'Обновите комплект движка для смены лиги.',
          );
        }
        throw FormatException(error);
      }
      final data = jsonDecode(values[1] as String) as LeagueJson;
      final version = data['to'] ?? data;
      if (version is! LeagueJson ||
          version['tree'] != GameVersion.tree ||
          version['client'] != GameVersion.client ||
          version['league'] != GameVersion.league) {
        throw const FormatException(
          'Обновите мастерскую и движок до одного выпуска.',
        );
      }
      return data;
    } finally {
      process.kill();
    }
  }

  Future<void> _send(IOSink input, String? xml) async {
    if (xml != null) input.add(utf8.encode(xml));
    await input.close();
  }
}
