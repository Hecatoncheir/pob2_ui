import '../data/market_repository.dart';
import '../domain/game_version.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:grpc/grpc.dart';

import 'dart:async';
import 'dart:io';
import 'dart:math' show Rectangle;
import 'dart:typed_data';

import '../data/component_source.dart';
import '../data/engine_session_client.dart';
import '../data/equipment_repository.dart';
import '../data/trade_leagues.dart';
import '../data/trade_search_repository.dart';
import '../data/workbench_client.dart';
import '../data/mcp_editor_gateway.dart';
import '../data/mcp_error_message.dart';
import '../data/pob_window_repository.dart';
import '../data/pob_build_document.dart';
import '../data/pob_share_code.dart';
import '../data/pob_share_links.dart';
import '../data/profile_cleanup.dart';
import '../data/progression_comparison_session.dart';
import '../data/pob_build_library.dart';
import '../data/pob_engine_bindings.dart';
import '../data/pob_build_locations.dart';
import '../data/session_repository.dart';
import '../data/build_library.dart';
import '../data/tree_icon_repository.dart';
import '../data/tree_progression_exchange.dart';
import '../data/tree_progression_repository.dart';
import '../data/tree_path_comparison.dart' as paths;
import '../domain/build_report.dart';
import '../domain/equipment_item.dart';
import '../domain/tree_geometry.dart';
import '../domain/tree_progression.dart';
import '../domain/tree_path_comparison.dart';
import '../domain/original_tree_scene.dart';
import '../domain/node_power.dart';
import '../domain/node_preview.dart';
import '../domain/build_card_appearance.dart';
import '../domain/library_entry.dart';
import '../domain/component.dart';
import 'tree_progression_bloc.dart';
import 'workshop_state.dart';
import 'mcp_editor_cubit.dart';
import '../domain/tree_allocation_mode.dart';
import '../data/xml_file_service.dart';
import '../data/game_catalog_repository.dart';
import '../data/saved_build_comparison.dart';
import '../domain/build_comparison.dart';
import '../domain/build_edit_result.dart';
import '../domain/engine_session.dart';
import '../domain/skill_gem.dart';
import '../domain/party_effect.dart';
import 'engine_session_cubit.dart';

part 'workshop_skill_supports.dart';

typedef _BuildSnapshot = ({String xml, String title});
typedef _EngineBuildVersion = ({
  String sessionId,
  int inputRevision,
  String title,
});
typedef _ComponentValidation = Future<void> Function(Installations);
typedef _PrimarySnapshot = ({EngineSnapshot snapshot, bool keepDisk});
typedef _PrimaryXmlRead = ({
  BuildReport report,
  TreeGeometry? tree,
  TreeProgressionTransfer? progression,
});
typedef _EngineXmlBinding = ({
  int inputRevision,
  String libraryRevision,
  String? fileXml,
});
typedef _SharedEditSource = ({
  EngineSnapshot snapshot,
  _EngineXmlBinding binding,
  int epoch,
});
typedef _TreeArtworkRequest = ({
  TreeGeometry tree,
  EngineSnapshot? snapshot,
  bool needsScene,
});
typedef _ApplyTreeRequest = ({
  BuildReport report,
  EngineSnapshot snapshot,
  int epoch,
});
typedef WorkshopTreeOffer = ({
  EngineTreeOffer offer,
  int inputRevision,
  int bindingEpoch,
});

typedef WorkshopJewelOffer = ({
  EngineJewelOffer offer,
  int inputRevision,
  int bindingEpoch,
});
typedef ProgressionSourceRevision = ({int epoch, EngineSnapshot? snapshot});
typedef PartyEditor = ({
  Map<PartyEffect, String> effects,
  Future<BuildEditResult> Function(Map<PartyEffect, String>) apply,
});

const _missingEngineXml = 'В общей сессии нет XML сборки';
const _staleTree = 'Выполните предпросмотр для текущей ревизии';
const _staleTreeGeometry =
    'Сборка или подключение изменились. Обновите сборку, чтобы загрузить дерево.';
const _staleBuild =
    'Сборка изменилась. Дождитесь новой ревизии и повторите действие';
const _staleCondition = 'Сборка изменилась. Откройте условие заново.';
const _staleProgression = 'Сборка изменилась. Откройте этап снова.';
const _divergedBuild =
    'Файл сборки изменился. Проверьте версии перед переподключением.';

class WorkshopCubit extends Cubit<WorkshopState> {
  WorkshopCubit(
    this.components,
    WorkbenchClient engine, {
    WorkshopState? initialState,
    SessionRepository? session,
    BuildStorage? library,
    XmlFileService? files,
    PobWindowRepository? pobWindow,
    PobBuildLocations? buildLocations,
    PobShareLinks? shareLinks,
    TradeLeagues? tradeLeagues,
    WorkbenchClient Function()? createEngine,
    Future<EngineConnection> Function(EngineOptions)? openEngineSession,
    EngineOptions? primaryEngine,
    this.deferTree = false,
  }) : _engine = engine,
       _createEngine = createEngine ?? WorkbenchClient.new,
       session = session ?? SessionRepository(components.store.root),
       library = library ?? BuildLibrary(components.store.root),
       files = files ?? XmlFileService(),
       pobWindow = pobWindow ?? PobWindowRepository(),
       _shareLinks = shareLinks ?? PobShareLinks(),
       tradeLeagues = tradeLeagues ?? TradeLeagues(),
       _openEngineSession = openEngineSession,
       _primaryEngine = primaryEngine,
       super(initialState ?? WorkshopState()) {
    this.buildLocations =
        buildLocations ??
        PobBuildLocations(this.pobWindow.discoverBuildFolders);
  }
  final ComponentSource components;
  final TradeLeagues tradeLeagues;
  final Future<EngineConnection> Function(EngineOptions)? _openEngineSession;
  late final engineSession = EngineSessionCubit(
    open: _openEngineSession,
    onSnapshot: _applyEngineSnapshot,
    onConnectionLost: _engineConnectionLost,
  );
  final EngineOptions? _primaryEngine;
  final bool deferTree;
  Future<void>? _initialization;
  Future<void>? _primaryOpening;
  EngineBindingKey? _primaryAttempt;
  bool _managedEngine = false;
  int? _primaryDiskRevision;
  EngineBindingKey? _engineBinding;
  int _engineBindingEpoch = 0;
  _EngineXmlBinding? _engineXmlBinding;
  int _engineLossEpoch = 0;
  bool _restoringEngineReport = false;
  bool get restoringEngineReport => _restoringEngineReport;
  EngineBindingKey? get _currentEngineBinding {
    final id = state.library.activeId;
    return id == null ? null : (folder: sharedLibrary?.directory ?? '', id: id);
  }

  Future<void> connectEngine(
    EngineOptions options, {
    String? createName,
    bool bindCurrentBuild = false,
    bool importOpenBuild = false,
    bool useSessionXml = false,
  }) async {
    final opened = _currentEngineBinding;
    _primaryAttempt = opened;
    _managedEngine = false;
    final xml = importOpenBuild ? await _exportEngineXml(createName) : null;
    final syncXml = bindCurrentBuild && (importOpenBuild || useSessionXml);
    final input = syncXml ? _startEngineXmlBinding(opened) : null;
    final epoch = ++_engineBindingEpoch;
    _engineBinding = bindCurrentBuild ? _currentEngineBinding : null;
    _engineXmlBinding = input;
    _restoringEngineReport = false;
    if (_sharedHistory != null) _clearHistory();
    try {
      await engineSession.connect(
        options,
        createName: createName,
        createXml: xml,
      );
      if (syncXml) await _finishSharedConnection(epoch);
    } catch (_) {
      if (epoch == _engineBindingEpoch) _clearEngineBinding();
      rethrow;
    }
  }

  Future<String> _exportEngineXml(String? createName) async {
    final xml = createName == null ? null : await exportXml();
    if (xml == null) {
      throw StateError('Откройте сборку для импорта в общую сессию');
    }
    return xml;
  }

  Future<void> _confirmEngineXmlBinding(int epoch) async {
    await engineSession.waitForSnapshot();
    if (epoch != _engineBindingEpoch) return;
    if (_engineXmlBinding!.inputRevision == 0) {
      throw StateError(state.error ?? _missingEngineXml);
    }
  }

  Future<void> _finishSharedConnection(int epoch) async {
    await _confirmEngineXmlBinding(epoch);
    if (epoch == _engineBindingEpoch) await _releaseLocalWorkbench();
  }

  _EngineXmlBinding _startEngineXmlBinding(
    ({String folder, String id})? opened,
  ) {
    final revision = state.library.active?.revision;
    if (opened == null ||
        opened != _currentEngineBinding ||
        revision == null ||
        state.document == null ||
        sharedLibrary == null) {
      throw StateError('Откройте сборку для импорта в общую сессию');
    }
    return (inputRevision: 0, libraryRevision: revision, fileXml: null);
  }

  void _clearEngineBinding() {
    _managedEngine = false;
    _primaryDiskRevision = null;
    _engineBindingEpoch++;
    _engineBinding = null;
    _engineXmlBinding = null;
    _restoringEngineReport = false;
    if (_sharedHistory != null) _clearHistory();
  }

  Future<void> disconnectEngine() async {
    _primaryAttempt = _currentEngineBinding;
    _clearEngineBinding();
    await engineSession.disconnect();
  }

  void _engineConnectionLost() {
    if (_closing || isClosed || !hasSharedTree) return;
    _engineLossEpoch++;
    _restoringEngineReport = true;
    _setReportStale(
      true,
      status: 'Связь с PoB2Engine прервана. Переподключение…',
    );
  }

  Future<void> _applyEngineSnapshot(EngineSnapshot snapshot) async {
    final binding = _engineBinding;
    final epoch = _engineBindingEpoch;
    if (binding == null) return;
    if (state.busy) await stream.firstWhere((value) => !value.busy);
    if (isClosed ||
        _closing ||
        _engineBinding != binding ||
        _currentEngineBinding != binding ||
        epoch != _engineBindingEpoch ||
        !engineSession.state.connected)
      return;
    if (_engineXmlBinding != null) {
      await _acceptEngineXml(snapshot);
      await _refreshEngineHistory(snapshot);
      return;
    }
    await _renameLocalBuild(snapshot.buildName);
    if (state.error case final error?) throw StateError(error);
    addLog(
      'Общая сессия ${snapshot.sessionId}, ревизия ${snapshot.revision}: название «${snapshot.buildName}»',
    );
  }

  bool get usesPrimaryEngine => _primaryEngine != null;
  bool get _opensPrimaryXml =>
      usesPrimaryEngine && sharedLibrary?.directory != null;

  Future<void> waitForPrimarySession() async {
    var opening = _primaryOpening;
    while (opening != null) {
      await opening;
      opening = _primaryOpening;
    }
  }

  void _schedulePrimarySession() {
    final key = _currentEngineBinding;
    final shared = sharedLibrary;
    if (_primaryEngine == null ||
        _primaryOpening != null ||
        key == null ||
        key == _primaryAttempt ||
        shared == null ||
        state.report == null)
      return;
    if (_closing || isClosed || _engineBinding != null || state.busy) return;
    unawaited(_startPrimarySession(shared, key));
  }

  Future<void> _startPrimarySession(
    PobBuildLibrary shared,
    EngineBindingKey key,
  ) {
    _primaryAttempt = key;
    final opening = _primaryOpening = _openPrimarySession(shared, key)
        .whenComplete(() {
          _primaryOpening = null;
          _schedulePrimarySession();
        });
    return opening;
  }

  Future<void> _openPrimarySession(
    PobBuildLibrary shared,
    EngineBindingKey key,
  ) async {
    final startingEpoch = _engineBindingEpoch;
    int? bindingEpoch;
    try {
      final disk = await shared.open(key.id);
      final saved = await _ensurePrimaryBinding(shared, key, disk);
      if (_primarySourceChanged(key, startingEpoch)) {
        if (state.busy &&
            key == _currentEngineBinding &&
            startingEpoch == _engineBindingEpoch) {
          _primaryAttempt = null;
        }
        return;
      }
      final epoch = ++_engineBindingEpoch;
      bindingEpoch = epoch;
      _managedEngine = true;
      _engineBinding = key;
      _engineXmlBinding = (
        inputRevision: 0,
        libraryRevision: disk.entry.revision!,
        fileXml: disk.xml,
      );
      final options = _primaryOptions(saved.sessionId);
      await engineSession.connect(
        options,
        initialSnapshot: (connection) =>
            _restoreBackgroundSnapshot(connection, saved, disk, epoch),
      );
      await _finishSharedConnection(epoch);
    } catch (error) {
      if (isClosed ||
          _closing ||
          (bindingEpoch ?? startingEpoch) != _engineBindingEpoch)
        return;
      _clearEngineBinding();
      unawaited(engineSession.disconnect());
      _update(
        state.copyWith(
          operation: (busy: state.busy, error: engineError(error)),
        ),
      );
      addLog(engineError(error));
    }
  }

  bool _primarySourceChanged(EngineBindingKey key, int epoch) =>
      isClosed ||
      _closing ||
      state.busy ||
      key != _currentEngineBinding ||
      epoch != _engineBindingEpoch ||
      _engineBinding != null;

  Future<SavedEngineBinding> _ensurePrimaryBinding(
    PobBuildLibrary shared,
    EngineBindingKey key,
    PobBuildVersion disk,
  ) async {
    final existing = await shared.engineBindings.read(key);
    if (existing != null) return existing;
    final binding = (
      sessionId: shared.engineBindings.initialSessionId(
        key,
        disk.xml,
        disk.entry.updated,
      ),
      fileHash: PobEngineBindings.hash(disk.xml),
      engineHash: null,
      pendingTitle: null,
    );
    await shared.engineBindings.write(key, binding);
    return binding;
  }

  EngineOptions _primaryOptions(String sessionId) {
    return _primaryEngine!.forBuild(sessionId);
  }

  Future<EngineSnapshot> _restoreBackgroundSnapshot(
    EngineConnection connection,
    SavedEngineBinding saved,
    PobBuildVersion disk,
    int epoch,
  ) async {
    final loaded = await _restorePrimarySession(connection, saved, disk, epoch);
    _checkPrimaryEpoch(epoch);
    _primaryDiskRevision = loaded.keepDisk ? loaded.snapshot.revision : null;
    return loaded.snapshot;
  }

  Future<_PrimarySnapshot> _restorePrimarySession(
    EngineConnection connection,
    SavedEngineBinding saved,
    PobBuildVersion disk,
    int epoch,
  ) async {
    final loaded = await _restorePrimaryXml(connection, saved, disk, epoch);
    final title = saved.pendingTitle;
    if (title == null || loaded.snapshot.buildName == title) return loaded;
    await _checkBuildFile(disk.entry, xml: disk.xml);
    _checkPrimaryEpoch(epoch);
    final renamed = await connection.rename(
      loaded.snapshot,
      title,
      engineRequestId(),
    );
    return (snapshot: renamed, keepDisk: loaded.keepDisk);
  }

  Future<_PrimarySnapshot> _restorePrimaryXml(
    EngineConnection connection,
    SavedEngineBinding saved,
    PobBuildVersion disk,
    int epoch,
  ) async {
    final session = await _existingPrimarySession(connection, saved.sessionId);
    _checkPrimaryEpoch(epoch);

    if (session == null)
      return _createPrimarySession(connection, saved, disk, epoch);
    final engineXml = session.build?.xml;
    if (engineXml == null) throw StateError(_missingEngineXml);
    final sameEngine = saved.engineHash == PobEngineBindings.hash(engineXml);
    final sameFile = saved.fileHash == PobEngineBindings.hash(disk.xml);
    final initialXml =
        saved.engineHash == null && session.build?.inputRevision == 1;
    if (engineXml == disk.xml || (sameFile && (sameEngine || initialXml))) {
      return (snapshot: session, keepDisk: true);
    }
    if (sameFile) return (snapshot: session, keepDisk: false);
    if (!sameEngine) throw StateError(_divergedBuild);
    await _checkBuildFile(disk.entry, xml: disk.xml);
    _checkPrimaryEpoch(epoch);
    final replaced = await connection.replaceBuild(
      session,
      disk.xml,
      engineRequestId(),
    );
    return (snapshot: replaced, keepDisk: true);
  }

  Future<_PrimarySnapshot> _createPrimarySession(
    EngineConnection connection,
    SavedEngineBinding saved,
    PobBuildVersion disk,
    int epoch,
  ) async {
    try {
      final created = await connection.create(
        saved.sessionId,
        disk.entry.title,
        engineRequestId(),
        xml: disk.xml,
      );
      return (snapshot: created, keepDisk: true);
    } on GrpcError catch (error) {
      if (error.code != StatusCode.alreadyExists) rethrow;
      return _restorePrimaryXml(connection, saved, disk, epoch);
    }
  }

  void _checkPrimaryEpoch(int epoch) {
    if (_closing || isClosed || epoch != _engineBindingEpoch) {
      throw StateError(_staleBuild);
    }
  }

  Future<EngineSnapshot?> _existingPrimarySession(
    EngineConnection connection,
    String id,
  ) async {
    try {
      return await connection.snapshot(id);
    } on GrpcError catch (error) {
      if (error.code == StatusCode.notFound) return null;
      rethrow;
    }
  }

  Future<void> _checkpointPrimarySession(
    EngineSnapshot snapshot,
    String diskXml,
  ) async {
    final key = _engineBinding;
    if (!_managedEngine || key == null) return;
    try {
      await sharedLibrary!.engineBindings.write(key, (
        sessionId: snapshot.sessionId,
        fileHash: PobEngineBindings.hash(diskXml),
        engineHash: PobEngineBindings.hash(snapshot.build!.xml),
        pendingTitle: null,
      ));
    } on FileSystemException catch (error) {
      addLog(error.toString());
    }
  }

