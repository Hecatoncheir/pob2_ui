import '../data/bundled_engine.dart';

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/mcp_editor_gateway.dart';
import '../domain/build_report.dart';
import '../domain/app_info.dart';
import 'shell_bloc.dart';
import 'workshop_cubit.dart';
import 'mcp_editor_commands.dart';
import 'mcp_activity_cubit.dart';
import 'mcp_activity_result.dart';

typedef McpEditorChange = ({WorkshopTab tab, int? node, int revision});
typedef McpEditorState = ({
  bool busy,
  String? command,
  String? error,
  McpEditorChange? change,
});

const _off = (busy: false, command: null, error: null, change: null);
const _create = 'pob_create_build';
const _engineActivity = 'pob_editor_engine_activity';
const _engineEdits = {'edit_build', 'import_build', 'move_build_history'};
typedef _NativeCall = ({int id, String tool, String session, String? build});
const _reads = {
  'pob_catalog',
  'pob_check_build',
  'pob_export_xml',
  'pob_inspect_item',
  'pob_node_tooltip',
  'pob_render_image',
  'pob_get_tree',
  'pob_tree_icons',
  'pob_tree_textures',
  'pob_tree_hover',
  'pob_node_power',
  'pob_gem_icons',
  'pob_gem_supports',
  'pob_preview_support',
  'pob_compare_supports',
  'pob_gem_tooltip',
  'pob_compare_item',
  'pob_trade_catalog',
  'pob_trade_search',
  'pob_trade_prices',
  'pob_trade_analyze_build',
  'pob_trade_compare_items',
};
const _edits = {
  'pob_tree_action': WorkshopTab.tree,
  'pob_add_item': WorkshopTab.items,
  'pob_equip_item': WorkshopTab.items,
  'pob_select_weapon_set': WorkshopTab.items,
  'pob_add_skill_group': WorkshopTab.skills,
  'pob_update_skill_group': WorkshopTab.skills,
  'pob_delete_skill_group': WorkshopTab.skills,
  'pob_select_main_skill': WorkshopTab.skills,
  'pob_set_config': WorkshopTab.conditions,
  'pob_set_custom_mods': WorkshopTab.conditions,
  'pob_tree_options': WorkshopTab.tree,
  'pob_import_character': WorkshopTab.tree,
};

class McpEditorCubit extends Cubit<McpEditorState> {
  McpEditorCubit(this.model)
    : _gateway = McpEditorGateway(model.components.store.root),
      super(_off);

  final WorkshopCubit model;
  final activity = McpActivityCubit();
  final McpEditorGateway _gateway;
  Future<void>? _starting;
  int _bridgeGeneration = 0;
  Future<void>? _bridgeUpdates;
  StreamSubscription<String?>? _bridgeWatch;
  Future<void> Function()? _closeBridge;
  bool _closing = false;
  bool _creating = false;
  bool remoteChanging = false;
  bool _executing = false;
  _NativeCall? _nativeCall;
  Timer? _nativeDeadline;
  int _uiChanges = 0;
  Future<void>? _jobFuture;
  JsonMap _job = const {'state': 'idle'};
  int _jobId = 0;
  Future<void> Function()? closePermissionDialog;
  bool Function()? permissionDialogCurrent;
  Future<JsonMap> Function(JsonMap arguments)? uiAction;
  JsonMap Function()? uiStatus;
  Future<void> Function(String action)? lifecycleAction;
  late final commands = McpEditorCommands(model);
  String? _buildId;
  BuildReport? _report;
  int _revision = 0;

  bool get enabled => state.command != null;
  bool get canEnable => model.ready;

  Future<void> enable() async {
    if (enabled || state.busy || _closing) return;
    final id = model.state.library.activeId;
    if (!canEnable || model.state.busy) return;
    emit((busy: true, command: null, error: null, change: null));
    final starting = _start(id);
    _starting = starting;
    await starting;
    _starting = null;
  }

  Future<void> _start(String? id) async {
    try {
      final command = _connectionText();
      if (_closing || !_matches(id)) {
        if (!_closing) emit(_off);
        return;
      }
      await _gateway.start(_execute, afterReply: _afterReply);
      if (_closing || !_matches(id)) {
        await disable();
        return;
      }
      _buildId = id;
      _report = model.state.report;
      _revision = 0;
      emit((busy: false, command: command, error: null, change: null));
      _watchBridge();
      await _refreshBridge();
    } catch (_) {
      if (!_closing) {
        emit((
          busy: false,
          command: null,
          error: 'Не удалось включить правки через pob2mcp. Проверьте установку PoB2Engine.',
          change: null,
        ));
      }
    }
  }

