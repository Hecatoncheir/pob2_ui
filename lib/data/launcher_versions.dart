import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../domain/app_release.dart';

// Список установок может содержать кандидатов и каталоги прежней линии.
final _installedVersion = RegExp(
  r'^[234567]\.(0|[1-9]\d*)\.(0|[1-9]\d*)(?:-(dev|rc)\.([1-9]\d*))?$',
);

bool isInstalledVersion(String value) {
  final match = _installedVersion.firstMatch(value);
  if (match == null) return false;
  return [
    match[1]!,
    match[2]!,
    match[4] ?? '0',
  ].every((part) => int.tryParse(part) != null);
}

int _compareVersions(String a, String b) {
  final left = _installedVersion.firstMatch(a)!;
  final right = _installedVersion.firstMatch(b)!;
  final base = AppVersion.parse(a.split('-').first)
      .compareTo(AppVersion.parse(b.split('-').first));
  if (base != 0) return base;
  const order = {'dev': 0, 'rc': 1, null: 2};
  final stage = order[left[3]]!.compareTo(order[right[3]]!);
  if (stage != 0) return stage;
  return int.parse(left[4] ?? '0').compareTo(int.parse(right[4] ?? '0'));
}

class LauncherVersions {
  LauncherVersions(this.root);
  final Directory root;

  File executable(String version) => File(
    p.join(
      root.path,
      'versions',
      version,
      Platform.isWindows ? 'pob2_ui.exe' : 'pob2_ui',
    ),
  );

  Future<List<String>> candidates({String? active, String? pending}) async {
    final rejected = await _readRejected();
    final versions = {...await _installed(), ?active, ?pending}
        .where(isInstalledVersion)
        .where((v) => !rejected.contains(v) || v == active || v == pending)
        .toList();
    versions.sort((a, b) => _compareVersions(b, a));
    return versions;
  }

  Future<List<String>> _installed() async {
    final directory = Directory(p.join(root.path, 'versions'));
    if (!await directory.exists()) return [];
    final versions = <String>[];
    await for (final entry in directory.list(followLinks: false)) {
      if (entry is! Directory) continue;
      final name = p.basename(entry.path);
      if (!isInstalledVersion(name)) continue;
      if (await executable(name).exists()) versions.add(name);
    }
    return versions;
  }

  Future<void> reject(String version) async {
    final rejected = await _readRejected();
    rejected.add(version);
    await _writeRejected(rejected);
  }

  Future<void> allow(String version) async {
    final rejected = await _readRejected();
    if (rejected.remove(version)) await _writeRejected(rejected);
  }

  Future<Set<String>> _readRejected() async {
    final file = File(p.join(root.path, 'rejected-versions.json'));
    if (!await file.exists()) return {};
    try {
      if (jsonDecode(await file.readAsString()) case {
        'schema': 1,
        'versions': final List<dynamic> values,
      }) {
        return values.whereType<String>().where(isInstalledVersion).toSet();
      }
    } on FormatException {
      return {};
    }
    return {};
  }

  Future<void> _writeRejected(Set<String> versions) async {
    final file = File(p.join(root.path, 'rejected-versions.json.tmp'));
    await file.writeAsString(
      jsonEncode({'schema': 1, 'versions': versions.toList()..sort()}),
      flush: true,
    );
    await file.rename(p.join(root.path, 'rejected-versions.json'));
  }
}