  Future<void> _acceptEngineXml(EngineSnapshot snapshot) async {
    final binding = _engineXmlBinding!;
    if (binding.inputRevision != 0 &&
        snapshot.revision != engineSession.state.snapshot?.revision) {
      return;
    }
    final incoming = snapshot.build;
    if (incoming == null) return;
    if (_restoringEngineReport) {
      await _restoreEngineReport(snapshot, binding);
      return;
    }
    if (incoming.inputRevision > binding.inputRevision) {
      await _run(() async {
        await _mirrorEngineBuild(snapshot, binding);
        _clearHistory();
      });
      if (state.error case final error?) throw StateError(error);
      return;
    }
    if (state.library.active?.title != snapshot.buildName) {
      await _renameLocalBuild(snapshot.buildName, confirmed: snapshot);
      if (state.error case final error?) throw StateError(error);
    }
  }

  Future<void> _restoreEngineReport(
    EngineSnapshot snapshot,
    _EngineXmlBinding binding,
  ) async {
    final lossEpoch = _engineLossEpoch;
    final bindingEpoch = _engineBindingEpoch;
    GrpcError? transportError;
    await _run(() async {
      try {
        await _readRecoveredBuild(snapshot, binding);
        if (_isCurrentRecovery(snapshot, bindingEpoch, lossEpoch)) {
          _restoringEngineReport = false;
          _setReportStale(false, status: 'Общая сессия восстановлена');
        }
      } on GrpcError catch (error) {
        transportError = error;
        rethrow;
      }
    });
    if (transportError case final error?) throw error;
    if (state.error case final error?) throw StateError(error);
  }

  Future<void> _readRecoveredBuild(
    EngineSnapshot snapshot,
    _EngineXmlBinding binding,
  ) async {
    if (snapshot.build!.inputRevision > binding.inputRevision) {
      await _mirrorEngineBuild(snapshot, binding);
      _clearHistory();
      return;
    }
    final previousTitle = state.library.active!.title;
    if (previousTitle != snapshot.buildName) {
      await _persistRename(
        snapshot.buildName,
        previousTitle,
        confirmed: snapshot,
      );
    }
    await _readReport(snapshot: snapshot, persist: false);
  }

  bool _isCurrentRecovery(
    EngineSnapshot snapshot,
    int bindingEpoch,
    int lossEpoch,
  ) =>
      bindingEpoch == _engineBindingEpoch &&
      lossEpoch == _engineLossEpoch &&
      engineSession.state.connected &&
      identical(snapshot, engineSession.state.snapshot);

  Future<String> _checkEngineFile(_EngineXmlBinding binding) async {
    final entry = state.library.active;
    if (entry == null || entry.revision != binding.libraryRevision) {
      throw StateError(_divergedBuild);
    }
    return _checkBuildFile(entry, xml: binding.fileXml);
  }

  Future<String> _checkBuildFile(LibraryEntry entry, {String? xml}) async {
    final file = await sharedLibrary!.changed(entry.id, null);
    if (file == null ||
        file.entry.revision != entry.revision ||
        (xml != null && file.xml != xml)) {
      throw StateError(_divergedBuild);
    }
    return file.xml;
  }

  Future<void> _mirrorEngineBuild(
    EngineSnapshot snapshot,
    _EngineXmlBinding binding, {
    bool backgroundTree = false,
  }) async {
    final epoch = _engineBindingEpoch;
    final diskXml = await _checkEngineFile(binding);
    await _flushText();
    if (epoch != _engineBindingEpoch || binding != _engineXmlBinding) {
      throw StateError(_staleBuild);
    }
    final document = state.document;
    final target = state.library;
    final incoming = snapshot.build!;
    final keepDisk =
        _managedEngine &&
        binding.inputRevision == 0 &&
        snapshot.revision == _primaryDiskRevision;
    final fileXml = keepDisk ? diskXml : incoming.xml;
    if (keepDisk && deferTree && document != null && !document.stale) {
      _publishReadReport(
        document.report,
        target,
        state.sessionSaved,
        (tree: null, error: null),
        deferred: snapshot,
        backgroundTree: true,
      );
    } else {
      await _readMirroredBuild(
        snapshot,
        target,
        (disk: diskXml, file: fileXml),
        previous: document,
        keepDisk: keepDisk,
        backgroundTree: backgroundTree,
      );
    }
    if (epoch != _engineBindingEpoch) throw StateError(_staleBuild);
    _engineXmlBinding = (
      inputRevision: incoming.inputRevision,
      libraryRevision: state.library.active!.revision!,
      fileXml: fileXml,
    );
    _seenBuildXml = fileXml;
    await _checkpointPrimarySession(snapshot, fileXml);
  }

  Future<void> _readMirroredBuild(
    EngineSnapshot snapshot,
    LibraryState target,
    ({String disk, String file}) saved, {
    required WorkshopDocument? previous,
    required bool keepDisk,
    required bool backgroundTree,
  }) async {
    _markStale();
    try {
      final progression = splitTreeProgression(snapshot.build!.xml).progression;
      await _readReport(
        target: target,
        title: snapshot.buildName,
        progression: progression,
        progressionSource: _storedProgressionKey,
        persist: !keepDisk,
        savedXml: saved.file,
        expectedXml: saved.disk,
        snapshot: snapshot,
        backgroundTree: backgroundTree,
      );
      if (progression == null) {
        await _clearMissingProgression(saved.disk, state.library.activeId);
      }
    } catch (_) {
      final restored = previous == null
          ? null
          : _withStaleReport(
              previous,
              _restoringEngineReport || previous.stale,
            );
      _update(
        state.copyWith(document: restored, clearReport: previous == null),
      );
      rethrow;
    }
  }

  Future<void> _clearMissingProgression(String previousXml, String? id) async {
    final plan = splitTreeProgression(previousXml).progression;
    if (plan == null || id == null) return;
    final key = _progressionKey(id, plan.version, plan.characterClass);
    await progressionRepository(key).restoreFromSnapshot([]);
  }

  final PobShareLinks _shareLinks;
  WorkbenchClient _engine;
  WorkbenchClient get engine => _engine;
  bool get workspaceConnected => hasSharedTree
      ? engineSession.state.connected && !_restoringEngineReport
      : engine.connected ||
            (usesPrimaryEngine &&
                state.report == null &&
                engine.tools.isNotEmpty);
  final WorkbenchClient Function() _createEngine;
  final SessionRepository session;
  final BuildStorage library;
  PobBuildLibrary? get sharedLibrary =>
      library is PobBuildLibrary ? library as PobBuildLibrary : null;
  BuildNotesStorage get buildNotes =>
      sharedLibrary ?? session as BuildNotesStorage;
  bool get buildFolderReady =>
      sharedLibrary == null || sharedLibrary?.directory != null;
  final XmlFileService files;
  TreeProgressionKey? get progressionKey {
    final id = state.library.activeId;
    final document = state.document;
    final tree = document?.tree;
    if (id == null || tree == null) return null;
    return _progressionKey(id, tree.version, document!.report.characterClass);
  }

  TreeProgressionKey? get _storedProgressionKey {
    if (progressionKey case final key?) return key;
    final id = state.library.activeId;
    final report = state.report;
    final version = report?.treeVersion;
    if (id == null || version == null || version.isEmpty || version == '—') {
      return null;
    }
    return _progressionKey(id, version, report!.characterClass);
  }

  TreeProgressionKey _progressionKey(
    String id,
    String version,
    String characterClass,
  ) => (
    folder: sharedLibrary?.directory ?? '',
    build: id,
    version: version,
    characterClass: characterClass,
  );

  final _progressionChanges =
      StreamController<
        ({TreeProgressionKey key, List<TreeProgressionStep> steps})
      >.broadcast(sync: true);

  TreeProgressionBloc openProgression(TreeProgressionKey key) {
    final updates = _progressionChanges.stream
        .where((change) => change.key == key)
        .map(
          (change) =>
              TreeProgressionSynced(progressionRepository(key), change.steps),
        );
    return TreeProgressionBloc(progressionRepository(key), updates: updates)
      ..add(const TreeProgressionOpened());
  }

  TreeProgressionRepository progressionRepository(TreeProgressionKey key) =>
      TreeProgressionRepository(
        components.store.root,
        key,
        saveShared: _sharedProgressionEditor(key),
        onSaved: (steps) {
          if (!_closing) _progressionChanges.add((key: key, steps: steps));
        },
      );

  Future<void> Function(List<TreeProgressionStep>)? _sharedProgressionEditor(
    TreeProgressionKey key,
  ) {
    if (!hasSharedTree || key != progressionKey) return null;
    final epoch = _engineBindingEpoch;
    final source = engineSession.state.snapshot?.build?.xml;
    if (source == null) return null;
    var previous = _progressionValue(source);
    return (steps) async {
      final plan = (
        version: key.version,
        characterClass: key.characterClass,
        steps: steps,
      );
      final result = await _applyEngineEdit(
        expectedInput: _engineXmlBinding?.inputRevision ?? 0,
        epoch: epoch,
        staleMessage: _staleBuild,
        apply: (current) {
          if (_progressionValue(current.build!.xml) != previous) {
            throw StateError('План прокачки изменился. Откройте его заново.');
          }
          final base = splitTreeProgression(current.build!.xml).xml;
          return engineSession.replaceBuild(
            current,
            attachTreeProgression(base, plan),
            retryAfterCalculation: true,
          );
        },
      );
      if (!result.committed) throw StateError(result.error!);
      previous = attachTreeProgression('', plan);
    };
  }

  String _progressionValue(String xml) =>
      attachTreeProgression('', splitTreeProgression(xml).progression);

  Set<int> get _progressionStarts => {
    for (final node in state.document!.tree!.nodes)
      if (!isProgressionNode(node.kind)) node.id,
  };

  Future<TreeProgressionStep?> captureProgression(
    TreeProgressionKey key,
  ) async {
    if (key != progressionKey || state.document!.stale) return null;
    TreeProgressionStep? step;
    await _run(() async {
      final build = PobBuildDocument(await _currentXml());
      step = TreeProgressionStep(
        build.level,
        build.allocatedNodes.difference(_progressionStarts),
        allocation: build.progressionAllocation,
        skills: build.progressionSkills,
        equipment: build.progressionEquipment,
      );
    });
    return step;
  }

  Future<void> applyProgression(
    TreeProgressionKey key,
    TreeProgressionStep step, {
    Set<ProgressionPart> parts = const {ProgressionPart.tree},
    ProgressionSourceRevision? revision,
  }) async {
    if (parts.isEmpty || !step.parts.containsAll(parts)) return;
    final source = revision ?? progressionSourceRevision;
    if (source.snapshot != null || hasSharedTree) {
      await _applySharedProgression(key, step, parts, source);
      return;
    }
    if (!_canCompareProgression(key) || source.epoch != _engineBindingEpoch)
      return;
    final starts = _progressionStarts;
    await _changeBuild(
      (client) async {
        final build = PobBuildDocument(await client.exportBuildXml());
        await _loadXml(build.withProgression(step, parts: parts), client);
      },
      validate: parts.contains(ProgressionPart.tree)
          ? (xml) => _verifyAppliedProgression(xml, step, starts)
          : null,
    );
  }

  ProgressionSourceRevision get progressionSourceRevision => (
    epoch: _engineBindingEpoch,
    snapshot: hasSharedTree ? engineSession.state.snapshot : null,
  );

  Future<void> _applySharedProgression(
    TreeProgressionKey key,
    TreeProgressionStep step,
    Set<ProgressionPart> parts,
    ProgressionSourceRevision source,
  ) async {
    await _applyEngineEdit(
      expectedInput: source.snapshot?.build?.inputRevision ?? 0,
      epoch: source.epoch,
      staleMessage: _staleProgression,
      apply: (current) async {
        _checkProgressionSource(key, source);
        if (engineSession.supportsBuildProgression) {
          final xml = splitTreeProgression(current.build!.xml).xml;
          final candidate = PobBuildDocument(xml)
              .withProgression(step, parts: parts);
          return engineSession.applyBuildProgression(
            current,
            candidate,
            parts.contains(ProgressionPart.tree) ? _progressionStarts : null,
          );
        }
        final candidate = await _prepareSharedProgression(current, step, parts);
        await _checkEngineFile(
          _engineXmlBinding ?? (throw StateError(_staleProgression)),
        );
        final confirmedSource = _checkProgressionSource(key, source)!;
        if (candidate == confirmedSource.build!.xml) return confirmedSource;
        return engineSession.replaceBuild(confirmedSource, candidate);
      },
    );
  }

  Future<String> _prepareSharedProgression(
    EngineSnapshot current,
    TreeProgressionStep step,
    Set<ProgressionPart> parts,
  ) async {
    final (:xml, :progression) = splitTreeProgression(current.build!.xml);
    final candidate = PobBuildDocument(xml).withProgression(step, parts: parts);
    final starts = _progressionStarts;
    return _withTemporaryWorkbench((workbench) async {
      await workbench.call('pob_import_xml', {'xml': candidate});
      final checked = await workbench.exportBuildXml();
      if (parts.contains(ProgressionPart.tree)) {
        _verifyAppliedProgression(checked, step, starts);
      }
      return attachTreeProgression(checked, progression);
    });
  }

  EngineSnapshot? _checkProgressionSource(
    TreeProgressionKey key,
    ProgressionSourceRevision source,
  ) {
    if (key != progressionKey ||
        state.document?.stale != false ||
        source.epoch != _engineBindingEpoch) {
      throw StateError(_staleProgression);
    }
    final snapshot = source.snapshot;
    if (snapshot == null && !hasSharedTree) return null;
    final current = _engineEditSource(
      snapshot?.build?.inputRevision,
      source.epoch,
      _staleProgression,
    ).snapshot;
    if (_buildVersion(current) != _buildVersion(snapshot!)) {
      throw StateError(_staleProgression);
    }
    return current;
  }

  ProgressionComparisonSession progressionComparison(
    TreeProgressionKey key, {
    ProgressionSourceRevision? revision,
  }) {
    final source = revision ?? progressionSourceRevision;
    return ProgressionComparisonSession(
      () => _readProgressionSource(key, source),
      engine: _createEngine(),
    );
  }

  Future<ProgressionComparisonSource> _readProgressionSource(
    TreeProgressionKey key,
    ProgressionSourceRevision source,
  ) async {
    _checkProgressionSource(key, source);
    final report = state.report;
    final snapshot = source.snapshot;
    final xml = snapshot == null
        ? await _currentXml()
        : splitTreeProgression(snapshot.build!.xml).xml;
    if (state.busy || state.report != report || report == null) {
      throw StateError(_staleProgression);
    }
    _checkProgressionSource(key, source);
    return (
      components: Map<Component, Installation>.unmodifiable(components.active),
      report: report,
      xml: xml,
      starts: _progressionStarts,
    );
  }

  bool _canCompareProgression(TreeProgressionKey key) =>
      key == progressionKey && !state.busy && state.document?.stale == false;

  void _verifyAppliedProgression(
    String xml,
    TreeProgressionStep step,
    Set<int> starts,
  ) {
    final actual = PobBuildDocument(xml);
    verifyProgressionTree(
      step,
      actual.level,
      actual.allocatedNodes.difference(starts),
    );
  }

  final PobWindowRepository pobWindow;
  late final PobBuildLocations buildLocations;
  McpEditorCubit? _mcpEditor;
  McpEditorCubit get mcpEditor => _mcpEditor ??= McpEditorCubit(this);
  late GameCatalogRepository _catalogs = GameCatalogRepository(
    engine,
    withPreview: withWorkbenchPreview,
  );
  GameCatalogRepository get catalogs => _catalogs;
  MarketRepository marketOverview() => MarketRepository(
    components.store.root,
    '',
    GameVersion.league,
    _pricePreview,
  );

  Future<JsonMap> _pricePreview(String tool, JsonMap args) =>
      _withTemporaryWorkbench((client) => client.call(tool, args));

  MarketRepository marketRepository() {
    final active = state.library.active;
    if (active == null) throw StateError('Откройте сборку.');
    return MarketRepository(
      components.store.root,
      '${sharedLibrary?.directory ?? ''}/${active.id}',
      active.league ?? GameVersion.league,
      (tool, args) {
        if (state.library.activeId != active.id) throw StateError(_staleBuild);
        if (tool == 'pob_trade_prices') return _pricePreview(tool, args);
        return _callWorkbenchPreview(tool, args);
      },
    );
  }

  TradeSearchRepository? _tradeSearch;
  TradeSearchRepository get tradeSearch => _tradeSearch ??=
      TradeSearchRepository(engine, openWorker: _openTradeWorker);

  Future<WorkbenchClient> _openTradeWorker() async {
    final client = _createEngine();
    try {
      await client.connect(components.active);
      // Инструменты торговли читают каталог, но рабочей копии нужна сборка.
      await client.call('pob_create_build');
      return client;
    } catch (_) {
      await _closeComponentEngine(client);
      rethrow;
    }
  }

  Future<void> _closeTradeSearch() async {
    final search = _tradeSearch;
    _tradeSearch = null;
    try {
      await search?.close();
    } catch (error) {
      addLog('Не удалось закрыть сессию Go: $error');
    }
  }

  late final treeIcons = TreeIconRepository(
    root: Directory.fromUri(components.store.root.uri.resolve('tree-cache/')),
    readShared: _readSharedTexture,
    readSharedBatch: (references) =>
        engineSession.workshopReader?.readTreeTextures(references),
  );
  EngineBindingKey? _requestedTreeBuild;
  EngineSnapshot? _deferredTreeSnapshot;
  _ApplyTreeRequest? _deferredApplyTree;
  ({BuildReport report, Future<void> future})? _treeRead;
  _TreeArtworkRequest? _pendingTreeArtwork;
  Future<void>? _treeArtworkLoad;
  ({List<TreeNode> nodes, Rectangle<double> area})? _treeViewport;

  bool get treeGeometryPending =>
      _deferredApplyTree != null &&
      identical(_deferredApplyTree?.report, state.report);