  void _watchBridge() {
    _bridgeWatch = model.engineSession.stream
        .map((state) => state.connected ? state.snapshot?.sessionId : null)
        .distinct()
        .listen((_) => unawaited(_refreshBridge()));
  }

  Future<void> _refreshBridge() {
    final generation = ++_bridgeGeneration;
    final pending = _bridgeUpdates;
    return _bridgeUpdates = pending == null
        ? _replaceBridge(generation)
        : pending.then((_) => _replaceBridge(generation));
  }

  Future<void> _replaceBridge(int generation) async {
    try {
      final previous = _closeBridge;
      _closeBridge = null;
      await previous?.call();
      if (!_canBridge(generation)) return;
      final close = await model.engineSession.openEditorBridge(
        _execute,
        _afterReply,
      );
      if (_canBridge(generation)) {
        _closeBridge = close;
      } else {
        await close?.call();
      }
    } catch (error) {
      if (_canBridge(generation)) model.addLog('Канал окна PoB II: $error');
    }
  }

  bool _canBridge(int generation) =>
      generation == _bridgeGeneration &&
      !_closing &&
      enabled &&
      model.hasSharedTree &&
      _matches(_buildId);

  bool _matches(String? id) => canEnable && model.state.library.activeId == id;

  void checkBuild() {
    if (!enabled || remoteChanging || _uiChanges > 0 || _creating && canEnable)
      return;
    if (_matches(_buildId)) return;
    if (_followsNativeRename()) {
      _buildId = model.state.library.activeId;
    } else {
      unawaited(disable());
    }
  }

  bool _followsNativeRename() {
    final snapshot = model.engineSession.state.snapshot;
    final call = _nativeCall;
    return call?.tool == 'rename_build' &&
        snapshot?.sessionId == call?.session &&
        snapshot?.buildName == model.state.library.active?.title;
  }

  Future<void> disable() async {
    _clearNativeCall();
    activity.clear();
    _buildId = null;
    _bridgeGeneration++;
    if (!_closing) emit((busy: true, command: null, error: null, change: null));
    final stopping = _gateway.stop();
    if (_bridgeUpdates != null) await _stopEditorBridge();
    await stopping;
    if (!_closing) emit(_off);
  }

  Future<void> _stopEditorBridge() async {
    await _bridgeWatch?.cancel();
    _bridgeWatch = null;
    await _bridgeUpdates;
    _bridgeUpdates = null;
    await _closeBridge?.call();
    _closeBridge = null;
  }

  String _connectionText() {
    final engine =
        model.components.engineExecutable ?? defaultEngineExecutable();
    final settings = const JsonEncoder.withIndent('  ').convert({
      'command': mcpExecutable(engine),
      'args': ['--endpoint', _gateway.endpoint.path],
    });
    return 'add mcp pob2mcp\n$settings';
  }

  Future<JsonMap> _execute(
    String tool,
    JsonMap arguments,
    int? revision,
  ) async {
    if (tool == _engineActivity) return _handleEngineActivity(arguments);
    final appRead = mcpApplicationRead(tool, arguments);
    _checkAccess(tool, appRead || _reads.contains(tool), arguments);
    if (_nativeCall != null) {
      if (appRead &&
          (tool == 'pob_editor_status' ||
              tool == 'pob_editor_job' ||
              tool == 'pob_editor_ui')) {
        return _dispatch(tool, arguments, revision, appRead);
      }
      _throwBusy();
    }
    return activity.track(
      tool,
      arguments,
      () => _dispatch(tool, arguments, revision, appRead),
      summarize: (reply) => _summarize(tool, arguments, reply),
      build: () => model.state.library.active?.title,
    );
  }

  McpActivityResult? _summarize(String tool, JsonMap args, JsonMap reply) {
    final build = model.state.library.active?.title;
    if (tool == 'pob_editor_library' && args['action'] == 'copy') {
      return McpActivityResult(build: build, message: 'Создана копия сборки.');
    }
    return McpActivityResult.fromResult(
      jsonMap(reply['result']),
      build,
      editedReport: (_edits.containsKey(tool) || tool == _create)
          ? model.state.report?.raw
          : null,
    );
  }

  Future<JsonMap> _handleEngineActivity(JsonMap args) async {
    if (!enabled) _checkAccess('pob_editor_status', true, args);
    return switch (args['action']) {
      'begin' => _beginEngineActivity(args),
      'finish' => _finishEngineActivity(args),
      _ => throw const McpEditorFault(
        'INVALID_REQUEST',
        'Неизвестная команда.',
      ),
    };
  }

