import 'domain/game_version.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart' show WidgetsBinding;

import 'data/game_pack.dart';
import 'ui/ggg_tree_art.dart';
import 'ui/workshop_cubit.dart';

const _name = 'Проверка установки';
const _notes = 'Проверка сохранения заметок';
const _ring =
    'Item Class: Rings\nRarity: Rare\nTide Loop\nLazuli Ring\n'
    '--------\nItem Level: 80\n--------\n+50 to maximum Life\n';

class OfflineInstallerCheck extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      throw const SocketException.closed();
}

class InstallerCheckProgress {
  InstallerCheckProgress(Directory root, String stage)
    : _output = File.fromUri(
        root.uri.resolve('installer-progress-$stage.jsonl'),
      );

  final File _output;
  final _watch = Stopwatch()..start();

  void record(String step) {
    _output.parent.createSync(recursive: true);
    final entry = jsonEncode({
      'step': step,
      'elapsedMs': _watch.elapsedMilliseconds,
      'timestampMs': DateTime.now().millisecondsSinceEpoch,
    });
    _output.writeAsStringSync('$entry\n', mode: FileMode.append, flush: true);
  }
}

Future<int> checkInstalledBuild(
  WorkshopCubit model,
  Future<void> initialization,
  String stage,
  InstallerCheckProgress progress,
) async {
  final root = model.components.store.root;
  model.modalOpen = () => true;
  final log = model.stream
      .map((state) => state.log.lastOrNull)
      .distinct()
      .listen((message) {
        if (message != null) progress.record(message);
      });
  try {
    final result = await _checkBuild(model, initialization, stage, progress);
    await _writeResult(root, stage, result);
    return 0;
  } catch (error, trace) {
    await _writeResult(root, stage, {'error': '$error', 'trace': '$trace'});
    return 1;
  } finally {
    await log.cancel();
  }
}

Future<Map<String, Object?>> _checkBuild(
  WorkshopCubit model,
  Future<void> initialization,
  String stage,
  InstallerCheckProgress progress,
) async {
  try {
    progress.record('initialize');
    await initialization;
    if (stage == 'link') return await _checkLink(model, progress);
    if (stage == 'cleanup') await _cleanAndRollback(model, progress);
    if (stage == 'save') {
      progress.record('components');
      _require(model.state.error == null && model.ready, model);
      await _saveBuild(model, progress);
    }
    progress.record(stage == 'save' ? 'xml-saved' : 'xml-reopened');
    final sessionId = await _checkInstalledSession(model, progress);
    final report = model.state.report;
    final id = model.state.library.activeId;
    _require(model.state.error == null && model.workspaceConnected, model);
    _require(report != null && id != null, model);
    _require(await model.buildNotes.readNotes(id!) == _notes, model);
    await _checkRestoredTreeArtwork(model, stage, progress);
    return {
      if (sessionId != null) 'engineSession': sessionId,
      'source': report!.raw['source'],
      'id': id,
      'level': report.level,
      'life': report.stats['Life'],
      'dps': report.stats['HitDPS'],
    };
  } finally {
    await model.close();
  }
}

Future<String?> _checkInstalledSession(
  WorkshopCubit model,
  InstallerCheckProgress progress,
) async {
  if (!model.usesPrimaryEngine) return null;
  await model.waitForPrimarySession();
  final snapshot = model.engineSession.state.snapshot;
  _require(
    snapshot?.build != null && model.hasSharedTree && model.state.error == null,
    model,
  );
  progress.record('bundled-engine-session');
  return snapshot!.sessionId;
}

Future<void> _checkRestoredTreeArtwork(
  WorkshopCubit model,
  String stage,
  InstallerCheckProgress progress,
) async {
  if (stage != 'restore' ||
      Platform.environment['POB2_UI_CHECK_TREE_CACHE'] != '1') {
    return;
  }
  progress.record('restore-tree-artwork');
  await model.requestTree();
  _require(model.state.document?.tree?.nodes.isNotEmpty == true, model);
  await WidgetsBinding.instance.endOfFrame;
  progress.record('tree-interactive');
  await model.waitForTreeArtwork();
  final tree = model.state.document?.tree;
  if (tree?.iconError case final error?) throw StateError(error);
  _require(tree?.version == GameVersion.tree, model);
  final art = await GggTreeArt.load(model.state.report!.characterClass);
  _require(art != null, model);
  progress.record('tree-artwork-ready');
}