  void updateTreeViewport(TreeGeometry tree, Rectangle<double> area) {
    _treeViewport = (nodes: tree.nodes, area: area);
  }

  Timer? _buildChangeDelay;
  StreamSubscription<FileSystemEvent>? _buildChanges;
  ({String directory, String id})? _watchedBuild;
  bool _closing = false;
  String? _seenBuildXml;
  Completer<void>? _buildSync;
  Future<void>? _componentChange;
  bool _buildSyncPending = false;
  bool Function()? modalOpen;
  final List<_BuildSnapshot> _undoHistory = [];
  final List<_BuildSnapshot> _redoHistory = [];
  ({int epoch, _EngineBuildVersion version})? _sharedHistory;

  bool get ready =>
      components.requiredComponents.every(components.active.containsKey);
  bool get luaReady =>
      workspaceConnected &&
      (state.classes.isNotEmpty || (state.report != null && hasSharedTree));

  SavedBuildSession libraryChartSession() => SavedBuildSession(
    _createEngine(),
    Map<Component, Installation>.unmodifiable(components.active),
  );

  Future<BuildComparison> compareSavedBuilds(
    String baselineXml,
    String candidateXml,
  ) async {
    if (!ready || _closing || isClosed) {
      throw StateError('Подключите локальный движок для сравнения');
    }
    final pair = Map<Component, Installation>.unmodifiable(components.active);
    return compareSavedXml(_createEngine(), pair, baselineXml, candidateXml);
  }

  bool get canCompareTreePaths =>
      ready &&
      workspaceConnected &&
      !state.busy &&
      state.document?.stale == false &&
      (_canCompareSharedPaths ||
          engine.tools.containsAll({
            'pob_node_tooltip',
            'pob_tree_action',
            'pob_tree_options',
          }));

  bool get _canCompareSharedPaths =>
      hasSharedTree && engineSession.supportsTreeAllocationModes;

  Future<TreePathComparison> compareTreePaths(int first, int second) async {
    final report = state.report;
    if (report == null || !canCompareTreePaths)
      throw StateError(staleTreePaths);
    final buildId = state.library.activeId;
    final mode = state.treeMode;
    final componentSource = _componentSource;
    final shared = _canCompareSharedPaths
        ? await _compareSharedPaths(first, second)
        : null;
    final xml = shared == null
        ? await _currentXml()
        : engineSession.state.snapshot!.build!.xml;
    final reports = shared == null
        ? await _compareLegacyPaths(xml, first, second, mode)
        : _enginePathReports(shared);
    final comparison = TreePathComparison(
      source: report,
      sourceRevision: PobBuildDocument(xml).revision,
      buildId: buildId,
      reports: reports,
      mode: mode,
      weaponSet: report.weaponSet,
      componentSource: componentSource,
      enginePaths: shared,
    );
    if (!canCompareTreePaths || !isTreePathCurrent(comparison)) {
      throw StateError(staleTreePaths);
    }
    return comparison;
  }

  Future<TreePathReports> _compareLegacyPaths(
    String xml,
    int first,
    int second,
    TreeAllocationMode mode,
  ) => paths.compareTreePaths(
    _createEngine(),
    Map<Component, Installation>.unmodifiable(components.active),
    xml,
    first,
    second,
    mode: mode,
  );

  Future<EngineTreePaths?> _compareSharedPaths(int first, int second) async {
    if (first == second)
      throw const FormatException('Выберите два разных узла.');
    try {
      final left = await previewSharedTreeNode(
        first,
        action: EngineTreeAction.allocate,
      );
      final right = await previewSharedTreeNode(
        second,
        action: EngineTreeAction.allocate,
      );
      if (!isCurrentSharedTreeOffer(left) || !isCurrentSharedTreeOffer(right)) {
        throw StateError(staleTreePaths);
      }
      return (
        first: left.offer,
        second: right.offer,
        inputRevision: left.inputRevision,
        bindingEpoch: left.bindingEpoch,
      );
    } on GrpcError catch (error) {
      if (error.code == StatusCode.invalidArgument) return null;
      rethrow;
    }
  }

  static TreePathReports _enginePathReports(EngineTreePaths source) => (
    baseline: _enginePathStats(source.first.preview.comparison.before),
    first: _enginePathOption(source.first),
    second: _enginePathOption(source.second),
  );

  static TreePathStats _enginePathStats(EngineCalculation result) =>
      (dps: result.dps, life: result.life);

  static TreePathOption _enginePathOption(EngineTreeOffer offer) {
    final preview = offer.preview;
    final points = preview.points!;
    final mode = offer.edit.allocationMode;
    return (
      target: offer.edit.nodeId,
      points:
          _pathPointCount(points.after, mode) -
          _pathPointCount(points.before, mode),
      nodes: preview.added,
      stats: _enginePathStats(preview.comparison.after),
      xml: null,
    );
  }

  static int _pathPointCount(
    EnginePassivePoints points,
    TreeAllocationMode? mode,
  ) => switch (mode) {
    TreeAllocationMode.weaponOne => points.weaponOne,
    TreeAllocationMode.weaponTwo => points.weaponTwo,
    TreeAllocationMode.weaponThree => points.weaponThree,
    _ => points.passives,
  };

  bool isTreePathCurrent(TreePathComparison comparison) =>
      ready &&
      state.document?.stale == false &&
      state.treeMode == comparison.mode &&
      state.report?.weaponSet == comparison.weaponSet &&
      _componentSource == comparison.componentSource &&
      identical(state.report, comparison.source) &&
      state.library.activeId == comparison.buildId &&
      _isCurrentPathPreview(comparison.enginePaths);

  bool _isCurrentPathPreview(EngineTreePaths? paths) =>
      paths == null ||
      (_isCurrentEngineInput(paths.bindingEpoch, paths.inputRevision) &&
          engineSession.isCurrentTreeOffer(paths.first) &&
          engineSession.isCurrentTreeOffer(paths.second));

  Future<BuildEditResult> applyTreePath(
    TreePathComparison comparison, {
    required bool first,
  }) {
    if (comparison.enginePaths case final shared?) {
      if (!isTreePathCurrent(comparison)) {
        return Future.value((committed: false, error: staleTreePaths));
      }
      return applySharedTreeNode((
        offer: first ? shared.first : shared.second,
        inputRevision: shared.inputRevision,
        bindingEpoch: shared.bindingEpoch,
      ));
    }
    final option = first ? comparison.reports.first : comparison.reports.second;
    late String updated;
    return _changeBuild(
      (client) => _loadXml(updated, client),
      guard: (before) {
        final current = PobBuildDocument(before);
        if (!isTreePathCurrent(comparison) ||
            current.revision != comparison.sourceRevision) {
          throw StateError(staleTreePaths);
        }
        updated = current.withTreeAllocation(PobBuildDocument(option.xml!));
      },
      validate: (after) => paths.checkAppliedTreePath(after, option),
    );
  }

  String get _componentSource => _pairSource(components.active);

  String _pairSource(Installations pair) =>
      components.requiredComponents.map((key) => pair[key]!.commit).join('-');

  Future<NodePreview> previewNode(int id) async {
    if (state.document?.tree?.version == GameVersion.tree) {
      return NodePreview(tooltip: await nodeTooltip(id));
    }
    final hovered = await _sharedNodeTooltip(
      id,
      compare: true,
      includeScene: true,
    );
    if (hovered?['engineScene'] case final OriginalTreeScene scene) {
      final images = await loadTreeSceneImages(scene);
      return NodePreview(tooltip: hovered!, scene: scene, images: images);
    }
    return withWorkbenchPreview(
      (client) => _legacyNodePreview(id, client, hovered),
    );
  }

  Future<NodePreview> _legacyNodePreview(
    int id,
    WorkbenchClient client,
    JsonMap? tip,
  ) async {
    if (!client.tools.contains('pob_tree_hover')) {
      return NodePreview(
        tooltip:
            tip ??
            await client.call('pob_node_tooltip', {'id': id, 'compare': true}),
      );
    }
    final result = await client.call('pob_tree_hover', {
      'id': id,
      'compare': true,
    });
    if (result['scene'] == null) {
      return NodePreview(tooltip: tip ?? jsonMap(result['tooltip']));
    }
    final scene = OriginalTreeScene.fromJson(jsonMap(result['scene']));
    final images = await loadPreviewTreeSceneImages(scene, client);
    return NodePreview(
      tooltip: tip ?? jsonMap(result['tooltip']),
      scene: scene,
      images: images,
    );
  }

  Future<JsonMap?> _sharedNodeTooltip(
    int id, {
    required bool compare,
    bool includeScene = false,
  }) async {
    final snapshot = _confirmedSharedSnapshot;
    if (snapshot == null) return null;
    return engineSession.workshopReader?.readNodeTooltip(
      snapshot,
      id,
      compare,
      allocationMode: state.treeMode.wireName,
      includeScene: includeScene,
    );
  }

  Future<List<int>> progressionPath(int id) async {
    final report = state.report;
    final result = await nodeTooltip(id);
    if (state.report != report || state.busy) return const [];
    final path = NodePreview(tooltip: result).path;
    return path.firstOrNull == id ? List.unmodifiable(path.reversed) : const [];
  }

  Future<JsonMap> nodeTooltip(int id) async =>
      await _sharedNodeTooltip(id, compare: false) ??
      await withWorkbenchPreview(
        (client) =>
            client.call('pob_node_tooltip', {'id': id, 'compare': false}),
      );

  ({EngineTreePowerReader reader, EngineSnapshot snapshot})? get _sharedPower {
    if (_engineXmlBinding == null) return null;
    final Object? reader = engineSession.workshopReader;
    final snapshot = engineSession.state.snapshot;
    if (reader is EngineTreePowerReader &&
        reader.supportsTreePower &&
        snapshot != null) {
      return (reader: reader, snapshot: snapshot);
    }
    return null;
  }

  Future<List<JsonMap>>? readSharedPowerMetrics() {
    final power = _sharedPower;
    return power?.reader.readPowerMetrics(power.snapshot);
  }

  Stream<NodePowerUpdate>? watchSharedPower(NodePowerOptions options) {
    final power = _sharedPower;
    return power?.reader.watchTreePower(power.snapshot, options);
  }

  Future<Uint8List?> _readSharedTexture(TreeTextureReference reference) async =>
      engineSession.workshopReader?.readTreeTexture(reference);

  Future<Map<String, Uint8List>> loadTreeSceneImages(OriginalTreeScene scene) =>
      loadPreviewTreeSceneImages(scene, engine);

  Future<Map<String, Uint8List>> loadPreviewTreeSceneImages(
    OriginalTreeScene scene,
    WorkbenchClient client,
  ) => treeIcons.overlay(
    state.document!.tree!.withScene(scene),
    client,
    _componentSource,
  );

  bool get canRollback =>
      components.requiredComponents.isNotEmpty &&
      components.requiredComponents.every(
        components.store.previous.containsKey,
      );

  bool _lostThirdWeapon(WorkshopState next) =>
      next.treeMode == TreeAllocationMode.weaponThree &&
      state.report?.stats['WeaponSetLimit'] == 3 &&
      next.report?.stats['WeaponSetLimit'] != 3;

  void _update(WorkshopState next) {
    if (isClosed) return;
    final wasBusy = state.busy;
    if (_lostThirdWeapon(next)) {
      next = next.copyWith(treeMode: TreeAllocationMode.common);
    }
    emit(next);
    if (_engineBinding != null && _engineBinding != _currentEngineBinding) {
      final release = _managedEngine && _currentEngineBinding == null;
      _clearEngineBinding();
      if (release) unawaited(engineSession.disconnect());
    }
    _mcpEditor?.checkBuild();
    _watchOpenBuild();
    if (wasBusy && !next.busy) resumeBuildSync();
    if (!next.busy) _startTreeArtwork();
  }

  void addLog(String value) {
    final lines = [...state.log, value.trim()];
    _update(
      state.copyWith(
        log: lines.length > 120 ? lines.sublist(lines.length - 120) : lines,
      ),
    );
  }

  Future<void> _run(Future<void> Function() action) async {
    if (isClosed || state.busy) return;
    _update(
      state.copyWith(
        operation: (busy: true, error: null),
        clearSetupStage: true,
      ),
    );
    try {
      await action();
    } catch (failure) {
      if (failure is PobBuildSaveConflict) {
        _update(state.copyWith(library: _withEntry(failure.copy)));
      }
      final message = mcpErrorMessage(failure);
      _update(state.copyWith(operation: (busy: true, error: message)));
      addLog('Ошибка: $failure');
    } finally {
      _update(
        state.copyWith(
          operation: (busy: false, error: state.error),
          clearSetupStage: state.error == null,
        ),
      );
      _schedulePrimarySession();
    }
  }

  Future<void> initialize() async {
    if (_initialization != null) return;
    final loading = _initializeWorkspace();
    _initialization = loading;
    try {
      await loading;
    } finally {
      _initialization = null;
    }
  }

  Future<void> _initializeWorkspace() async {
    await _run(_loadWorkspace);
    if (!ready || state.error != null || _closing || isClosed) return;
    await _run(_resume);
  }

  Future<void> _loadWorkspace() async {
    await components.load();
    final builds = await _loadLibrary();
    final saved = !builds.skipSessionRecovery && await session.exists();
    final draft = await session.readDraft();
    _update(
      state.copyWith(
        sessionSaved: saved,
        library: builds,
        draft: state.draftEdited ? state.draft : (xml: draft, edited: false),
        status: ready ? 'Локальный движок готов.' : state.status,
      ),
    );
  }

  Future<LibraryState> _loadLibrary() async {
    try {
      final builds = await library.load();
      final shared = sharedLibrary;
      if (shared == null || shared.directory != null) return builds;
      final folder = components.requiredComponents.isEmpty
          ? Directory.fromUri(components.store.root.uri.resolve('builds/'))
          : await buildLocations.defaultWithoutWine();
      if (folder == null) return builds;
      await folder.create(recursive: true);
      return await shared.configure(folder.path);
    } on FileSystemException catch (error) {
      if (sharedLibrary == null) rethrow;
      addLog('Папка сборок недоступна: $error');
      return LibraryState(skipSessionRecovery: true);
    }
  }

  Future<void> selectPobBuildFolder(String folder) =>
      _run(() => _usePobBuildFolder(folder));

  Future<void> detectPobBuildFolder() => _run(() async {
    final live = await _liveBuildDirectory();
    if (live != null) {
      await _usePobBuildFolder(live);
      return;
    }
    if (sharedLibrary?.directory != null) return;
    final directory = await buildLocations.find();
    if (directory == null) {
      throw StateError(
        'Стандартная папка сборок не найдена. Выберите папку вручную.',
      );
    }
    await _usePobBuildFolder(directory);
    _update(state.copyWith(status: 'Подключена стандартная папка сборок'));
  });

  Future<String?> _liveBuildDirectory() async {
    if (!pobWindow.supported || !ready) return null;
    try {
      final directory = await pobWindow.buildDirectory(components.active);
      if (await Directory(directory).exists()) return directory;
      throw StateError('Выбранная папка сборок недоступна.');
    } catch (error) {
      if (buildFolderReady) rethrow;
      addLog('Не удалось получить папку через мост PoB: $error');
      return null;
    }
  }

  Future<void> _usePobBuildFolder(String folder) async {
    final shared = sharedLibrary;
    if (shared == null) return;
    await buildNotes.flushText();
    final previous = shared.directory;
    final builds = await shared.configure(folder);
    final changed = previous != shared.directory;
    final connected = workspaceConnected;
    _setSharedLibrary(builds, changingFolder: changed);
    if (changed && connected) await _resumeLibrary();
  }

  Future<void> refreshPobBuilds() => _run(() async {
    final shared = sharedLibrary;
    if (shared != null) {
      _setSharedLibrary(await shared.scan());
      requestBuildSync();
    }
  });

  void _setSharedLibrary(LibraryState scanned, {bool changingFolder = false}) {
    final opened = changingFolder || state.report == null
        ? null
        : state.library.active;
    final builds = opened == null
        ? scanned
        : LibraryState(
            entries: [
              opened,
              ...scanned.entries.where((entry) => entry.id != opened.id),
            ],
            activeId: opened.id,
            skipSessionRecovery: true,
          );
    _update(
      state.copyWith(
        library: builds,
        clearReport: changingFolder,
        sessionSaved: builds.active != null,
      ),
    );
    if (changingFolder) _clearHistory();
  }

  Future<void> prepareComponents() => _run(() async {
    if (!ready) {
      await _installFirstPair();
    }
    if (!luaReady) {
      _showSetupStage(WorkshopSetupStage.lua);
      await _resume();
      if (!luaReady) {
        throw const FormatException('Движок не вернул каталог классов');
      }
    }
  });

  Future<void> _installFirstPair() async {
    _showSetupStage(WorkshopSetupStage.releases);
    await _checkComponentReleases();
    await _installSelectedPair();
  }

  Future<void> _installSelectedPair({_ComponentValidation? validate}) =>
      components.installPair(
        state.releases,
        addLog,
        validate: validate,
        onStage: (stage) => _showSetupStage(switch (stage) {
          ComponentInstallStage.pob => WorkshopSetupStage.pob,
          ComponentInstallStage.mcp => WorkshopSetupStage.mcp,
          ComponentInstallStage.compatibility =>
            WorkshopSetupStage.compatibility,
        }),
      );

  void _showSetupStage(WorkshopSetupStage stage) =>
      _update(state.copyWith(setupStage: stage));

  bool get hasComponentUpdates => state.releases.entries.any(
    (entry) => components.needsInstall(entry.key, entry.value),
  );

  Future<void> checkUpdates() => _run(_checkComponentReleases);

  Future<void> _checkComponentReleases() async {
    final releases = components.availableReleases();
    _update(
      state.copyWith(releases: releases, status: 'Проверка выпусков завершена'),
    );
    addLog(state.status);
  }