  JsonMap _beginEngineActivity(JsonMap args) {
    final tool = mcpRequiredText(args, 'tool');
    _checkAccess(tool, args['write'] == false, args);
    if (_executing || _nativeCall != null || _uiChanges > 0) _throwBusy();
    final session = model.engineSession.state;
    final snapshot = session.snapshot;
    if (snapshot == null || !session.connected || !model.hasSharedTree) {
      throw const McpEditorFault(
        'ENGINE_DISCONNECTED',
        'Откройте сборку в PoB II.',
      );
    }
    final id = activity.begin(tool);
    _nativeCall = (
      id: id,
      tool: tool,
      session: snapshot.sessionId,
      build: model.state.library.active?.title,
    );
    _nativeDeadline = Timer(
      const Duration(minutes: 7),
      () => unawaited(_finishEngineActivity({'operation': id, 'failed': true})),
    );
    return _reply({
      'operation': id,
      'session': snapshot.sessionId,
      'profile': session.options.profile,
      'runtimeDirectory': session.options.runtimeDirectory,
      'dataDirectory': session.options.dataDirectory,
    });
  }

  Future<JsonMap> _finishEngineActivity(JsonMap args) async {
    final call = _nativeCall;
    if (call == null || call.id != args['operation']) return _reply({});
    if (args['revision'] case final int revision) {
      await model.engineSession.waitForRevision(call.session, revision);
    }
    if (_nativeCall != call) return _reply({});
    _clearNativeCall();
    _syncRevision();
    final build = model.engineSession.state.snapshot?.sessionId == call.session
        ? model.state.library.active?.title
        : call.build;
    final summary = args['failed'] == true
        ? McpActivityResult(
            build: build,
            message: 'Команда MCP завершилась ошибкой.',
          )
        : McpActivityResult.fromResult(
            jsonMap(args['summary']),
            build,
            editedReport: _engineEdits.contains(call.tool)
                ? model.state.report?.raw
                : null,
          );
    activity.finish(call.id, summary);
    return _reply({});
  }

  void _clearNativeCall() {
    _nativeDeadline?.cancel();
    _nativeDeadline = null;
    _nativeCall = null;
  }

  Never _throwBusy() =>
      throw const McpEditorFault('APP_BUSY', 'Выполняется другая команда MCP.');

  Future<JsonMap> _dispatch(
    String tool,
    JsonMap arguments,
    int? revision,
    bool appRead,
  ) async {
    _syncRevision();
    if (tool == 'pob_editor_status') return _reply(_status());
    if (tool == 'pob_editor_job') return _reply(_job);
    if (_uiInteraction(tool, arguments)) {
      return _uiTool(tool, arguments, revision);
    }
    if (_executing) _throwBusy();
    if (_background(tool, arguments)) {
      _checkRevision(revision, arguments['expectedRevision']);
      return _startJob(tool, arguments);
    }
    _executing = true;
    remoteChanging = !appRead && !_reads.contains(tool);
    try {
      if (mcpApplicationTools.contains(tool))
        return await _appTool(tool, arguments, revision, appRead);
      if (tool == 'pob_import_xml') {
        _checkRevision(revision, arguments['expectedRevision']);
        final result = await commands.call('pob_editor_files', {
          'action': 'import_xml',
          'text': arguments['xml'],
        });
        _buildId = model.state.library.activeId;
        _syncRevision();
        return _reply(result);
      }
      if (tool == _create) return await _createBuild(arguments);
      return await _engineTool(tool, arguments, revision);
    } finally {
      remoteChanging = false;
      _executing = false;
      checkBuild();
    }
  }

  bool _background(String tool, JsonMap args) =>
      tool == 'pob_editor_components' &&
      {'update', 'rollback', 'select_installed'}.contains(args['action']);

  Future<JsonMap> _uiTool(String tool, JsonMap args, int? revision) async {
    final read = mcpApplicationRead(tool, args);
    if (!read) _checkRevision(revision, args['expectedRevision']);
    if (!read) _uiChanges++;
    try {
      final result = await _application(tool, args);
      if (!read) {
        _buildId = model.state.library.activeId;
        _revision++;
      }
      _syncRevision();
      final image = result.remove('_image');
      return {
        ..._reply(result),
        if (image is String)
          'content': [
            {'type': 'image', 'mimeType': 'image/png', 'data': image},
          ],
      };
    } finally {
      if (!read) _uiChanges--;
      checkBuild();
    }
  }