Future<void> _cleanAndRollback(
  WorkshopCubit model,
  InstallerCheckProgress progress,
) async {
  _checkWitch(model);
  final pack = GamePack(model.components.store.root, GameFile.tree);
  final bundled = pack.packaged;
  _require(
    bundled != null &&
        !await pack.installed.exists() &&
        !await pack.backup.exists(),
    model,
  );
  await pack.install(bundled!);
  await pack.remove();
  _require(await pack.verified() != null, model);
  await pack.restore();
  _require((await pack.verified())?.path == pack.installed.path, model);
  _checkWitch(model);
  progress.record('game-pack-rollback-checked');
}

Future<Map<String, Object?>> _checkLink(
  WorkshopCubit model,
  InstallerCheckProgress progress,
) async {
  final path = Platform.environment['POB2_UI_CHECK_LINK'];
  final previous = model.state.library.activeId;
  _require(path != null && previous != null && model.workspaceConnected, model);
  final count = model.state.library.entries.length;
  progress.record('open-share-link');
  await model.importShareLink(await File(path!).readAsString());
  _checkWitch(model);
  final id = model.state.library.activeId;
  _require(id != null && id != previous, model);
  _require(model.state.library.entries.length == count + 1, model);
  progress.record('share-link-imported');
  return {
    'source': model.state.report!.raw['source'],
    'id': id,
    'dps': model.state.report!.stats['HitDPS'],
  };
}

Future<void> _saveBuild(
  WorkshopCubit model,
  InstallerCheckProgress progress,
) async {
  _require(model.state.library.entries.isEmpty, model);
  progress.record('open-build');
  await _openWitch(model);
  await _checkInstalledSession(model, progress);
  progress.record('calculate-and-save');
  final before = model.state.report?.stats['Life'];
  _require(before is num && before > 0, model);
  final preview = await model.previewEquipmentItem('Ring 1', raw: _ring);
  final edited = await model.equipItem(
    'Ring 1',
    raw: _ring,
    expectedRevision: preview.buildRevision,
  );
  final after = model.state.report?.stats['Life'];
  _require(
    edited.committed && after is num && after == (before as num) + 50,
    model,
  );
  final id = model.state.library.activeId!;
  await model.writeMcpNotes(id, _notes);
  await model.checkpoint();
}

Future<void> _openWitch(WorkshopCubit model) async {
  final environment = Platform.environment;
  if (environment['POB2_UI_CHECK_CODE'] case final path?) {
    await model.importShareCode(await File(path).readAsString());
    _checkWitch(model);
    return;
  }
  if (environment['POB2_UI_CHECK_FIXTURE'] case final path?) {
    await model.importXml(await File(path).readAsString());
    _checkWitch(model);
    return;
  }
  final classes = await model.loadNewBuildClasses();
  final witch = classes.firstWhere((row) => row['name'] == 'Witch');
  await model.createBuild(witch['id'] as int, 90, name: _name);
  final added = await model.addSkillGroup('Морозная сфера', [
    {'id': 'Metadata/Items/Gems/SkillGemFrostbolt', 'level': 10, 'quality': 0},
  ]);
  _require(
    added.committed &&
        ((model.state.report?.stats['HitDPS'] as num? ?? 0) - 65.8).abs() <
            1e-8,
    model,
  );
}

void _checkWitch(WorkshopCubit model) {
  final report = model.state.report;
  _require(report?.raw['source'] == 'ggg-native', model);
  _require(report?.characterClass == 'Witch' && report?.level == 90, model);
  _require(report?.raw['status'] == 'partial', model);
}

void _require(bool condition, WorkshopCubit model) {
  if (condition) return;
  throw StateError(model.state.error ?? model.state.log.join('\n'));
}

Future<void> _writeResult(
  Directory root,
  String stage,
  Map<String, Object?> data,
) =>
    File.fromUri(root.uri.resolve('installer-check-$stage.json'))
        .writeAsString(jsonEncode(data), flush: true);