  Future<void> updateComponents() => _runComponentChange(() async {
    if (!components.requiredComponents.every(state.releases.containsKey)) {
      await _checkComponentReleases();
    }
    await _changeComponentPair(
      (validate) =>
          components.installPair(state.releases, addLog, validate: validate),
      'Пара компонентов обновлена',
    );
  });

  Future<void> updatePobData(String tag) => _runComponentChange(() async {
    final release = Release(
      tag,
      '${Component.pob.url}/releases/tag/$tag',
      DateTime.now().toUtc(),
    );
    await _changeComponentPair(
      (validate) => components.installPair(
        {Component.pob: release},
        addLog,
        validate: validate,
      ),
      'Данные игры обновлены',
    );
  });

  Future<void> rollback() => _runComponentChange(
    () => _changeComponentPair(
      (validate) => components.rollback(validate: validate),
      'Предыдущая пара восстановлена и проверена через Go',
    ),
  );

  Future<void> selectMcpComponent(Component component, String commit) =>
      _runComponentChange(
        () => _changeComponentPair(
          (validate) =>
              components.selectInstalled(component, commit, validate: validate),
          'Установленная пара компонентов проверена и подключена',
        ),
      );

  Future<void> disconnectMcpEngine() async {
    await checkpoint();
    engine.onDisconnected = null;
    await engine.close();
    _update(
      state.copyWith(
        status: 'Движок отключён',
        operation: (busy: false, error: null),
      ),
    );
  }

  Future<void> Function(String text)? sharedNotesEditor(String id) {
    if (!hasSharedTree || state.library.activeId != id) return null;
    final epoch = _engineBindingEpoch;
    final source = engineSession.state.snapshot?.build?.xml;
    if (source == null) return null;
    var previous = PobBuildDocument(splitTreeProgression(source).xml).notes;
    return (text) async {
      final result = await _editSharedNotes(epoch, previous, text);
      if (!result.committed) throw StateError(result.error!);
      previous = text.replaceAll('\r\n', '\n');
    };
  }

  bool get canEditParty =>
      hasSharedTree &&
      workspaceConnected &&
      !state.busy &&
      state.document?.stale == false &&
      (_engineXmlBinding?.inputRevision ?? 0) > 0;

  PartyEditor? openPartyEditor() {
    final snapshot = engineSession.state.snapshot?.build;
    if (!canEditParty || snapshot == null) return null;
    final epoch = _engineBindingEpoch;
    return (
      effects: PobBuildDocument(snapshot.xml).partyEffects(),
      apply: (effects) => _editParty(epoch, snapshot.inputRevision, effects),
    );
  }

  Future<BuildEditResult> _editParty(
    int epoch,
    int inputRevision,
    Map<PartyEffect, String> effects,
  ) => _applyEngineEdit(
    epoch: epoch,
    expectedInput: inputRevision,
    staleMessage: _staleBuild,
    apply: (current) async {
      final (:xml, :progression) = splitTreeProgression(current.build!.xml);
      if (effects.keys.any((key) => key != PartyEffect.aura)) {
        throw const FormatException(
          'Поддерживаются только свойства ауры союзника.',
        );
      }
      final candidate = PobBuildDocument(xml).withPartyEffects(effects);
      await _withTemporaryWorkbench((client) async {
        await client.call('pob_import_xml', {'xml': candidate});
      });
      await _checkEngineFile(
        _engineXmlBinding ?? (throw StateError(_staleBuild)),
      );
      final source = _engineEditSource(
        inputRevision,
        epoch,
        _staleBuild,
      ).snapshot;
      return engineSession.replaceBuild(
        source,
        attachTreeProgression(candidate, progression),
        retryAfterCalculation: true,
      );
    },
  );

  Future<BuildEditResult> _editSharedNotes(
    int epoch,
    String previous,
    String text,
  ) => _applyEngineEdit(
    expectedInput: _engineXmlBinding?.inputRevision ?? 0,
    epoch: epoch,
    staleMessage: _staleBuild,
    apply: (current) {
      final (:xml, :progression) = splitTreeProgression(current.build!.xml);
      final document = PobBuildDocument(xml);
      if (document.notes != previous) {
        throw StateError('Заметки изменились. Откройте их заново.');
      }
      if (engineSession.supportsBuildNotes) {
        return engineSession.editBuildNotes(current, text);
      }
      return engineSession.replaceBuild(
        current,
        attachTreeProgression(document.withNotes(text), progression),
        retryAfterCalculation: true,
      );
    },
  );

  Future<void> writeMcpNotes(String id, String text) async {
    if (sharedNotesEditor(id) case final save?) {
      await save(text);
      return;
    }
    await _run(() async {
      await buildNotes.flushText();
      await buildNotes.readNotes(id);
      await buildNotes.saveNotes(id, text);
      await buildNotes.flushText();
      if (sharedLibrary case final shared?) {
        final disk = await shared.open(id);
        _seenBuildXml = disk.xml;
        _update(state.copyWith(library: _withEntry(disk.entry)));
      }
    });
  }

  Future<void> _runComponentChange(Future<void> Function() action) async {
    if (_closing || isClosed || state.busy) return;
    final pending = _run(action);
    _componentChange = pending;
    try {
      await pending;
    } finally {
      _componentChange = null;
    }
  }

  Future<void> _changeComponentPair(
    Future<void> Function(_ComponentValidation) change,
    String status,
  ) async {
    await _flushText();
    final xml = await _componentBuildXml();
    final candidate = _createEngine();
    var classes = <JsonMap>[];
    WorkshopDocument? document;
    try {
      await change((pair) async {
        await candidate.connect(pair);
        classes = await _readClasses(candidate);
        if (classes.isEmpty) {
          throw const FormatException('Движок не вернул каталог классов');
        }
        if (xml != null) {
          document = await _checkComponentBuild(candidate, xml);
        }
        if (!candidate.connected)
          throw StateError('Соединение с движком прервано');
      });
    } catch (_) {
      await _closeComponentEngine(candidate);
      rethrow;
    }
    if (classes.isEmpty) {
      await _closeComponentEngine(candidate);
      _update(state.copyWith(status: 'Пара компонентов уже актуальна'));
      return;
    }
    await _activateComponentEngine(candidate, classes, document, status);
  }

  Future<String?> _componentBuildXml() async {
    if (workspaceConnected && state.document?.stale == false)
      return _savedXml();
    if (state.library.activeId case final id?) {
      return splitTreeProgression(await library.read(id)).xml;
    }
    if (state.document == null) return null;
    return session.read();
  }

  Future<WorkshopDocument> _checkComponentBuild(
    WorkbenchClient candidate,
    String xml,
  ) async {
    await candidate.call('pob_import_xml', {'xml': xml});
    await _restoreTreeMode(candidate);
    final result = await candidate.call('pob_check_build');
    final report = parseBuildReport(result);
    final exported = PobBuildDocument(await candidate.exportBuildXml());
    if (exported.characterClass != PobBuildDocument(xml).characterClass) {
      throw StateError('Новая пара изменила класс открытой сборки');
    }
    final (:tree, :error) = await _readTree(candidate, includeScene: false);
    if (tree == null && state.document?.tree != null) throw StateError(error!);
    return (report: report, tree: tree, stale: false, treeError: error);
  }

  Future<void> _activateComponentEngine(
    WorkbenchClient candidate,
    List<JsonMap> classes,
    WorkshopDocument? document,
    String status,
  ) async {
    await _closeTradeSearch();
    if (hasSharedTree) {
      await _closeComponentEngine(candidate);
      catalogs.clear();
      _update(state.copyWith(classes: classes, status: status));
      addLog(status);
      return;
    }
    final previous = engine;
    previous.onDisconnected = null;
    _engine = candidate;
    candidate.onDisconnected = _lostConnection;
    _catalogs = GameCatalogRepository(
      candidate,
      withPreview: withWorkbenchPreview,
    );
    treeIcons.clear();
    _undoHistory.clear();
    _redoHistory.clear();
    _update(
      state.copyWith(
        classes: classes,
        document: document,
        history: (undo: 0, redo: 0),
        status: status,
      ),
    );
    if (!candidate.connected) _lostConnection(StateError('Движок завершился'));
    addLog(status);
    try {
      if (_mcpEditor?.remoteChanging != true) await _mcpEditor?.disable();
    } catch (error) {
      addLog('Не удалось отключить прежний редактор MCP: $error');
    }
    await _closeComponentEngine(previous);
    if (document != null && candidate.connected) {
      await _loadUpdatedTree(candidate, document, status);
    }
  }

  Future<void> _loadUpdatedTree(
    WorkbenchClient candidate,
    WorkshopDocument document,
    String status,
  ) async {
    final (:tree, :error) = await _readTree(candidate);
    if (!candidate.connected) return;
    _queueTreeArtwork(tree);
    _update(
      state.copyWith(
        document: (
          report: document.report,
          tree: tree ?? document.tree,
          stale: false,
          treeError: error,
        ),
        status: status,
      ),
    );
  }

  Future<void> _closeComponentEngine(WorkbenchClient client) async {
    try {
      await client.close();
    } catch (error) {
      addLog('Не удалось закрыть сессию Go: $error');
    }
  }

  Future<void> connect() => _run(_resume);

  Future<void> _resume() async {
    if (!ready) return;
    if (usesPrimaryEngine && sharedLibrary != null) {
      await _resumePrimaryBuild();
      return;
    }
    if (state.document != null) _markStale();
    await _connect();
    if (await _resumeLibrary(keepWorking: false)) return;
    if (sharedLibrary != null || state.library.skipSessionRecovery) return;
    if (await session.exists()) {
      await _loadXml(await session.read());
      await _readReport(
        target: LibraryState(entries: state.library.entries),
        title: 'Восстановленная сборка',
      );
      _clearHistory();
    }
  }

  Future<void> _resumePrimaryBuild() async {
    if (state.library.activeId case final id? when _opensPrimaryXml) {
      await _openBuild(id);
      return;
    }
    final connection = await _openPrimaryConnection('catalog');
    try {
      await _discoverWorkbenchTools(connection);
      final catalog = await _buildFactory(connection)
          .readOriginalCatalog({'kind': 'classes'});
      _update(
        state.copyWith(
          classes: _classEntries(catalog),
          status: 'Подключён PoB2Engine',
        ),
      );
    } finally {
      await connection.close();
    }
  }

  Future<bool> _resumeLibrary({bool keepWorking = true}) async {
    final active = state.library.active;
    if (active == null) return false;
    try {
      await _openBuild(active.id, keepWorking: keepWorking);
      return true;
    } catch (error) {
      if (_opensPrimaryXml) rethrow;
      addLog(
        'Не удалось открыть последнюю сборку, проверяем копию восстановления: $error',
      );
      return false;
    }
  }

  Future<void> _connect() async {
    _update(state.copyWith(classes: []));
    engine.onDisconnected = _lostConnection;
    await _closeTradeSearch();
    await engine.connect(components.active);
    catalogs.clear();
    final classes = await _readClasses(engine);
    _update(state.copyWith(classes: classes, status: 'Подключён PoB2Engine'));
    addLog(state.status);
  }

  Future<void> _discoverWorkbenchTools(EngineConnection connection) async {
    if (connection case final EngineBuildFactory factory
        when factory.workbenchTools.isNotEmpty) {
      engine.tools = factory.workbenchTools;
      return;
    }
    if (engine.tools.isNotEmpty) return;
    engine.tools = await _withTemporaryWorkbench(
      (client) async => client.tools,
    );
  }

  Future<void> _releaseLocalWorkbench() async {
    if (!engine.connected) return;
    final tools = engine.tools;
    engine.onDisconnected = null;
    await _closeComponentEngine(engine);
    engine.tools = tools;
  }

  Future<bool> loadClasses() async {
    if (state.classes.isNotEmpty) return true;
    await _run(() async {
      final classes = _opensPrimaryXml
          ? _classEntries(await _readOriginalCatalog({'kind': 'classes'}))
          : await withWorkbenchPreview(_readClasses);
      _update(state.copyWith(classes: classes));
    });
    return state.classes.isNotEmpty;
  }

  Future<List<JsonMap>> loadNewBuildClasses() async {
    if (!_opensPrimaryXml)
      return await loadClasses() ? state.classes : const [];
    var classes = const <JsonMap>[];
    await _run(() async {
      final connection = await _openPrimaryConnection('catalog');
      try {
        classes = await _buildFactory(connection).readBuildClasses();
      } finally {
        await connection.close();
      }
    });
    return classes;
  }

  Future<EngineConnection> _openPrimaryConnection(String id) =>
      (_openEngineSession ?? EngineSessionClient.open)(_primaryOptions(id));

  EngineBuildFactory _buildFactory(EngineConnection connection) =>
      switch (connection) {
        final EngineBuildFactory factory => factory,
        _ => throw StateError(
          'Движок не предоставляет создание сборок общей сессии',
        ),
      };

  Future<JsonMap> _readOriginalCatalog(JsonMap arguments) async {
    final connection = await _openPrimaryConnection('catalog');
    try {
      return await _buildFactory(connection).readOriginalCatalog(arguments);
    } finally {
      await connection.close();
    }
  }

  Future<List<JsonMap>> _readClasses(WorkbenchClient client) async =>
      _classEntries(await client.call('pob_catalog', {'kind': 'classes'}));

  List<JsonMap> _classEntries(JsonMap result) => switch (result) {
    {'entries': final List<dynamic> entries} =>
      entries.map(_classEntry).toList(),
    _ => throw const FormatException('Движок не вернул каталог классов'),
  };

  void _lostConnection(Object error) {
    if (isClosed) return;
    _markStale();
    _update(
      state.copyWith(
        classes: [],
        status: 'Соединение с движком прервано',
        operation: (busy: state.busy, error: '$error'),
      ),
    );
  }

  Map<String, dynamic> _classEntry(dynamic value) => switch (value) {
    final Map<String, dynamic> entry => Map.unmodifiable(entry),
    _ => throw const FormatException('Неверная запись каталога Go'),
  };

  Future<void> doctor() => _run(() async {
    final result = await components.doctor();
    if (result['status'] == 'degraded') {
      throw StateError(
        (result['issues'] as List?)?.join(', ') ?? 'Проверьте пакет данных',
      );
    }
    final data = result['data_id'];
    _update(
      state.copyWith(
        status: data != null
            ? 'Движок отвечает · $data'
            : 'Движок отвечает · ${result['classes']} классов · совместимость проверена',
      ),
    );
    addLog(state.status);
  });

  Future<void> importXml(String xml) => _run(() => _importCopy(xml));

  Future<void> importShareCode(String code) =>
      _run(() async => _importCopy(await decodePobShareCode(code)));

  Future<void> importShareLink(String link) => _run(() async {
    final code = await _shareLinks.download(link);
    await _importCopy(await decodePobShareCode(code));
  });

  Future<void> copyShareCode(Future<void> Function(String) write) =>
      _run(() async {
        if (state.report == null) return;
        await _flushText();
        await write(await encodePobShareCode(await _savedXml()));
        _update(state.copyWith(status: 'Код сборки скопирован'));
      });

  Future<void> importFromPob() => _run(() async {
    final xml = await pobWindow.readXml(components.active);
    await _importCopy(xml);
  });

  Future<void> importPobCharacter(String name) => _run(() async {
    if (!_opensPrimaryXml && !engine.tools.contains('pob_import_character')) {
      throw StateError('Обновите MCP в разделе «Компоненты».');
    }
    final character = await pobWindow.readCharacter(components.active, name);
    if (_opensPrimaryXml) {
      await _openPrimaryBuild(
        target: LibraryState(entries: state.library.entries),
        title: name,
        create: (connection, id, requestId) =>
            _buildFactory(connection)
                .importCharacter(id, name, requestId, character),
      );
      return;
    }
    await _switchBuild(
      () async {
        await engine.call('pob_import_character', {'character': character});
        await _restoreTreeMode();
      },
      target: LibraryState(entries: state.library.entries),
      title: name,
    );
  });

  Future<void> _importCopy(
    String xml, {
    String title = 'Импортированная сборка',
  }) {
    final target = LibraryState(entries: state.library.entries);
    return _opensPrimaryXml
        ? _openPrimaryXml(xml, target: target, title: title)
        : _switchXml(xml, target: target, title: title);
  }

  Future<void> openXmlFile() => _run(() async {
    final selected = await files.open();
    if (selected == null) return;
    if (sharedLibrary?.idForPath(selected.path) case final id?) {
      await _openBuild(id);
      return;
    }
    await _importCopy(selected.xml, title: selected.title);
  });

  Future<void> saveXmlFile() => _run(() async {
    if (state.report == null) return;
    await _flushText();
    final path = await files.save(
      await _exportedXml(),
      state.library.active?.title ?? state.report!.name,
      beforeSave: sharedLibrary?.checkExport,
    );
    if (path != null) _update(state.copyWith(status: 'XML сохранён'));
  });

  Future<void> createBuild(
    int classId,
    int level, {
    String name = 'Новая сборка',
    String? league,
  }) => _run(
    () => _createBuild({
      'name': name,
      'classId': classId,
      'level': level,
    }, league: league),
  );

  Future<void> _createBuild(JsonMap arguments, {String? league}) =>
      _opensPrimaryXml
      ? _createPrimaryBuild(arguments, league: league)
      : _switchBuild(
          () async {
            await engine.call('pob_create_build', arguments);
            await _restoreTreeMode();
          },
          target: LibraryState(entries: state.library.entries),
          title: arguments['name'] as String?,
          league: league,
        );

  Future<void> _createPrimaryBuild(JsonMap arguments, {String? league}) {
    final title = arguments['name'] as String? ?? 'Новая сборка';
    return _openPrimaryBuild(
      target: LibraryState(entries: state.library.entries),
      title: title,
      league: league,
      create: (connection, id, requestId) => _buildFactory(connection)
          .createBuild(
            id,
            title,
            requestId,
            classId: arguments['classId'] as int?,
            level: arguments['level'] as int? ?? 1,
          ),
    );
  }