  JsonMap _startJob(String tool, JsonMap args) {
    _executing = true;
    remoteChanging = true;
    final id = ++_jobId;
    _job = {
      'id': id,
      'state': 'running',
      'tool': tool,
      'action': args['action'],
    };
    _jobFuture = Future<void>(() async {
      try {
        final result = await _application(tool, args);
        _buildId = model.state.library.activeId;
        _syncRevision();
        _revision++;
        _job = {..._job, 'state': 'complete', 'result': result};
      } catch (error) {
        final code = error is McpEditorFault ? error.code : 'EDITOR_FAILED';
        final message = error is McpEditorFault ? error.message : '$error';
        _job = {
          ..._job,
          'state': 'failed',
          'error': {'code': code, 'message': message},
        };
      } finally {
        remoteChanging = false;
        _executing = false;
        checkBuild();
      }
    });
    return _reply(_job);
  }

  Future<JsonMap> _appTool(
    String tool,
    JsonMap arguments,
    int? revision,
    bool read,
  ) async {
    if (!read) _checkRevision(revision, arguments['expectedRevision']);
    final result = await _application(tool, arguments);
    _buildId = model.state.library.activeId;
    _syncRevision();
    if (!read) _revision++;
    return _reply(result);
  }

  JsonMap _reply(JsonMap result) => {'result': result, 'revision': _revision};

  JsonMap _status() => {
    'appVersion': appVersion,
    'engineVersion': model.engineSession.serverVersion,
    'appBuild': appBuild,
    'processId': pid,
    'enabled': enabled,
    'connectionCommand': state.command,
    'connected': model.workspaceConnected,
    'busy':
        model.state.busy || _executing || _nativeCall != null || _uiChanges > 0,
    'dialogOpen': model.modalOpen?.call() ?? false,
    'canCloseDialog': model.modalOpen?.call() ?? false,
    'activeBuild': model.state.library.activeId,
    'revision': _revision,
    'job': _job,
    'status': model.state.status,
    'error': model.state.error,
    'history': {'undo': model.state.undoCount, 'redo': model.state.redoCount},
    'components': {
      for (final e in model.components.active.entries)
        e.key.name: e.value.toJson(),
    },
    'ui': uiStatus?.call(),
    'capabilities': [
      ...mcpApplicationTools,
      _create,
      'pob_import_xml',
      ..._reads,
      ..._edits.keys,
    ],
    'engineTools': model.engine.tools.toList(),
    'log': model.state.log.reversed.take(20).toList().reversed.toList(),
  };

  Future<JsonMap> _application(String tool, JsonMap args) async {
    if (tool == 'pob_editor_ui') {
      if (args['action'] == 'status') return uiStatus?.call() ?? {};
      final action = uiAction;
      if (action == null)
        throw const McpEditorFault('UNAVAILABLE', 'Интерфейс не подключён.');
      return action(args);
    }
    if (tool != 'pob_editor_app') return commands.call(tool, args);
    return _appAction(args);
  }

  Future<JsonMap> _appAction(JsonMap args) async {
    switch (args['action']) {
      case 'connect':
        await model.connect();
      case 'disconnect':
        await model.disconnectMcpEngine();
      case 'recalculate':
        await model.refreshReport();
      case 'save':
        await model.checkpoint();
      case 'doctor':
        await model.doctor();
      case 'close_dialog':
        if (permissionDialogCurrent?.call() == true) {
          await _closePermissionDialog();
        } else if (uiAction case final action?) {
          return action({'action': 'close_dialog', 'discard': args['discard']});
        } else {
          await _closePermissionDialog();
        }
      case 'disable_access':
        return {'scheduled': 'disable_access'};
      case 'close' || 'restart':
        if (lifecycleAction == null)
          throw const McpEditorFault(
            'UNAVAILABLE',
            'Завершение приложения недоступно.',
          );
        await model.checkpoint();
        return {'scheduled': args['action']};
      default:
        throw const McpEditorFault(
          'INVALID_ARGUMENTS',
          'Неизвестное действие приложения.',
        );
    }
    _checkActionError(args['action']);
    return _status();
  }

  void _checkActionError(Object? action) {
    if (!{'connect', 'recalculate', 'doctor'}.contains(action)) return;
    if (model.state.error case final error?)
      throw McpEditorFault('EDITOR_FAILED', error);
  }

  Future<void> _closePermissionDialog() async {
    final close = closePermissionDialog;
    if (close == null || permissionDialogCurrent?.call() != true) {
      throw const McpEditorFault(
        'DIALOG_PROTECTED',
        'Диалог MCP не открыт; другие диалоги требуют завершения ввода.',
      );
    }
    await close();
  }