  Future<void> refreshReport() => _run(() async {
    if (state.report == null) return;
    if (_confirmedSharedSnapshot case final snapshot?) {
      await _readReport(snapshot: snapshot, persist: false);
      return;
    }
    _markStale();
    await _readReport(persist: sharedLibrary == null);
  });

  Future<void> restoreSession() => _run(() async {
    if (sharedLibrary != null) {
      await _resumeLibrary();
      return;
    }
    if (state.library.skipSessionRecovery) return;
    await _switchBuild(
      () async => _loadXml(await session.read()),
      target: state.library,
    );
  });

  Future<({BuildReport report, String xml})> _readResult([
    EngineSnapshot? snapshot,
  ]) async {
    if (snapshot != null) {
      return (
        report: await _readConfirmedReport(snapshot),
        xml: snapshot.build!.xml,
      );
    }
    final result = await engine.call('pob_check_build');
    final report = parseBuildReport(result);
    return (report: report, xml: await engine.exportBuildXml());
  }

  Future<BuildReport> _readConfirmedReport(EngineSnapshot snapshot) async {
    final reader = engineSession.workshopReader;
    final report = await reader?.readReport(snapshot);
    if (report != null) return report;
    final latest = engineSession.state.snapshot;
    if (latest?.build != null &&
        latest!.revision > snapshot.revision &&
        _buildVersion(latest) == _buildVersion(snapshot)) {
      final refreshed = await reader?.readReport(latest);
      if (refreshed != null) return refreshed;
    }
    throw StateError(_staleBuild);
  }

  Future<void> _readReport({
    LibraryState? target,
    String? title,
    String? league,
    bool persist = true,
    String? savedXml,
    String? expectedXml,
    TreeProgressionTransfer? progression,
    TreeProgressionKey? progressionSource,
    EngineSnapshot? snapshot,
    bool backgroundTree = false,
  }) async {
    final (:report, :xml) = await _readResult(snapshot);
    final validateProgression = progression != null && expectedXml == null;
    final active = target ?? state.library;
    final readTree = _needsTreeGeometry(
      active,
      validateProgression,
      backgroundTree: backgroundTree,
    );
    final (:tree, :error) = readTree
        ? await _readWorkshopTree(snapshot)
        : (tree: null, error: null);
    if (validateProgression) {
      _checkProgression(progression, report, tree);
    }
    final builds = persist
        ? await _saveBuild(
            active,
            report,
            savedXml ?? attachTreeProgression(xml, progression),
            title: title,
            league: league,
            progressionSource: progressionSource,
            expectedXml: expectedXml,
          )
        : active;
    if ((progression, builds.activeId) case (final plan?, final id?)) {
      await _restoreProgression(plan, id, fromEngine: expectedXml != null);
    }
    final saved = sharedLibrary != null
        ? builds.active != null
        : await _saveRecovery(xml);
    _publishReadReport(
      report,
      builds,
      saved,
      (tree: tree, error: error),
      deferred: readTree ? null : snapshot,
      backgroundTree: backgroundTree,
    );
  }

  void _publishReadReport(
    BuildReport report,
    LibraryState builds,
    bool saved,
    ({TreeGeometry? tree, String? error}) geometry, {
    required EngineSnapshot? deferred,
    required bool backgroundTree,
  }) {
    _deferredTreeSnapshot = deferred;
    final pending = _deferredApplyTree = switch ((backgroundTree, deferred)) {
      (true, final snapshot?) => (
        report: report,
        snapshot: snapshot,
        epoch: _engineBindingEpoch,
      ),
      _ => null,
    };
    _queueTreeArtwork(geometry.tree);
    final tree = pending == null ? geometry.tree : state.document?.tree;
    _update(
      state.copyWith(
        document: (
          report: report,
          tree: tree,
          stale: _restoringEngineReport,
          treeError: geometry.error,
        ),
        library: builds,
        sessionSaved: saved,
        status: _restoringEngineReport
            ? state.status
            : 'Сборка рассчитана на Go · частичный результат',
      ),
    );
    // Проверка встроенного плана тоже загружает дерево, минуя requestTree().
    if (geometry.tree != null) _requestedTreeBuild = _currentEngineBinding;
    addLog(state.status);
    if (pending != null) unawaited(requestTree());
  }

  bool _needsTreeGeometry(
    LibraryState active,
    bool validateProgression, {
    required bool backgroundTree,
  }) =>
      validateProgression ||
      !backgroundTree &&
          (!deferTree ||
              (_requestedTreeBuild != null &&
                  _requestedTreeBuild == _currentEngineBinding &&
                  active.activeId == state.library.activeId));

  Future<LibraryState> _saveBuild(
    LibraryState target,
    BuildReport report,
    String xml, {
    String? title,
    String? league,
    TreeProgressionKey? progressionSource,
    String? expectedXml,
  }) async {
    final epoch = _engineBindingEpoch;
    final builds = await switch (sharedLibrary) {
      final shared? => shared.save(
        target,
        report,
        xml,
        title: title,
        league: league,
        progressionSource: progressionSource,
        expectedXml: expectedXml,
      ),
      null => library.save(target, report, xml, title: title, league: league),
    };
    if (sharedLibrary != null && target.activeId == null) _seenBuildXml = xml;
    if (title != null) _followEngineRename(target, builds, epoch);
    return builds;
  }

  void _followEngineRename(LibraryState before, LibraryState after, int epoch) {
    final binding = _engineBinding;
    if (binding == null ||
        epoch != _engineBindingEpoch ||
        binding != _currentEngineBinding ||
        before.activeId != binding.id ||
        after.activeId == null)
      return;
    _engineBinding = (folder: binding.folder, id: after.activeId!);
    if (_managedEngine) _primaryAttempt = _engineBinding;
    _followEngineFileRevision(before, after);
  }

  void _followEngineFileRevision(LibraryState before, LibraryState after) {
    final binding = _engineXmlBinding;
    final revision = after.active?.revision;
    if (binding == null ||
        revision == null ||
        before.active?.revision != binding.libraryRevision) {
      return;
    }
    _engineXmlBinding = (
      inputRevision: binding.inputRevision,
      libraryRevision: revision,
      fileXml: binding.fileXml,
    );
  }

  Future<void> _restoreProgression(
    TreeProgressionTransfer plan,
    String id, {
    required bool fromEngine,
  }) {
    final key = _progressionKey(id, plan.version, plan.characterClass);
    final repository = progressionRepository(key);
    return fromEngine
        ? repository.restoreFromSnapshot(plan.steps)
        : repository.restoreIfMissing(plan.steps);
  }

  void _checkProgression(
    TreeProgressionTransfer plan,
    BuildReport report,
    TreeGeometry? tree,
  ) {
    if (plan.characterClass != report.characterClass ||
        (tree != null &&
            GameVersion.progressionVersion(tree.version) !=
                GameVersion.progressionVersion(plan.version))) {
      throw const FormatException('Некорректный план прокачки');
    }
  }

  Future<bool> _saveRecovery(String xml) async {
    try {
      await session.save(xml);
      return true;
    } catch (error) {
      reportPersistenceError(
        'Сборка сохранена в библиотеке, но копия восстановления недоступна: $error',
      );
      return false;
    }
  }

  Future<({TreeGeometry? tree, String? error})> _readWorkshopTree(
    EngineSnapshot? snapshot, {
    bool includeScene = true,
  }) async {
    if (snapshot == null) {
      return _readTree(engine, includeScene: includeScene);
    }
    final geometry = await engineSession.workshopReader?.readTree(
      snapshot,
      includeScene: includeScene,
    );
    return (
      tree: geometry,
      error: geometry == null ? _staleTreeGeometry : null,
    );
  }

  Future<({TreeGeometry? tree, String? error})> _readTree(
    WorkbenchClient client, {
    bool includeScene = true,
  }) async {
    if (!client.tools.contains('pob_get_tree'))
      return (
        tree: null,
        error: 'Для дерева нужен MCP 0.5.0. Обновите компонент MCP.',
      );
    try {
      final tree = TreeGeometry.fromJson(
        await client.call('pob_get_tree', {
          if (includeScene && client.tools.contains('pob_tree_textures'))
            'includeScene': true,
        }),
      );
      return (tree: tree, error: null);
    } catch (error) {
      return (tree: null, error: 'Дерево недоступно: $error');
    }
  }

  bool _canLoadTreeArtwork(TreeGeometry tree, WorkbenchClient client) =>
      !_closing &&
      !isClosed &&
      !state.busy &&
      ready &&
      workspaceConnected &&
      identical(client, engine) &&
      state.document?.stale == false &&
      identical(_pendingTreeArtwork?.tree, tree) &&
      identical(state.document?.tree?.nodes, tree.nodes);

  void _queueTreeArtwork(
    TreeGeometry? tree, {
    EngineSnapshot? snapshot,
    bool needsScene = false,
  }) {
    _pendingTreeArtwork =
        tree == null ||
            tree.version == GameVersion.tree && tree.original == null
        ? null
        : (tree: tree, snapshot: snapshot, needsScene: needsScene);
  }

  void _startTreeArtwork() {
    final request = _pendingTreeArtwork;
    final client = engine;
    if (request == null ||
        _treeArtworkLoad != null ||
        !_canLoadTreeArtwork(request.tree, client)) {
      return;
    }
    final source = _componentSource;
    _treeArtworkLoad = Future<void>(() async {
      try {
        final tree = await _treeWithScene(request);
        await _loadTreeArtwork(request.tree, tree, client, source);
      } finally {
        _treeArtworkLoad = null;
        _startTreeArtwork();
      }
    });
  }

  Future<TreeGeometry> _treeWithScene(_TreeArtworkRequest request) async {
    if (!request.needsScene) return request.tree;
    final latest = engineSession.state.snapshot;
    final initial = request.snapshot;
    final snapshot =
        initial != null &&
            latest?.sessionId == initial.sessionId &&
            latest?.build?.inputRevision == initial.build?.inputRevision
        ? latest
        : initial;
    final (tree: fullTree, :error) = await _readDeferredTree(
      snapshot,
      includeScene: true,
    );
    if ((fullTree?.version == request.tree.version, fullTree?.original) case (
      true,
      final scene?,
    )) {
      return request.tree.withScene(scene);
    }
    return error == null ? request.tree : request.tree.withIcons({}, error);
  }

  Future<void> requestTree() async {
    final report = state.report;
    if (report == null) return;
    final running = _treeRead;
    if (identical(running?.report, report)) return running!.future;
    final reading = _readRequestedTree(report);
    _treeRead = (report: report, future: reading);
    try {
      await reading;
    } finally {
      if (_treeRead?.future == reading) _treeRead = null;
    }
  }

  bool _canReadTree(BuildReport report, EngineBindingKey? key) =>
      !_closing &&
      !isClosed &&
      key == _currentEngineBinding &&
      identical(state.report, report) &&
      state.document?.stale == false;

  Future<void> _readRequestedTree(BuildReport report) async {
    final key = _currentEngineBinding;
    final applied = _deferredApplyTree;
    await _waitForWorkshop();
    if (applied case final request? when identical(request.report, report)) {
      await _readAppliedTree(request, key);
      return;
    }
    if (!_canReadTree(report, key)) return;

    final document = state.document!;
    _requestedTreeBuild = key;
    if (document.tree != null || document.treeError != null) return;

    final snapshot = _deferredTreeSnapshot;
    final (:tree, :error) = await _readDeferredTree(
      snapshot,
      includeScene: false,
    );
    await _waitForWorkshop();
    if (!_canReadTree(report, key)) return;
    _queueTreeArtwork(tree, snapshot: snapshot, needsScene: true);
    _publishTreeGeometry(tree, error);
  }

  Future<void> _readAppliedTree(
    _ApplyTreeRequest request,
    EngineBindingKey? key,
  ) async {
    final snapshot = _applyTreeSnapshot(request, key);
    if (snapshot == null) {
      _failAppliedTree(request, _staleTreeGeometry);
      return;
    }
    _requestedTreeBuild = key;
    final (:tree, :error) = await _readDeferredTree(
      snapshot,
      includeScene: true,
    );
    await _waitForWorkshop();
    if (_applyTreeSnapshot(request, key) == null) {
      _failAppliedTree(request, _staleTreeGeometry);
      return;
    }
    if (tree == null) {
      _failAppliedTree(request, error ?? 'Дерево недоступно');
      return;
    }
    _deferredApplyTree = null;
    _deferredTreeSnapshot = null;
    _queueTreeArtwork(tree);
    _publishTreeGeometry(tree, error);
  }

  void _failAppliedTree(_ApplyTreeRequest request, String error) {
    if (_deferredApplyTree != request) return;
    _deferredApplyTree = null;
    _deferredTreeSnapshot = null;
    if (_closing || isClosed || !identical(state.report, request.report)) {
      return;
    }
    _publishTreeGeometry(state.document?.tree, error);
  }

  EngineSnapshot? _applyTreeSnapshot(
    _ApplyTreeRequest request,
    EngineBindingKey? key,
  ) {
    final initial = request.snapshot;
    final input = initial.build!.inputRevision;
    if (_deferredApplyTree != request ||
        !_canReadTree(request.report, key) ||
        request.epoch != _engineBindingEpoch ||
        input != _engineXmlBinding?.inputRevision) {
      return null;
    }
    final latest = engineSession.state.snapshot;
    if (latest == null || latest.sessionId != initial.sessionId) return null;
    final latestInput = latest.build?.inputRevision ?? 0;
    if (latestInput > input) return null;
    return latestInput == input && latest.revision >= initial.revision
        ? latest
        : initial;
  }

  void _publishTreeGeometry(TreeGeometry? tree, String? error) {
    final document = state.document!;
    _update(
      state.copyWith(
        document: (
          report: document.report,
          tree: tree,
          stale: document.stale,
          treeError: error,
        ),
      ),
    );
  }

  Future<({TreeGeometry? tree, String? error})> _readDeferredTree(
    EngineSnapshot? snapshot, {
    required bool includeScene,
  }) async {
    try {
      return await _readWorkshopTree(snapshot, includeScene: includeScene);
    } catch (error) {
      return (tree: null, error: 'Дерево недоступно: $error');
    }
  }

  Future<void> _waitForWorkshop() async {
    while (!_closing && !isClosed && state.busy) {
      await stream.firstWhere((state) => !state.busy, orElse: () => state);
    }
  }

  // Проверки оформления ждут и загрузку, и её паузы на операции редактора.
  Future<void> waitForTreeArtwork() async {
    await _waitForWorkshop();
    await requestTree();
    while (!_closing && !isClosed) {
      await _waitForWorkshop();
      _startTreeArtwork();
      final pending = _treeArtworkLoad;
      if (pending == null) return;
      await pending;
    }
  }

  Future<void> _loadTreeArtwork(
    TreeGeometry currentTree,
    TreeGeometry tree,
    WorkbenchClient client,
    String source,
  ) async {
    bool current() => _canLoadTreeArtwork(currentTree, client);
    if (!current()) return;
    final viewport = _treeViewport;
    Future<TreeGeometry> load(WorkbenchClient assets) => treeIcons.load(
      tree,
      assets,
      source,
      canContinue: current,
      viewport: identical(viewport?.nodes, tree.nodes) ? viewport?.area : null,
      onVisible: (partial) {
        if (current()) _publishTreeArtwork(partial);
      },
    );
    final loaded = tree.iconError != null
        ? tree
        : await _loadArtworkSource(tree, client, load);
    if (!current() || identical(loaded, currentTree)) return;
    _pendingTreeArtwork = null;
    _publishTreeArtwork(loaded);
  }

  Future<TreeGeometry> _loadArtworkSource(
    TreeGeometry tree,
    WorkbenchClient client,
    Future<TreeGeometry> Function(WorkbenchClient) load,
  ) async {
    try {
      return hasSharedTree && tree.original?.assetId == null
          ? await withWorkbenchPreview(load)
          : await load(client);
    } catch (error) {
      return tree.withIcons(tree.icons, 'Часть иконок недоступна: $error');
    }
  }

  void _publishTreeArtwork(TreeGeometry loaded) {
    final document = state.document!;
    _update(
      state.copyWith(
        document: (
          report: document.report,
          tree: loaded,
          stale: document.stale,
          treeError: document.treeError,
        ),
      ),
    );
  }

  void _markStale() => _setReportStale(true);

  void _setReportStale(bool stale, {String? status}) {
    if (state.document case final document?) {
      _update(
        state.copyWith(
          status: status,
          document: _withStaleReport(document, stale),
        ),
      );
    }
  }

  WorkshopDocument _withStaleReport(WorkshopDocument document, bool stale) => (
    report: document.report,
    tree: document.tree,
    stale: stale,
    treeError: document.treeError,
  );

  Future<void> openBuild(String id) => _run(() => _openBuild(id));

  Future<void> _openBuild(String id, {bool keepWorking = true}) async {
    final shared = sharedLibrary;
    if (shared != null) {
      await _openShared(
        shared,
        await shared.open(id),
        keepWorking: keepWorking,
      );
      return;
    }
    final xml = await library.read(id);
    await _switchXml(
      xml,
      target: LibraryState(entries: state.library.entries, activeId: id),
      keepWorking: keepWorking,
    );
  }

  LibraryState _withEntry(LibraryEntry entry, {String? activeId}) =>
      LibraryState(
        entries: [
          entry,
          ...state.library.entries.where((item) => item.id != entry.id),
        ],
        activeId: activeId ?? state.library.activeId,
        skipSessionRecovery: true,
      );

  Future<void> _openShared(
    PobBuildLibrary shared,
    PobBuildVersion disk, {
    bool automatic = false,
    bool keepWorking = true,
  }) async {
    await _flushText();
    final copy = await shared.preserveLocal(disk);
    disk = await shared.open(disk.entry.id);
    if (copy != null) _update(state.copyWith(library: _withEntry(copy)));
    final target = _withEntry(disk.entry, activeId: disk.entry.id);
    if (_opensPrimaryXml) {
      await _openPrimaryXml(
        disk.xml,
        target: target,
        title: disk.entry.title,
        disk: disk,
      );
    } else {
      await _openLocalXml(shared, disk, target, automatic, keepWorking);
    }
    if (automatic) {
      _update(state.copyWith(status: 'Сборка обновлена'));
    }
    if (copy != null) {
      final message = 'Правки PoB II сохранены отдельно: ${copy.title}';
      _update(state.copyWith(status: message));
      addLog(message);
    }
  }

  Future<void> _openPrimaryXml(
    String source, {
    required LibraryState target,
    required String title,
    String? league,
    PobBuildVersion? disk,
  }) => _openPrimaryBuild(
    target: target,
    title: title,
    league: league,
    disk: disk,
    create: (connection, id, requestId) =>
        connection.create(id, title, requestId, xml: source),
  );

  Future<void> _openPrimaryBuild({
    required LibraryState target,
    required String title,
    required Future<EngineSnapshot> Function(EngineConnection, String, String)
    create,
    String? league,
    PobBuildVersion? disk,
  }) async {
    await _flushText();
    final shared = sharedLibrary!;
    final folder = shared.directory!;
    final epoch = _engineBindingEpoch;
    final saved = disk == null
        ? null
        : await _ensurePrimaryBinding(shared, (
            folder: folder,
            id: disk.entry.id,
          ), disk);
    final sessionId = saved?.sessionId ?? 'build-${engineRequestId()}';
    late EngineSnapshot opened;
    late _PrimaryXmlRead read;
    late LibraryState builds;
    late String fileXml;
    await engineSession.connectPrepared(
      _primaryOptions(sessionId),
      (connection) async {
        _checkPrimaryEpoch(epoch);
        final loaded = saved == null
            ? (
                snapshot: await create(
                  connection,
                  sessionId,
                  engineRequestId(),
                ),
                keepDisk: false,
              )
            : await _restorePrimarySession(connection, saved, disk!, epoch);
        opened = loaded.snapshot;
        read = await _readPrimaryXml(connection, opened, target);
        await _discoverWorkbenchTools(connection);
        _checkPrimaryEpoch(epoch);
        fileXml = loaded.keepDisk ? disk!.xml : opened.build!.xml;
        builds = await _saveOpenedPrimaryXml(
          target,
          read,
          fileXml,
          title: disk == null ? title : opened.buildName,
          league: league,
          disk: disk,
          keepDisk: loaded.keepDisk,
        );
        return opened;
      },
      (snapshot) =>
          _activatePrimaryXml(snapshot, builds, read, fileXml, folder),
    );
    await _releaseLocalWorkbench();
    await _checkpointPrimarySession(opened, fileXml);
  }

  Future<_PrimaryXmlRead> _readPrimaryXml(
    EngineConnection connection,
    EngineSnapshot snapshot,
    LibraryState target,
  ) async {
    final build = snapshot.build;
    if (build == null) throw StateError(_missingEngineXml);
    if (connection is! EngineWorkshopReader) {
      throw StateError('Движок не предоставляет отчёт общей сессии');
    }
    final reader = connection as EngineWorkshopReader;
    final report = await reader.readReport(snapshot);
    if (report == null) throw StateError(_staleBuild);
    final progression = splitTreeProgression(build.xml).progression;
    final readTree = _needsTreeGeometry(
      target,
      progression != null,
      backgroundTree: false,
    );
    final tree = readTree ? await reader.readTree(snapshot) : null;
    if (progression != null) _checkProgression(progression, report, tree);
    return (report: report, tree: tree, progression: progression);
  }

  Future<LibraryState> _saveOpenedPrimaryXml(
    LibraryState target,
    _PrimaryXmlRead read,
    String fileXml, {
    required String title,
    String? league,
    required PobBuildVersion? disk,
    required bool keepDisk,
  }) async {
    final builds = keepDisk
        ? await _activateUnchangedFile(target, disk!)
        : await _saveBuild(
            target,
            read.report,
            fileXml,
            title: title,
            league: league,
            expectedXml: disk?.xml,
          );
    if (read.progression case final plan?) {
      await _restoreProgression(
        plan,
        builds.activeId!,
        fromEngine: disk != null,
      );
    } else if (disk != null && !keepDisk) {
      await _clearMissingProgression(disk.xml, builds.activeId);
    }
    return builds;
  }

  Future<LibraryState> _activateUnchangedFile(
    LibraryState target,
    PobBuildVersion disk,
  ) async {
    await _checkBuildFile(disk.entry, xml: disk.xml);
    await sharedLibrary!.activate(disk.entry.id);
    return target;
  }

  void _activatePrimaryXml(
    EngineSnapshot snapshot,
    LibraryState builds,
    _PrimaryXmlRead read,
    String fileXml,
    String folder,
  ) {
    _clearEngineBinding();
    _managedEngine = true;
    _engineBinding = _primaryAttempt = (folder: folder, id: builds.activeId!);
    _engineXmlBinding = (
      inputRevision: snapshot.build!.inputRevision,
      libraryRevision: builds.active!.revision!,
      fileXml: fileXml,
    );
    _seenBuildXml = fileXml;
    _publishReadReport(
      read.report,
      builds,
      true,
      (tree: read.tree, error: null),
      deferred: read.tree == null ? snapshot : null,
      backgroundTree: false,
    );
    _clearHistory();
  }

  Future<void> _openLocalXml(
    PobBuildLibrary shared,
    PobBuildVersion disk,
    LibraryState target,
    bool automatic,
    bool keepWorking,
  ) async {
    _seenBuildXml = disk.xml;
    if (automatic && disk.entry.revision == state.library.active?.revision) {
      return;
    }
    await _switchXml(
      disk.xml,
      target: target,
      persist: false,
      keepWorking: keepWorking,
    );
    await shared.activate(disk.entry.id);
  }

  void _watchOpenBuild() {
    if (_closing) return;
    final shared = sharedLibrary;
    final directory = shared?.directory;
    final id = state.library.activeId;
    final target = state.report == null || directory == null || id == null
        ? null
        : (directory: directory, id: id);
    if (target == _watchedBuild) return;
    unawaited(_buildChanges?.cancel());
    _buildChangeDelay?.cancel();
    _watchedBuild = target;
    _buildChanges = target == null
        ? null
        : shared!
              .watchBuild(target.id)
              .listen((_) => requestBuildSync(), onError: (Object _) {});
    if (target != null) requestBuildSync();
  }

  void requestBuildSync() {
    if (_watchedBuild == null) return;
    _buildSyncPending = true;
    resumeBuildSync();
  }

  void resumeBuildSync() {
    if (!_buildSyncPending || _buildSync != null || !_canSyncBuild) return;
    _buildChangeDelay?.cancel();
    _buildChangeDelay = Timer(
      const Duration(milliseconds: 120),
      () => unawaited(syncOpenBuild()),
    );
  }

  bool get _canSyncBuild =>
      !_closing &&
      !isClosed &&
      !state.busy &&
      workspaceConnected &&
      state.report != null &&
      modalOpen?.call() != true;

  Future<void> syncOpenBuild() async {
    final shared = sharedLibrary;
    final active = state.library.active;
    if (shared == null || active == null) return;
    _buildSyncPending = true;
    if (_buildSync != null || !_canSyncBuild) return;
    _buildSyncPending = false;
    _buildChangeDelay?.cancel();
    final sync = _buildSync = Completer<void>();
    try {
      final disk = await shared.changed(active.id, _seenBuildXml);
      if (disk == null) return;
      if (!_canSyncBuild || state.library.active != active) {
        _buildSyncPending = true;
        return;
      }
      await _run(() => _openShared(shared, disk, automatic: true));
    } finally {
      _buildSync = null;
      sync.complete();
      resumeBuildSync();
    }
  }

  Future<void> updateBuildCard(
    String id,
    BuildCardAppearance appearance, {
    String? title,
  }) {
    if (title == null) return _run(() => _storeBuildAppearance(id, appearance));
    if (id != state.library.activeId || state.report == null) {
      return _run(() => _renameSavedCard(id, title, appearance));
    }
    if (hasSharedTree) return _renameSharedBuild(title, appearance: appearance);
    if (_engineBinding == null) {
      return _renameLocalBuild(title, appearance: appearance);
    }
    return _renameBoundCard(title, appearance);
  }

  Future<void> _renameSavedCard(
    String id,
    String title,
    BuildCardAppearance appearance,
  ) async {
    await _flushText();
    final (:builds, :entry) = await library.renameSaved(
      state.library,
      id,
      title,
    );
    _update(state.copyWith(library: builds));
    await _storeBuildAppearance(entry.id, appearance);
  }

  Future<void> _renameBoundCard(
    String title,
    BuildCardAppearance appearance,
  ) async {
    if (state.busy || isClosed) return;
    final epoch = _engineBindingEpoch;
    await renameBuild(title);
    if (state.error != null) return;
    await engineSession.waitForSnapshot();
    final active = state.library.active;
    if (epoch != _engineBindingEpoch || active == null || state.error != null) {
      return;
    }
    await _run(() => _storeBuildAppearance(active.id, appearance));
  }

  Future<void> _storeBuildAppearance(
    String id,
    BuildCardAppearance? appearance,
  ) async {
    if (appearance == null ||
        state.library.requireEntry(id).appearance == appearance) {
      return;
    }
    final builds = await library.updateAppearance(
      state.library,
      id,
      appearance,
    );
    _update(state.copyWith(library: builds));
  }

  Future<void> deleteBuild(String id) => _run(() async {
    await _flushText();
    final removedActive = state.library.activeId == id;
    final builds = await library.remove(state.library, id);
    _update(
      state.copyWith(
        library: builds,
        clearReport: removedActive,
        sessionSaved: removedActive ? false : null,
        status: 'Сборка удалена',
      ),
    );
    if (removedActive) _clearHistory();
  });

  Future<void> _switchXml(
    String source, {
    required LibraryState target,
    String? title,
    bool persist = true,
    bool keepWorking = true,
  }) {
    final (:xml, :progression) = splitTreeProgression(source);
    return _switchBuild(
      () => _loadXml(xml),
      target: target,
      title: title,
      persist: persist,
      keepWorking: keepWorking,
      progression: progression,
    );
  }

  Future<void> _switchBuild(
    Future<void> Function() action, {
    required LibraryState target,
    String? title,
    String? league,
    bool persist = true,
    bool keepWorking = true,
    TreeProgressionTransfer? progression,
    TreeProgressionKey? progressionSource,
  }) async {
    await _flushText();
    final previous = keepWorking ? state.document : null;
    final previousLibrary = state.library;
    final xml = previous == null ? null : await _currentXml();
    _markStale();
    try {
      await action();
      await _readReport(
        target: target,
        title: title,
        league: league,
        persist: persist,
        progression: progression,
        progressionSource: progressionSource,
      );
      _clearHistory();
    } catch (_) {
      if (xml != null && previous != null) {
        await _restoreWorking(xml, previous, previousLibrary);
      }
      rethrow;
    }
  }

  Future<void> _restoreWorking(
    String xml,
    WorkshopDocument document,
    LibraryState builds,
  ) async {
    try {
      await _loadXml(xml);
      final restored = await _readResult();
      _update(
        state.copyWith(
          library: builds,
          document: (
            report: restored.report,
            tree: document.tree,
            stale: false,
            treeError: document.treeError,
          ),
        ),
      );
    } catch (error) {
      _markStale();
      addLog('Рабочая сборка сохранена; не удалось восстановить Go: $error');
    }
  }

  Future<void> copyBuild() => _run(() async {
    if (state.report == null) return;
    await _flushText();
    final source = _storedProgressionKey;
    final title =
        '${state.library.active?.title ?? state.report!.name} · копия';
    final league = state.library.active?.league;
    if (_opensPrimaryXml) {
      await _openPrimaryXml(
        await _exportedXml(),
        target: LibraryState(entries: state.library.entries),
        title: title,
        league: league,
      );
      return;
    }
    await _copyLocalBuild(title, source, league: league);
  });

  Future<void> _copyLocalBuild(
    String title,
    TreeProgressionKey? source, {
    String? league,
  }) async {
    if (sharedLibrary != null) {
      final xml = await _savedXml();
      await _switchBuild(
        () => _loadXml(xml),
        target: LibraryState(entries: state.library.entries),
        title: title,
        league: league,
        progressionSource: source,
      );
      return;
    }
    final xml = await _currentXml();
    final id = library.newId();
    if (state.library.activeId case final sourceId?) {
      await session.saveNotes(id, await session.readNotes(sourceId));
    }
    Future<LibraryState> saveCopy() => library.save(
      LibraryState(entries: state.library.entries, activeId: id),
      state.report!,
      xml,
      title: title,
      league: league,
    );
    final builds = source == null
        ? await saveCopy()
        : await progressionRepository(source).transferTo(
            progressionRepository((
              folder: source.folder,
              build: id,
              version: source.version,
              characterClass: source.characterClass,
            )),
            saveCopy,
          );
    _update(state.copyWith(library: builds));
    _clearHistory();
  }

  Future<void> renameBuild(String title) {
    if (_engineXmlBinding != null) return _renameSharedBuild(title.trim());
    if (_engineBinding != null) return _run(() => engineSession.rename(title));
    return _renameLocalBuild(title);
  }

  Future<void> _renameSharedBuild(
    String title, {
    BuildCardAppearance? appearance,
  }) => _run(() async {
    if (title.isEmpty) return;
    final active = state.library.active!;
    final name = await sharedLibrary?.prepareRename(active.id, title) ?? title;
    if (name == active.title) {
      await _storeBuildAppearance(active.id, appearance);
      return;
    }
    final source = (await _captureSharedEdit())!;
    final confirmed = await engineSession.renameShared(source.snapshot, name);
    if (source.epoch != _engineBindingEpoch) throw StateError(_staleBuild);
    await _persistRename(
      confirmed.buildName,
      source.snapshot.buildName,
      confirmed: confirmed,
      appearance: appearance,
    );
  });

  Future<void> _renameLocalBuild(
    String title, {
    EngineSnapshot? confirmed,
    BuildCardAppearance? appearance,
  }) => _run(() async {
    if (state.report == null || title.trim().isEmpty) return;
    final previousTitle = state.library.active?.title ?? state.report!.name;
    if (previousTitle == title.trim()) return;
    await _persistRename(
      title.trim(),
      previousTitle,
      confirmed: confirmed,
      appearance: appearance,
    );
  });

  Future<void> _persistRename(
    String title,
    String? undoTitle, {
    EngineSnapshot? confirmed,
    BuildCardAppearance? appearance,
  }) async {
    final epoch = _engineBindingEpoch;
    final binding = confirmed == null ? null : _engineXmlBinding!;
    final diskXml = binding == null ? null : await _checkEngineFile(binding);
    await _flushText();
    final xml = confirmed?.build?.xml ?? await _currentXml();
    final builds = await _saveBuild(
      state.library,
      state.report!,
      xml,
      title: title,
      progressionSource: _storedProgressionKey,
      expectedXml: diskXml,
    );
    if (confirmed != null && epoch != _engineBindingEpoch) {
      throw StateError(_staleBuild);
    }
    _update(state.copyWith(library: builds));
    if (confirmed != null) {
      await _checkpointRename(confirmed);
      if (undoTitle != null) {
        await _recordSharedUndo(confirmed, (
          xml: xml,
          title: undoTitle,
        ), binding!.inputRevision);
      }
    } else if (undoTitle != null) {
      _pushUndo(xml, title: undoTitle);
    }
    await _storeBuildAppearance(builds.activeId!, appearance);
  }

  Future<void> _checkpointRename(EngineSnapshot snapshot) async {
    final build = snapshot.build!;
    _engineXmlBinding = (
      inputRevision: build.inputRevision,
      libraryRevision: state.library.active!.revision!,
      fileXml: build.xml,
    );
    _seenBuildXml = build.xml;
    await _checkpointPrimarySession(snapshot, build.xml);
  }

  Future<JsonMap> readTreeNode(int id) async {
    final catalog = await _callWorkbenchPreview('pob_catalog', {
      'kind': 'nodes',
      'query': '$id',
      'limit': 200,
    });
    final node = jsonRows(catalog['entries'])
        .where((entry) => entry['id'] == id)
        .firstOrNull;
    if (node == null)
      throw const FormatException('Движок не вернул сведения об узле');
    return node;
  }

  Future<bool> isAttributeNode(int id) async =>
      jsonRows((await readTreeNode(id))['attributeOptions']).isNotEmpty;

  Future<TreeMastery> readTreeMastery(int id) async {
    final node = await readTreeNode(id);
    final document = PobBuildDocument(await _currentXml());
    return (
      effects: {
        for (final entry in jsonRows(node['masteryEffects']))
          if (entry['effect'] case final int effectId)
            effectId: jsonStrings(entry['stats']),
      },
      activeEffect: document.masteryEffects[id],
    );
  }

  Future<BuildEditResult> selectMastery(int nodeId, int effectId) =>
      _changeBuild(
        (client) async {
          await client.call('pob_tree_action', {
            'id': nodeId,
            'action': 'allocate',
            'mastery': effectId,
          });
        },
        validate: (xml) {
          final document = PobBuildDocument(xml);
          if (document.masteryEffects[nodeId] != effectId ||
              !document.allocatedNodes.contains(nodeId)) {
            throw const FormatException('Эффект мастерства не сохранён');
          }
        },
      );

  Future<BuildEditResult> treeAction(
    int id,
    bool allocated, {
    int? attribute,
  }) => _changeBuild((client) async {
    await client.call('pob_tree_action', {
      'id': id,
      'action': allocated && attribute == null ? 'refund' : 'allocate',
      if (attribute != null) 'attribute': attribute,
    });
  });

  bool get hasSharedTree => _engineXmlBinding != null;