  Future<void> _afterReply(JsonMap reply) async {
    if (reply['result'] case {'scheduled': final String action}) {
      if (action == 'disable_access') {
        await disable();
      } else {
        await lifecycleAction?.call(action);
      }
    }
  }

  Future<JsonMap> _engineTool(
    String tool,
    JsonMap arguments,
    int? revision,
  ) async {
    if (!model.workspaceConnected)
      throw const McpEditorFault(
        'ENGINE_DISCONNECTED',
        'Подключите движок через pob_editor_app.',
      );
    if (tool != 'pob_catalog' && model.state.report == null) {
      throw const McpEditorFault(
        'NO_BUILD',
        'Сначала создайте или откройте сборку.',
      );
    }
    if (tool == 'pob_compare_supports') {
      return _reply(await model.compareEditorSupports(arguments));
    }
    final tab = _editorTab(tool, arguments['control']);
    if (tab == null && !_reads.contains(tool)) {
      throw const McpEditorFault(
        'INVALID_REQUEST',
        'Команда недоступна в редакторе PoB II.',
      );
    }
    _syncRevision();
    if (tab != null) _checkRevision(revision, arguments['expectedRevision']);
    final clean = {...arguments}..remove('expectedRevision');
    if (tool == 'pob_render_image') {
      final response = await model.executeMcpEditorRead(tool, clean);
      return {..._reply(response.result), 'content': response.content};
    }
    final result = await model.executeMcpEditorTool(
      tool,
      clean,
      edit: tab != null,
    );
    _syncRevision();
    if (tab != null && enabled) _showChange(tab, clean);
    return {'result': result, 'revision': _revision};
  }

  WorkshopTab? _editorTab(String tool, Object? control) =>
      switch ((tool, control)) {
        (
          'pob_select_main_skill',
          'parts' || 'statSets' || 'minion_count' || 'minion_level',
        ) =>
          WorkshopTab.calculations,
        _ => _edits[tool],
      };

  Future<JsonMap> _createBuild(JsonMap arguments) async {
    _creating = true;
    try {
      final result = await model.createMcpBuild(arguments);
      if (enabled) {
        _buildId = model.state.library.activeId;
        _syncRevision();
        _showChange(WorkshopTab.tree, const {});
      }
      return {'result': result, 'revision': _revision};
    } finally {
      _creating = false;
      checkBuild();
    }
  }

  void _checkAccess(String tool, bool read, JsonMap arguments) {
    if (!enabled || !_matches(_buildId)) {
      throw const McpEditorFault(
        'EDITOR_DISABLED',
        'Включите правки через pob2mcp.',
      );
    }
    if (tool == 'pob_editor_status' || tool == 'pob_editor_job') return;
    if (_uiInteraction(tool, arguments)) return;
    if (model.state.busy || (!read && _protectedDialog(tool))) {
      throw const McpEditorFault(
        'APP_BUSY',
        'Завершите текущую операцию или закройте диалог PoB II.',
      );
    }
  }

  bool _uiInteraction(String tool, JsonMap args) => switch (tool) {
    'pob_editor_ui' => {
      'snapshot',
      'perform',
      'screenshot',
      'gesture',
      'key',
      'close_dialog',
    }.contains(args['action']),
    'pob_editor_app' => args['action'] == 'close_dialog',
    _ => false,
  };

  bool _protectedDialog(String tool) =>
      model.modalOpen?.call() == true &&
      !(tool == 'pob_editor_app' && permissionDialogCurrent?.call() == true);

  void _syncRevision() {
    final current = model.state.report;
    if (identical(_report, current)) return;
    _report = current;
    _revision++;
  }

  void _checkRevision(int? revision, Object? expected) {
    if (revision != _revision || (expected != null && expected != _revision)) {
      throw const McpEditorFault(
        'STALE_REVISION',
        'Сначала получите актуальный отчёт сборки через pob_check_build.',
      );
    }
  }

  void _showChange(WorkshopTab tab, JsonMap arguments) {
    final node = tab == WorkshopTab.tree && arguments['id'] is int
        ? arguments['id'] as int
        : null;
    emit((
      busy: false,
      command: state.command,
      error: null,
      change: (tab: tab, node: node, revision: _revision),
    ));
  }

  @override
  Future<void> close() async {
    _closing = true;
    await _jobFuture;
    await _starting;
    await disable();
    await activity.close();
    await super.close();
  }
}