  Future<WorkshopTreeOffer> previewSharedTreeNode(
    int nodeId, {
    EngineTreeAction? action,
    EnginePassiveAttribute? attribute,
  }) async {
    final epoch = _engineBindingEpoch;
    final (:snapshot, :binding) = _engineEditSource(
      _engineXmlBinding?.inputRevision,
      epoch,
      _staleTree,
    );
    if (deferTree && state.document?.tree == null) await requestTree();
    if (!_isCurrentEngineInput(epoch, binding.inputRevision)) {
      throw StateError(_staleTree);
    }
    final tree = snapshot.build!.tree;
    if (tree == null || !engineSession.supportsTreeAllocationModes) {
      throw StateError('Дерево пока недоступно');
    }
    if (attribute != null && !engineSession.supportsTreeAttributes) {
      throw StateError('Для выбора атрибута обновите движок.');
    }
    await _checkEngineFile(binding);
    final allocated = tree.nodes.contains(nodeId);
    final offer = await engineSession.previewTree(snapshot, (
      nodeId: nodeId,
      action:
          action ??
          (allocated ? EngineTreeAction.refund : EngineTreeAction.allocate),
      attribute: attribute,
      allocationMode: _sharedTreeMode(tree, nodeId, allocated),
    ));
    return (
      offer: offer,
      inputRevision: binding.inputRevision,
      bindingEpoch: epoch,
    );
  }

  TreeAllocationMode _sharedTreeMode(
    EngineTree tree,
    int nodeId,
    bool allocated,
  ) {
    final node = state.document?.tree?.nodes
        .where((node) => node.id == nodeId)
        .firstOrNull;
    if (node?.portrait != null) return TreeAllocationMode.common;
    if (node?.kind == 'Socket') {
      if (!engineSession.supportsTreeSockets) {
        throw StateError('Для правки гнёзд самоцветов обновите движок.');
      }
      return TreeAllocationMode.common;
    }
    return allocated
        ? tree.allocations[nodeId] ?? TreeAllocationMode.common
        : state.treeMode;
  }

  bool _isCurrentEngineInput(int epoch, int inputRevision) {
    final binding = _engineXmlBinding;
    return epoch == _engineBindingEpoch &&
        inputRevision == binding?.inputRevision &&
        state.library.active?.revision == binding?.libraryRevision;
  }

  bool isCurrentSharedTreeOffer(WorkshopTreeOffer preview) =>
      _isCurrentEngineInput(preview.bindingEpoch, preview.inputRevision) &&
      engineSession.isCurrentTreeOffer(preview.offer);

  bool get canEditSharedJewel =>
      hasSharedTree && engineSession.supportsTreeJewels;

  Future<WorkshopJewelOffer> previewSharedJewel(EngineJewelEdit edit) async {
    final epoch = _engineBindingEpoch;
    final (:snapshot, :binding) = _engineEditSource(
      _engineXmlBinding?.inputRevision,
      epoch,
      _staleTree,
    );
    await _checkEngineFile(binding);
    final offer = await engineSession.previewJewel(snapshot, edit);
    return (
      offer: offer,
      inputRevision: binding.inputRevision,
      bindingEpoch: epoch,
    );
  }

  bool isCurrentSharedJewelOffer(WorkshopJewelOffer preview) =>
      _isCurrentEngineInput(preview.bindingEpoch, preview.inputRevision) &&
      engineSession.isCurrentJewelOffer(preview.offer);

  Future<BuildEditResult> applySharedJewel(WorkshopJewelOffer preview) =>
      _applyEngineEdit(
        expectedInput: preview.inputRevision,
        epoch: preview.bindingEpoch,
        staleMessage: _staleTree,
        apply: (_) => engineSession.editJewel(preview.offer),
      );

  Future<BuildEditResult> applySharedTreeNode(WorkshopTreeOffer preview) =>
      _applyEngineEdit(
        expectedInput: preview.inputRevision,
        epoch: preview.bindingEpoch,
        staleMessage: _staleTree,
        apply: (_) => engineSession.editTree(preview.offer),
        backgroundTree: true,
      );

  Future<void> selectTreeMode(TreeAllocationMode mode) => _run(() async {
    if (state.report == null) return;
    if (mode == state.treeMode && state.document?.stale == false) return;
    if (hasSharedTree) {
      _update(state.copyWith(treeMode: mode));
      return;
    }
    _markStale();
    await engine.call('pob_tree_options', {'mode': mode.luaValue});
    _update(state.copyWith(treeMode: mode));
    await _readReport(persist: !hasSharedTree);
  });

  Future<BuildEditResult> Function(int) treeSpecSelection() {
    final binding = _engineXmlBinding;
    if (binding == null) return _selectLocalTreeSpec;
    final epoch = _engineBindingEpoch;
    return (id) => _applyEngineEdit(
      expectedInput: binding.inputRevision,
      epoch: epoch,
      staleMessage: _staleBuild,
      apply: (current) => engineSession.selectTreeSpec(current, id),
    );
  }

  Future<BuildEditResult> selectTreeSpec(int id) => treeSpecSelection()(id);

  Future<BuildEditResult> _selectLocalTreeSpec(int id) => _changeBuild((
    client,
  ) async {
    await client.call('pob_tree_options', {'spec': id});
    // MCP применяет mode к текущему набору до обработки spec.
    await client.call('pob_tree_options', {'mode': state.treeMode.luaValue});
  });

  Future<BuildEditResult> selectTreeClass({
    required int classId,
    required int ascendancyId,
    bool connect = false,
    bool reset = false,
  }) => treeClassSelection()((
    classId: classId,
    ascendancyId: ascendancyId,
    mode: reset ? 'reset' : (connect ? 'connect' : ''),
  ));

  Future<BuildEditResult> Function(EngineTreeClassEdit) treeClassSelection() {
    final binding = _engineXmlBinding;
    if (binding == null) return _selectLocalTreeClass;
    final epoch = _engineBindingEpoch;
    final revision = binding.inputRevision;
    return (edit) => _applyEngineEdit(
      expectedInput: revision,
      epoch: epoch,
      staleMessage: _staleTree,
      apply: (current) => engineSession.selectTreeClass(current, edit),
    );
  }

  Future<BuildEditResult> _selectLocalTreeClass(EngineTreeClassEdit edit) =>
      _changeBuild((client) async {
        final sameClass = state.classes.any(
          (entry) =>
              entry['id'] == edit.classId &&
              entry['name'] == state.report!.characterClass,
        );
        await client.call('pob_tree_options', {
          if (!sameClass) 'class': edit.classId,
          'ascendancy': edit.ascendancyId,
          if (edit.mode == 'connect') 'connect': true,
          if (edit.mode == 'reset') 'reset': true,
        });
      });

  Future<void> _restoreTreeMode([WorkbenchClient? client]) async {
    if (state.treeMode == TreeAllocationMode.common) return;
    await (client ?? engine).call('pob_tree_options', {
      'mode': state.treeMode.luaValue,
    });
  }

  Future<void> _loadXml(String xml, [WorkbenchClient? client]) async {
    await (client ?? engine).call('pob_import_xml', {'xml': xml});
    await _restoreTreeMode(client);
  }

  Future<void> Function(String, int) mainSkillEditor() {
    final revision = _engineXmlBinding?.inputRevision;
    final epoch = _engineBindingEpoch;
    return (control, id) {
      if (epoch != _engineBindingEpoch ||
          revision != _engineXmlBinding?.inputRevision) {
        return _run(() async => throw StateError(_staleBuild));
      }
      return selectMain(control, id);
    };
  }

  Future<void> selectMain(String control, int id) async {
    final revision = _engineXmlBinding?.inputRevision;
    final epoch = _engineBindingEpoch;
    if (revision != null &&
        engineSession.supportsSkillChoice &&
        _hasPersistentSkill(control)) {
      await _applyEngineEdit(
        expectedInput: revision,
        epoch: epoch,
        staleMessage: _staleBuild,
        apply: (current) => engineSession.chooseSkill(current, control, id),
      );
      return;
    }
    await _changeBuild((client) async {
      await client.call('pob_select_main_skill', {
        'control': control,
        'id': id,
      });
    });
  }

  bool _hasPersistentSkill(String control) {
    if (control == 'groups') return true;
    final report = state.report!;
    final id = report.groupSelector['selected'];
    final group = report.groups.where((group) => group['id'] == id).firstOrNull;
    return group != null && (group['source'] as String? ?? '').isEmpty;
  }

  bool get hasSharedSkillGroups =>
      _engineXmlBinding != null && engineSession.supportsSkillGroups;

  Future<BuildEditResult> Function(String, List<JsonMap>) skillGroupEditor(
    int? id,
  ) {
    final revision = _engineXmlBinding?.inputRevision;
    final epoch = _engineBindingEpoch;
    return (label, gems) {
      if (epoch != _engineBindingEpoch ||
          revision != _engineXmlBinding?.inputRevision) {
        return Future.value((committed: false, error: _staleBuild));
      }
      return id == null
          ? addSkillGroup(label, gems)
          : updateSkillGroup(id, label, gems);
    };
  }

  Future<BuildEditResult> addSkillGroup(String label, List<JsonMap> gems) =>
      _writeSkillGroup((id: null, label: label, delete: false, gems: gems));

  Future<BuildEditResult> updateSkillGroup(
    int id,
    String label,
    List<JsonMap> gems,
  ) => _writeSkillGroup((id: id, label: label, delete: false, gems: gems));

  Future<BuildEditResult> deleteSkillGroup(int id) =>
      _writeSkillGroup((id: id, label: null, delete: true, gems: const []));

  Future<BuildEditResult> _writeSkillGroup(EngineSkillGroupEdit edit) {
    final revision = _engineXmlBinding?.inputRevision;
    final epoch = _engineBindingEpoch;
    if (revision != null && engineSession.supportsSkillGroups) {
      return _applyEngineEdit(
        expectedInput: revision,
        epoch: epoch,
        staleMessage: _staleBuild,
        apply: (current) => engineSession.editSkillGroup(current, edit),
        calculate: true,
      );
    }
    return _legacySkillGroup(edit);
  }

  Future<BuildEditResult> _legacySkillGroup(EngineSkillGroupEdit edit) =>
      _changeBuild((client) async {
        final method = switch (edit) {
          (delete: true, id: _, label: _, gems: _) => 'pob_delete_skill_group',
          (id: null, label: _, delete: _, gems: _) => 'pob_add_skill_group',
          _ => 'pob_update_skill_group',
        };
        await client.call(method, {
          if (edit.id != null) 'groupId': edit.id,
          if (!edit.delete) 'label': edit.label,
          if (!edit.delete) 'gems': edit.gems,
        });
      });

  EquipmentRepository equipmentRepository() =>
      EquipmentRepository(engine, readShared: _readSharedEquipment);

  Future<ItemInspection?> _readSharedEquipment({
    String? slot,
    String? raw,
    int? itemId,
    required bool compare,
  }) async {
    final snapshot = _confirmedSharedSnapshot;
    if (snapshot == null) return null;
    final details = await engineSession.workshopReader?.readEquipmentDetails(
      snapshot,
      slot: slot,
      raw: raw,
      itemId: itemId,
      compare: compare,
    );
    return details ??
        await withWorkbenchPreview(
          (client) => EquipmentRepository(client)
              .inspect(slot: slot, raw: raw, itemId: itemId, compare: compare),
        );
  }

  Future<ItemInspection> previewEquipmentItem(
    String slot, {
    String? raw,
    int? itemId,
  }) async {
    Future<ItemInspection> previewInWorkbench() => withWorkbenchPreview(
      (client) =>
          EquipmentRepository(client)
              .inspect(slot: slot, raw: raw, itemId: itemId, compare: true),
    );
    if (!hasSharedTree) return previewInWorkbench();

    final epoch = _engineBindingEpoch;
    final (:snapshot, :binding) = _engineEditSource(
      _engineXmlBinding?.inputRevision,
      epoch,
      _staleBuild,
    );
    final reader = engineSession.workshopReader;
    await _checkEngineFile(binding);
    final preview = await reader?.readEquipmentDetails(
      snapshot,
      slot: slot,
      raw: raw,
      itemId: itemId,
      compare: true,
    );
    if (preview == null) {
      final fallback = await previewInWorkbench();
      return _confirmWorkbenchEquipment(fallback, snapshot, (
        slot: slot,
        raw: raw ?? '',
        itemId: itemId ?? 0,
      ), epoch: epoch);
    }
    final current = engineSession.state.snapshot;
    if (!_isCurrentEngineInput(epoch, binding.inputRevision) ||
        reader != engineSession.workshopReader ||
        current?.sessionId != snapshot.sessionId ||
        current?.revision != preview.buildRevision) {
      throw StateError(_staleBuild);
    }
    return preview;
  }

  Future<ItemInspection> _confirmWorkbenchEquipment(
    ItemInspection preview,
    EngineSnapshot snapshot,
    EngineEquipmentEdit edit, {
    required int epoch,
  }) async {
    if (!preview.compatible) return preview;
    final offer = await engineSession.previewEquipment(snapshot, edit);
    if (!_isCurrentEngineInput(epoch, snapshot.build!.inputRevision) ||
        !engineSession.isCurrentEquipmentOffer(offer)) {
      throw StateError(_staleBuild);
    }
    return ItemInspection.withBuildRevision(preview, offer.preview.revision);
  }

  Future<BuildEditResult> equipItem(
    String slot, {
    String? raw,
    int? itemId,
    int? expectedRevision,
  }) {
    final binding = _engineXmlBinding;
    if (binding == null) {
      return _changeBuild((client) async {
        await client.call('pob_equip_item', {
          'slot': slot,
          if (raw != null) 'raw': raw,
          if (itemId != null) 'itemId': itemId,
          if (expectedRevision != null) 'expectedRevision': expectedRevision,
        });
      });
    }
    return _applyEngineEdit(
      expectedInput: binding.inputRevision,
      epoch: _engineBindingEpoch,
      staleMessage: _staleBuild,
      apply: (current) {
        if (expectedRevision != null && expectedRevision != current.revision) {
          throw StateError(_staleBuild);
        }
        return engineSession.writeEquipment(current, (
          slot: slot,
          raw: raw ?? '',
          itemId: itemId ?? 0,
        ));
      },
    );
  }

  Future<BuildEditResult> selectWeaponSet(int index) {
    final binding = _engineXmlBinding;
    if (binding == null) {
      return _changeBuild((client) async {
        await client.call('pob_select_weapon_set', {'index': index});
      });
    }
    return _applyEngineEdit(
      expectedInput: binding.inputRevision,
      epoch: _engineBindingEpoch,
      staleMessage: _staleBuild,
      apply: (current) => engineSession.selectWeaponSet(current, index),
    );
  }

  Future<BuildEditResult> Function(String, Object?) conditionEditorCommit() {
    final binding = _engineXmlBinding;
    if (binding == null) return setCondition;
    final epoch = _engineBindingEpoch;
    return (key, value) =>
        _setEngineCondition(key, value, binding.inputRevision, epoch);
  }

  Future<BuildEditResult> setCondition(String key, dynamic value) {
    final binding = _engineXmlBinding;
    if (binding != null) {
      return _setEngineCondition(
        key,
        value,
        binding.inputRevision,
        _engineBindingEpoch,
      );
    }
    return _changeBuild((client) async {
      await client.call('pob_set_config', {
        'values': {key: value},
      });
    });
  }

  Future<BuildEditResult> _setEngineCondition(
    String key,
    Object? value,
    int expectedInput,
    int epoch,
  ) => _applyEngineEdit(
    expectedInput: expectedInput,
    epoch: epoch,
    staleMessage: _staleCondition,
    apply: (current) => engineSession.setCondition(current, key, value),
    calculate: true,
  );

  ({EngineSnapshot snapshot, _EngineXmlBinding binding}) _engineEditSource(
    int? expectedInput,
    int epoch,
    String staleMessage,
  ) {
    final binding = _engineXmlBinding;
    final snapshot = engineSession.state.snapshot;
    if (binding == null ||
        expectedInput == null ||
        expectedInput == 0 ||
        snapshot?.build?.inputRevision != expectedInput ||
        binding.inputRevision != expectedInput ||
        epoch != _engineBindingEpoch) {
      throw StateError(staleMessage);
    }
    return (snapshot: snapshot!, binding: binding);
  }

  Future<BuildEditResult> _applyEngineEdit({
    required int expectedInput,
    required int epoch,
    required String staleMessage,
    required Future<EngineSnapshot> Function(EngineSnapshot) apply,
    bool calculate = false,
    bool backgroundTree = false,
  }) async {
    var committed = false;
    await _run(() async {
      _requireSharedReport();
      final (:snapshot, :binding) = _engineEditSource(
        expectedInput,
        epoch,
        staleMessage,
      );
      await _checkEngineFile(binding);
      if (epoch != _engineBindingEpoch) throw StateError(staleMessage);
      final confirmed = await apply(snapshot);
      if (epoch != _engineBindingEpoch) throw StateError(staleMessage);
      await _acceptEngineEdit(
        snapshot,
        confirmed,
        binding,
        true,
        backgroundTree: backgroundTree,
      );
      committed = true;
      if (calculate) await _calculateEngineCondition(confirmed);
    });
    return (
      committed: committed,
      error: committed ? null : state.error ?? 'Действие недоступно',
    );
  }

  Future<void> _acceptEngineEdit(
    EngineSnapshot before,
    EngineSnapshot after,
    _EngineXmlBinding binding,
    bool recordUndo, {
    bool backgroundTree = false,
  }) async {
    if (after.build!.inputRevision <= binding.inputRevision) return;
    await _mirrorEngineBuild(after, binding, backgroundTree: backgroundTree);
    if (recordUndo) {
      await _recordSharedUndo(
        after,
        _buildSnapshot(before),
        before.build!.inputRevision,
      );
    }
  }

  Future<void> _calculateEngineCondition(EngineSnapshot snapshot) async {
    try {
      await engineSession.calculate(snapshot);
      await engineSession.waitForEvent(
        snapshot.sessionId,
        snapshot.revision + 1,
      );
    } catch (error) {
      if (!isClosed && !_closing) addLog(error.toString());
    }
  }

  Future<JsonMap> createMcpBuild(JsonMap arguments) async {
    JsonMap? result;
    await _run(() async {
      await _createBuild(arguments);
      result = {'id': state.library.activeId, 'report': state.report!.raw};
    });
    return result ??
        (throw McpEditorFault(
          'EDITOR_EDIT_FAILED',
          state.error ?? 'Действие недоступно',
        ));
  }

  Future<JsonMap> executeMcpEditorTool(
    String tool,
    JsonMap arguments, {
    required bool edit,
  }) async {
    JsonMap? response;
    Future<void> execute(WorkbenchClient client) async =>
        response = await client.call(tool, arguments);
    if (edit) {
      final result = await _changeBuild(execute);
      if (!result.committed)
        throw McpEditorFault('EDITOR_EDIT_FAILED', result.error!);
      if (tool == 'pob_tree_options') _syncMcpTreeMode(arguments);
    } else {
      await _run(() async => response = await _readMcpBuild(tool, arguments));
    }
    return response ??
        (throw McpEditorFault(
          'EDITOR_FAILED',
          state.error ?? 'Действие недоступно',
        ));
  }

  Future<JsonMap> _readMcpBuild(String tool, JsonMap arguments) async {
    if (_confirmedSharedSnapshot case final snapshot?) {
      switch (tool) {
        case 'pob_check_build' when arguments['targets'] == null:
          return {
            'report': (await _readConfirmedReport(snapshot)).raw,
            'revision': snapshot.revision,
            'checks': <JsonMap>[],
            'targetsPassed': null,
          };
        case 'pob_export_xml':
          return {'xml': snapshot.build!.xml};
      }
    }
    if (_opensPrimaryXml &&
        tool == 'pob_catalog' &&
        (_confirmedSharedSnapshot == null || arguments['kind'] == 'classes')) {
      return _readOriginalCatalog(arguments);
    }
    return withWorkbenchPreview((client) => client.call(tool, arguments));
  }

  void _syncMcpTreeMode(JsonMap arguments) {
    if (arguments['mode'] case final int mode) {
      _update(
        state.copyWith(
          treeMode: TreeAllocationMode.values.firstWhere(
            (e) => e.luaValue == mode,
          ),
        ),
      );
    }
  }

  Future<({JsonMap result, List<dynamic> content})> executeMcpEditorRead(
    String tool,
    JsonMap arguments,
  ) async {
    ({JsonMap result, List<dynamic> content})? response;
    await _run(() async {
      response = await withWorkbenchPreview(
        (client) => client.callWithContent(tool, arguments),
      );
    });
    return response ??
        (throw McpEditorFault('EDITOR_FAILED', state.error ?? 'Нет ответа Go'));
  }

  Future<BuildEditResult> _changeBuild(
    Future<void> Function(WorkbenchClient) action, {
    void Function(String xml)? guard,
    void Function(String xml)? validate,
  }) async {
    var committed = false;
    await _run(() async {
      final document = state.document;
      if (document == null) return;
      final shared = await _captureSharedEdit();
      if (shared != null) {
        await _applyWorkbenchCandidate(shared, action, guard, validate);
      } else {
        await _applyLocalEdit(document, action, guard, validate);
      }
      committed = true;
    });
    return (
      committed: committed,
      error: committed ? null : state.error ?? 'Действие недоступно',
    );
  }

  Future<void> _applyLocalEdit(
    WorkshopDocument document,
    Future<void> Function(WorkbenchClient) action,
    void Function(String xml)? guard,
    void Function(String xml)? validate,
  ) async {
    final builds = state.library;
    final before = await engine.exportBuildXml();
    guard?.call(before);
    _markStale();
    try {
      await action(engine);
      final after = await engine.exportBuildXml();
      validate?.call(after);
      await _readReport();
      if (after != before) _pushUndo(before);
    } catch (_) {
      await _restoreWorking(before, document, builds);
      rethrow;
    }
  }

  Future<void> _applyWorkbenchCandidate(
    _SharedEditSource shared,
    Future<void> Function(WorkbenchClient) action,
    void Function(String xml)? guard,
    void Function(String xml)? validate,
  ) async {
    final (:xml, :progression) = splitTreeProgression(
      shared.snapshot.build!.xml,
    );
    guard?.call(xml);
    final candidate = await _withWorkbenchCopy(shared.snapshot, (client) async {
      final before = await client.exportBuildXml();
      await action(client);
      final after = await client.exportBuildXml();
      validate?.call(after);
      return after == before ? null : after;
    });
    if (candidate == null) return;
    await _checkEngineFile(shared.binding);
    if (shared.epoch != _engineBindingEpoch) throw StateError(_staleBuild);
    final confirmed = await engineSession.replaceBuild(
      shared.snapshot,
      attachTreeProgression(candidate, progression),
    );
    if (shared.epoch != _engineBindingEpoch) throw StateError(_staleBuild);
    await _acceptEngineEdit(shared.snapshot, confirmed, shared.binding, true);
  }

  Future<_SharedEditSource?> _captureSharedEdit() async {
    final binding = _engineXmlBinding;
    if (binding == null) return null;
    _requireSharedReport();
    final epoch = _engineBindingEpoch;
    final source = _engineEditSource(binding.inputRevision, epoch, _staleBuild);
    await _checkEngineFile(binding);
    if (epoch != _engineBindingEpoch) throw StateError(_staleBuild);
    return (snapshot: source.snapshot, binding: binding, epoch: epoch);
  }

  void _requireSharedReport() {
    if (!workspaceConnected) {
      throw StateError('Дождитесь восстановления отчёта общей сессии.');
    }
  }

  Future<T> withWorkbenchPreview<T>(
    Future<T> Function(WorkbenchClient) action,
  ) async {
    final snapshot = _confirmedSharedSnapshot;
    if (snapshot == null) return action(engine);
    final epoch = _engineBindingEpoch;
    final mode = state.treeMode;
    final result = await _withWorkbenchCopy(snapshot, action);
    if (epoch != _engineBindingEpoch ||
        mode != state.treeMode ||
        _buildVersion(snapshot) != _buildVersion(_confirmedSharedSnapshot!)) {
      throw StateError(_staleBuild);
    }
    return result;
  }

  Future<JsonMap> _callWorkbenchPreview(String tool, JsonMap arguments) =>
      withWorkbenchPreview((client) => client.call(tool, arguments));

  Future<T> _withWorkbenchCopy<T>(
    EngineSnapshot snapshot,
    Future<T> Function(WorkbenchClient) action,
  ) async {
    final mode = state.treeMode;
    final xml = splitTreeProgression(snapshot.build!.xml).xml;
    return _withTemporaryWorkbench((client) async {
      await client.call('pob_import_xml', {'xml': xml});
      if (mode != TreeAllocationMode.common) {
        await client.call('pob_tree_options', {'mode': mode.luaValue});
      }
      return action(client);
    });
  }

  Future<T> _withTemporaryWorkbench<T>(
    Future<T> Function(WorkbenchClient) action,
  ) async {
    final client = _createEngine();
    try {
      await client.connect(components.active);
      return await action(client);
    } finally {
      await client.close();
    }
  }

  void _pushUndo(String xml, {String? title}) {
    _appendSnapshot(_undoHistory, (
      xml: xml,
      title: title ?? state.library.active?.title ?? state.report!.name,
    ));
    _redoHistory.clear();
    _publishHistory();
  }

  _BuildSnapshot _buildSnapshot(EngineSnapshot snapshot) =>
      (xml: snapshot.build!.xml, title: snapshot.buildName);

  _EngineBuildVersion _buildVersion(EngineSnapshot snapshot) => (
    sessionId: snapshot.sessionId,
    inputRevision: snapshot.build!.inputRevision,
    title: snapshot.buildName,
  );

  Future<void> _recordSharedUndo(
    EngineSnapshot confirmed,
    _BuildSnapshot before,
    int previousInput,
  ) async {
    if (engineSession.supportsBuildHistory) {
      await _refreshEngineHistory(confirmed);
      return;
    }
    final previous = (
      sessionId: confirmed.sessionId,
      inputRevision: previousInput,
      title: before.title,
    );
    if (_sharedHistory != (epoch: _engineBindingEpoch, version: previous)) {
      _undoHistory.clear();
    }
    _sharedHistory = (
      epoch: _engineBindingEpoch,
      version: _buildVersion(confirmed),
    );
    _pushUndo(before.xml, title: before.title);
  }

  void _appendSnapshot(List<_BuildSnapshot> history, _BuildSnapshot snapshot) {
    history.add(snapshot);
    if (history.length > 2) history.removeAt(0);
  }

  void _publishHistory() => _update(
    state.copyWith(
      history: (undo: _undoHistory.length, redo: _redoHistory.length),
    ),
  );

  void _clearHistory() {
    _sharedHistory = null;
    _undoHistory.clear();
    _redoHistory.clear();
    _publishHistory();
  }

  Future<void> undo() => _usesEngineHistory
      ? _moveEngineHistory('undo')
      : _moveHistory(_undoHistory, _redoHistory);

  Future<void> redo() => _usesEngineHistory
      ? _moveEngineHistory('redo')
      : _moveHistory(_redoHistory, _undoHistory);

  bool get _usesEngineHistory =>
      hasSharedTree && engineSession.supportsBuildHistory;

  Future<void> _refreshEngineHistory(EngineSnapshot snapshot) async {
    if (!_usesEngineHistory) return;
    final epoch = _engineBindingEpoch;
    try {
      final counts = await engineSession.readBuildHistory(snapshot);
      final current = engineSession.state.snapshot;
      if (epoch != _engineBindingEpoch ||
          current?.sessionId != snapshot.sessionId ||
          current?.revision != counts.revision) {
        return;
      }
      _update(state.copyWith(history: (undo: counts.undo, redo: counts.redo)));
    } on GrpcError catch (error) {
      if (!isClosed && !_closing) addLog(engineError(error));
    }
  }

  Future<void> _moveEngineHistory(String action) => _run(() async {
    final edit = (await _captureSharedEdit())!;
    final confirmed = await engineSession.moveBuildHistory(
      edit.snapshot,
      action,
    );
    if (edit.epoch != _engineBindingEpoch) throw StateError(_staleBuild);
    if (confirmed.buildName != edit.snapshot.buildName) {
      await _persistRename(confirmed.buildName, null, confirmed: confirmed);
    } else {
      await _acceptEngineEdit(edit.snapshot, confirmed, edit.binding, false);
    }
    await _refreshEngineHistory(confirmed);
  });

  Future<void> _moveHistory(
    List<_BuildSnapshot> source,
    List<_BuildSnapshot> destination,
  ) {
    if (source.isEmpty) return Future.value();
    return hasSharedTree
        ? _moveSharedHistory(source, destination)
        : _moveLocalHistory(source, destination);
  }

  Future<void> _moveSharedHistory(
    List<_BuildSnapshot> source,
    List<_BuildSnapshot> destination,
  ) => _run(() async {
    final edit = (await _captureSharedEdit())!;
    final current = edit.snapshot;
    if (_sharedHistory !=
        (epoch: edit.epoch, version: _buildVersion(current))) {
      throw StateError(_staleBuild);
    }
    final target = source.last;
    final confirmed = target.title == current.buildName
        ? await _restoreSharedXml(edit, target.xml)
        : await _restoreSharedTitle(edit, target);
    if (edit.epoch != _engineBindingEpoch) throw StateError(_staleBuild);
    source.removeLast();
    _appendSnapshot(destination, _buildSnapshot(current));
    _sharedHistory = (epoch: edit.epoch, version: _buildVersion(confirmed));
    _publishHistory();
  });

  Future<EngineSnapshot> _restoreSharedXml(
    _SharedEditSource edit,
    String xml,
  ) async {
    final confirmed = await engineSession.replaceBuild(edit.snapshot, xml);
    if (edit.epoch != _engineBindingEpoch) throw StateError(_staleBuild);
    await _acceptEngineEdit(edit.snapshot, confirmed, edit.binding, false);
    return confirmed;
  }

  Future<EngineSnapshot> _restoreSharedTitle(
    _SharedEditSource edit,
    _BuildSnapshot target,
  ) async {
    if (target.xml != edit.snapshot.build!.xml) throw StateError(_staleBuild);
    final confirmed = await engineSession.renameShared(
      edit.snapshot,
      target.title,
    );
    if (edit.epoch != _engineBindingEpoch) throw StateError(_staleBuild);
    await _persistRename(confirmed.buildName, null, confirmed: confirmed);
    return confirmed;
  }

  Future<void> _moveLocalHistory(
    List<_BuildSnapshot> source,
    List<_BuildSnapshot> destination,
  ) => _run(() async {
    if (source.isEmpty) return;
    final before = (
      xml: await _currentXml(),
      title: state.library.active?.title ?? state.report!.name,
    );
    if (_engineBinding != null && source.last.title != before.title) {
      await engineSession.rename(source.last.title);
    }
    try {
      await _restoreSnapshot(source.last);
    } catch (_) {
      await _recoverSnapshot(before);
      rethrow;
    }
    source.removeLast();
    _appendSnapshot(destination, before);
    _publishHistory();
  });

  Future<void> _restoreSnapshot(_BuildSnapshot snapshot) async {
    _markStale();
    await _flushText();
    await _loadXml(snapshot.xml);
    await _readReport(
      title: snapshot.title,
      progressionSource: _storedProgressionKey,
    );
  }

  Future<void> _recoverSnapshot(_BuildSnapshot snapshot) async {
    try {
      if (sharedLibrary != null) {
        await _loadXml(snapshot.xml);
        await _readReport(persist: false);
      } else {
        await _restoreSnapshot(snapshot);
      }
    } catch (error) {
      _markStale();
      addLog('Не удалось восстановить состояние после ошибки: $error');
    }
  }

  EngineSnapshot? get _confirmedSharedSnapshot {
    final binding = _engineXmlBinding;
    if (binding == null) return null;
    return _engineEditSource(
      binding.inputRevision,
      _engineBindingEpoch,
      _staleBuild,
    ).snapshot;
  }

  Future<String> _currentXml() async {
    final snapshot = _confirmedSharedSnapshot;
    return snapshot == null
        ? engine.exportBuildXml()
        : splitTreeProgression(snapshot.build!.xml).xml;
  }

  Future<String> _savedXml() async {
    if (hasSharedTree) return _currentXml();
    final xml = await _currentXml();
    final id = state.library.activeId;
    if (sharedLibrary case final shared? when id != null)
      return shared.withCurrentNotes(id, xml);
    return xml;
  }

  Future<String?> exportXml() async {
    String? xml;
    await _run(() async {
      if (state.report == null) return;
      xml = await _exportedXml();
    });
    return xml;
  }

  Future<String> _exportedXml() async {
    if (_confirmedSharedSnapshot case final snapshot?)
      return snapshot.build!.xml;
    final xml = await _savedXml();
    final key = progressionKey;
    if (key == null) return xml;
    return attachTreeProgression(xml, (
      version: key.version,
      characterClass: key.characterClass,
      steps: await progressionRepository(key).load(),
    ));
  }

  void editDraft(String value) {
    _update(state.copyWith(draft: (xml: value, edited: true)));
    _saveDraft(value);
  }

  Future<void> _saveDraft(String value) async {
    try {
      await session.saveDraft(value);
    } catch (error) {
      reportPersistenceError('Не удалось сохранить черновик XML: $error');
    }
  }

  void reportPersistenceError(Object error) {
    _update(state.copyWith(operation: (busy: state.busy, error: '$error')));
    addLog('$error');
  }

  Future<void> checkpointBeforeExit() async {
    if (_initialization case final initialization?) {
      await initialization;
      if (state.error case final error?) throw StateError(error);
    }
    await checkpoint();
  }

  Future<void> finishScheduledExit() async {
    while (!isClosed && state.busy) {
      await stream.firstWhere((value) => !value.busy, orElse: () => state);
    }
    if (!isClosed) await checkpoint(closePob: true);
  }

  Future<void> checkpoint({bool closePob = false}) => _protectExit(() async {
    await session.saveDraft(state.draftXml);
    await _flushText();
    await _checkpointBuild();
    if (closePob) await pobWindow.closeLaunchedWindows();
  });

  Future<List<CleanupEntry>> previewProfileCleanup() async {
    // Загрузка текстур меняет состав и размер кеша, пока строится список.
    await waitForTreeArtwork();
    return components.profileCleanup.preview();
  }

  Future<CleanupResult> cleanProfile(Set<CleanupEntry> selected) async {
    late CleanupResult result;
    await _protectExit(() async {
      await _treeArtworkLoad;
      result = await components.cleanProfile(selected);
      treeIcons.clear();
    });
    return result;
  }

  Future<void> closeLaunchedPob() =>
      _protectExit(pobWindow.closeLaunchedWindows);

  Future<void> _protectExit(Future<void> Function() action) async {
    if (state.busy) throw StateError('Дождитесь завершения текущей операции');
    _update(state.copyWith(operation: (busy: true, error: state.error)));
    try {
      await action();
    } finally {
      _update(state.copyWith(operation: (busy: false, error: state.error)));
    }
  }

  Future<void> _checkpointBuild() async {
    if (sharedLibrary != null) return;
    if (!engine.connected || state.report == null) return;
    if (state.document?.stale == true) {
      await _readReport();
    }
    await session.save(await _currentXml());
  }

  Future<void> _flushText() async {
    await session.flushText();
    if (sharedLibrary case final shared?) await shared.flushText();
  }

  @override
  Future<void> close() async {
    _closing = true;
    await engineSession.close();
    await _primaryOpening;
    _buildChangeDelay?.cancel();
    await _buildChanges?.cancel();
    await _buildSync?.future;
    await _componentChange;
    await _progressionChanges.close();
    await _mcpEditor?.close();
    await _flushText();
    await _closeTradeSearch();
    await engine.close();
    await _treeArtworkLoad;
    await components.profileUse?.close();
    await super.close();
  }
}
