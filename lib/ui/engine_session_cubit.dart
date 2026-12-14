import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:grpc/grpc.dart';

import '../data/engine_session_client.dart';
import '../data/mcp_editor_gateway.dart';
import '../domain/build_report.dart';
import '../domain/engine_session.dart';

class EngineSessionState {
  const EngineSessionState({
    this.options = const EngineOptions(),
    this.snapshot,
    this.connected = false,
    this.connecting = false,
    this.message = 'Общая сессия не подключена',
    this.changes = const [],
  });
  final EngineOptions options;
  final EngineSnapshot? snapshot;
  final bool connected;
  final bool connecting;
  final String message;
  final List<EngineChange> changes;
}

typedef EngineSupportOffer = ({
  String sessionId,
  int connectionId,
  EngineSupportSelection selection,
  EngineSupportPreview preview,
});

typedef EngineEquipmentOffer = ({
  String sessionId,
  int connectionId,
  EngineEquipmentEdit edit,
  EngineEquipmentPreview preview,
});

typedef EngineJewelOffer = ({
  String sessionId,
  int connectionId,
  EngineJewelEdit edit,
  EngineBuildComparison preview,
});

typedef EngineTreeOffer = EngineTreePreviewOffer;

class EngineSessionCubit extends Cubit<EngineSessionState> {
  EngineSessionCubit({
    Future<EngineConnection> Function(EngineOptions)? open,
    this.onSnapshot,
    this.onConnectionLost,
  }) : _open = open ?? EngineSessionClient.open,
       super(const EngineSessionState());
  final Future<EngineConnection> Function(EngineOptions) _open;
  final Future<void> Function(EngineSnapshot)? onSnapshot;
  final void Function()? onConnectionLost;
  EngineConnection? _connection;

  String? get serverVersion => switch (_connection) {
    final EngineSessionClient client when state.connected =>
      client.serverVersion,
    _ => null,
  };

  EngineWorkshopReader? get workshopReader => switch (_connection) {
    final EngineWorkshopReader reader when state.connected => reader,
    _ => null,
  };
  EngineSkillSupportReader? get skillSupportReader => switch (_connection) {
    final EngineSkillSupportReader reader
        when state.connected && reader.supportsSkillComparison =>
      reader,
    _ => null,
  };
  // Подписка закрывается в _disposeConnection при смене сессии и close.
  // ignore: cancel_subscriptions
  StreamSubscription<EngineChange>? _watch;
  Timer? _retry;
  int _generation = 0;
  int _connectionId = 0;
  int _watchRevision = 0;
  Future<void> _applying = Future.value();
  final _pendingWrites = <String, Completer<EngineSnapshot?>>{};

  Future<void> connect(
    EngineOptions options, {
    String? createName,
    String? createXml,
    Future<EngineSnapshot> Function(EngineConnection)? initialSnapshot,
  }) async {
    final releasing = disconnect();
    final generation = _generation;
    await releasing;
    if (generation != _generation || isClosed) return;
    emit(
      EngineSessionState(
        options: options,
        connecting: true,
        message: 'Подключение…',
      ),
    );
    try {
      final connection = await _open(options);
      if (generation != _generation) {
        await connection.close();
        return;
      }
      _connection = connection;
      final snapshot = initialSnapshot != null
          ? await initialSnapshot(connection)
          : createName == null
          ? await connection.snapshot(options.sessionId)
          : await connection.create(
              options.sessionId,
              createName,
              engineRequestId(),
              xml: createXml,
            );
      if (generation != _generation) return;
      _accept(EngineChange(snapshot: snapshot, kind: 'snapshot'), generation);
      _subscribe(connection, snapshot.revision, generation);
    } catch (error) {
      if (generation != _generation) return;
      await _disposeConnection();
      emit(EngineSessionState(options: options, message: engineError(error)));
      rethrow;
    }
  }

  Future<void> connectPrepared(
    EngineOptions options,
    Future<EngineSnapshot> Function(EngineConnection) prepare,
    void Function(EngineSnapshot) activate,
  ) async {
    final previousGeneration = _generation;
    final connection = await _open(options);
    var attached = false;
    try {
      final snapshot = await prepare(connection);
      _checkGeneration(previousGeneration);
      final releasing = disconnect();
      final generation = _generation;
      await releasing;
      _checkGeneration(generation);
      _connection = connection;
      attached = true;
      emit(EngineSessionState(options: options));
      _accept(EngineChange(snapshot: snapshot, kind: 'snapshot'), generation);
      activate(snapshot);
      _subscribe(connection, snapshot.revision, generation);
    } finally {
      if (!attached) await connection.close();
    }
  }

  void _checkGeneration(int generation) {
    if (generation != _generation || isClosed) {
      throw StateError('Подключение к общей сессии изменилось');
    }
  }

  void _subscribe(EngineConnection connection, int revision, int generation) {
    _watchRevision = revision;
    final id = _connectionId;
    void lost(Object error) {
      if (id == _connectionId) _lost(error, generation);
    }

    _watch = connection
        .watch(state.options.sessionId, revision)
        .listen(
          (event) {
            if (id != _connectionId ||
                event.snapshot.revision <= _watchRevision)
              return;
            _watchRevision = event.snapshot.revision;
            _accept(event, generation);
          },
          onError: lost,
          onDone: () => lost(StateError('Поток изменений закрыт')),
          cancelOnError: true,
        );
  }

  void _accept(EngineChange event, int generation) {
    if (generation != _generation || isClosed) return;
    final latest = state.snapshot;
    final advances = event.snapshot.revision > (latest?.revision ?? 0);
    final changes = [...state.changes, event];
    emit(
      EngineSessionState(
        options: state.options,
        snapshot: advances ? event.snapshot : latest,
        connected: true,
        message: event.snapshot.revision >= (latest?.revision ?? 0)
            ? event.description
            : state.message,
        changes: List.unmodifiable(
          changes.skip(changes.length > 8 ? changes.length - 8 : 0),
        ),
      ),
    );
    if (advances) _queueSnapshot(event.snapshot, generation);
    _pendingWrites.remove(event.requestId)?.complete(event.snapshot);
  }

  void _queueSnapshot(EngineSnapshot snapshot, int generation) {
    final id = _connectionId;
    _applying = _applying.then((_) async {
      if (id == _connectionId) await _applySnapshot(snapshot, generation, id);
    });
  }

  Future<void> waitForSnapshot() => _applying;

  Future<void> waitForRevision(String session, int revision) async {
    await waitForEvent(session, revision);
    if (state.snapshot?.sessionId == session) await waitForSnapshot();
  }

  // Обновление вида откладывается до конца правки. Событие движка приходит сразу.
  Future<void> waitForEvent(String session, int revision) async {
    bool waiting(EngineSessionState value) =>
        value.connected &&
        value.snapshot?.sessionId == session &&
        value.snapshot!.revision < revision;
    if (waiting(state)) {
      await stream
          .timeout(
            const Duration(seconds: 10),
            onTimeout: (sink) => sink.close(),
          )
          .firstWhere((value) => !waiting(value), orElse: () => state);
    }
  }

  Future<void> _applySnapshot(
    EngineSnapshot snapshot,
    int generation,
    int connectionId,
  ) async {
    if (generation != _generation) return;
    try {
      await onSnapshot?.call(snapshot);
    } catch (error) {
      if (connectionId != _connectionId || isClosed) return;
      if (error is GrpcError && _mayHaveCommitted(error)) {
        _lost(error, generation);
      } else {
        _status(
          'Не удалось применить снимок: $error',
          connected: state.connected,
          connecting: state.connecting,
        );
      }
    }
  }

  void _status(
    String message, {
    bool connected = true,
    bool connecting = false,
  }) => emit(
    EngineSessionState(
      options: state.options,
      snapshot: state.snapshot,
      connected: connected,
      connecting: connecting,
      message: message,
      changes: state.changes,
    ),
  );

  void _lost(Object error, int generation) {
    if (generation != _generation || _retry != null || isClosed) return;
    final wasConnected = state.connected;
    _connectionId++;
    _status(
      '${engineError(error)}. Переподключение…',
      connected: false,
      connecting: true,
    );
    if (wasConnected) onConnectionLost?.call();
    _retry = Timer(const Duration(seconds: 1), () {
      _retry = null;
      unawaited(_reconnect(generation));
    });
  }

  Future<void> _reconnect(int generation) async {
    if (generation != _generation) return;
    try {
      await _disposeConnection();
      if (generation != _generation) return;
      final connection = await _open(state.options);
      if (generation != _generation) {
        await connection.close();
        return;
      }
      _connection = connection;
      final snapshot = await connection.snapshot(state.options.sessionId);
      if (generation != _generation) return;
      final revision = state.snapshot?.revision ?? 0;
      if (snapshot.revision < revision)
        throw StateError(
          'Сервер вернул более старую сессию; подключите её заново',
        );
      _resumeWatch(connection, snapshot, generation);
    } catch (error) {
      _lost(error, generation);
    }
  }

  void _resumeWatch(
    EngineConnection connection,
    EngineSnapshot snapshot,
    int generation,
  ) {
    emit(
      EngineSessionState(
        options: state.options,
        snapshot: snapshot,
        connected: true,
        message: 'Соединение восстановлено',
        changes: state.changes,
      ),
    );
    _queueSnapshot(snapshot, generation);
    // История и подтверждения запросов догружаются с прежней позиции подписки.
    _subscribe(connection, _watchRevision, generation);
  }

  Future<void> rename(String name) async {
    final current = state.snapshot;
    final connection = _connection;
    if (!state.connected || current == null || connection == null)
      throw StateError('Нет соединения с общей сессией');
    await renameShared(current, name.trim());
  }

  Future<void> setLevel(EngineSnapshot current, int level) async {
    await _write(current, (connection, id) async {
      await connection.setLevel(current, level, id);
      return null;
    });
  }

  Future<EngineSnapshot> setCondition(
    EngineSnapshot current,
    String name,
    Object? value,
  ) => _write(
    current,
    (connection, id) => connection.setCondition(current, name, value, id),
  );

  Future<void> calculate(EngineSnapshot current) =>
      _connectedTo(current).calculate(current, engineRequestId());

  bool get supportsAddSupport =>
      state.connected && (_connection?.supportsAddSupport ?? false);

  Future<EngineSupportPage> findSupports(
    EngineSnapshot current,
    String query,
    int offset,
  ) => _connectedTo(current).findSupports(query, offset);

  Future<EngineSupportOffer> previewSupport(
    EngineSnapshot current,
    EngineSupportSelection selection,
  ) async {
    final connectionId = _connectionId;
    final preview = await _connectedTo(current)
        .previewSupport(current, selection);
    return (
      sessionId: current.sessionId,
      connectionId: connectionId,
      selection: selection,
      preview: preview,
    );
  }

  bool isCurrentSupportOffer(EngineSupportOffer offer) =>
      supportsAddSupport &&
      _isCurrentOffer(
        offer.sessionId,
        offer.connectionId,
        offer.preview.revision,
      );

  Future<void> addSupport(EngineSupportOffer offer) async {
    if (!isCurrentSupportOffer(offer)) {
      throw StateError('Выполните предпросмотр для текущей ревизии');
    }
    if (!offer.preview.compatible) {
      throw StateError('Движок не подтвердил совместимость поддержки');
    }
    final snapshot = state.snapshot!;
    await _write(snapshot, (connection, id) async {
      await connection.addSupport(snapshot, offer.selection, id);
      return null;
    });
  }

  bool get supportsEquipmentPreview =>
      state.connected && (_connection?.supportsEquipmentPreview ?? false);

  Future<EngineEquipmentOffer> previewEquipment(
    EngineSnapshot current,
    EngineEquipmentEdit edit,
  ) async {
    final connectionId = _connectionId;
    final preview = await _connectedTo(current).previewEquipment(current, edit);
    return (
      sessionId: current.sessionId,
      connectionId: connectionId,
      edit: edit,
      preview: preview,
    );
  }

  bool isCurrentEquipmentOffer(EngineEquipmentOffer offer) =>
      supportsEquipmentPreview &&
      _isCurrentOffer(
        offer.sessionId,
        offer.connectionId,
        offer.preview.revision,
      );

  Future<void> editEquipment(EngineEquipmentOffer offer) async {
    if (!isCurrentEquipmentOffer(offer)) {
      throw StateError('Выполните предпросмотр для текущей ревизии');
    }
    final snapshot = state.snapshot!;
    await writeEquipment(snapshot, offer.edit);
  }

  Future<EngineSnapshot> writeEquipment(
    EngineSnapshot current,
    EngineEquipmentEdit edit,
  ) => _write(
    current,
    (connection, id) => connection.editEquipment(current, edit, id),
  );

  Future<EngineSnapshot> selectWeaponSet(
    EngineSnapshot current,
    int weaponSet,
  ) => _write(
    current,
    (connection, id) => connection.selectWeaponSet(current, weaponSet, id),
  );

  bool get supportsTreePreview =>
      state.connected && (_connection?.supportsTreePreview ?? false);

  bool get supportsTreeAttributes =>
      state.connected && (_connection?.supportsTreeAttributes ?? false);

  bool get supportsTreeAllocationModes =>
      state.connected && (_connection?.supportsTreeAllocationModes ?? false);

  bool get supportsTreeSockets =>
      state.connected && (_connection?.supportsTreeSockets ?? false);

  bool get supportsTreeJewels =>
      state.connected && (_connection?.supportsTreeJewels ?? false);

  Future<EngineJewelOffer> previewJewel(
    EngineSnapshot current,
    EngineJewelEdit edit,
  ) async {
    final connectionId = _connectionId;
    final preview = await _connectedTo(current).previewJewel(current, edit);
    return (
      sessionId: current.sessionId,
      connectionId: connectionId,
      edit: edit,
      preview: preview,
    );
  }

  bool isCurrentJewelOffer(EngineJewelOffer offer) =>
      supportsTreeJewels &&
      _isCurrentOffer(
        offer.sessionId,
        offer.connectionId,
        offer.preview.revision,
      );

  Future<EngineSnapshot> editJewel(EngineJewelOffer offer) async {
    if (!isCurrentJewelOffer(offer)) {
      throw StateError('Выполните предпросмотр для текущей ревизии');
    }
    final snapshot = state.snapshot!;
    return _write(
      snapshot,
      (connection, id) => connection.editJewel(snapshot, offer.edit, id),
    );
  }

  Future<EnginePassivePage> findPassives(
    EngineSnapshot current,
    String version,
    String query,
    int offset,
  ) => _connectedTo(current).findPassives(version, query, offset);

  Future<EngineTreeOffer> previewTree(
    EngineSnapshot current,
    EngineTreeEdit edit,
  ) async {
    final connectionId = _connectionId;
    final preview = await _connectedTo(current).previewTree(current, edit);
    return (
      sessionId: current.sessionId,
      connectionId: connectionId,
      edit: edit,
      preview: preview,
    );
  }

  bool isCurrentTreeOffer(EngineTreeOffer offer) =>
      supportsTreePreview &&
      _isCurrentOffer(
        offer.sessionId,
        offer.connectionId,
        offer.preview.comparison.revision,
      );

  Future<EngineSnapshot> editTree(EngineTreeOffer offer) async {
    if (!isCurrentTreeOffer(offer)) {
      throw StateError('Выполните предпросмотр для текущей ревизии');
    }
    final snapshot = state.snapshot!;
    return _write(
      snapshot,
      (connection, id) => connection.editTree(snapshot, offer.edit, id),
    );
  }

  Future<EngineSnapshot> selectTreeSpec(
    EngineSnapshot current,
    int spec,
  ) async {
    if (current.build?.tree?.spec == spec) return current;
    final connection = _connectedTo(current);
    if (!connection.supportsTreeSpecs) {
      throw StateError('Дерево пока недоступно');
    }
    return _write(
      current,
      (connection, id) => connection.selectTreeSpec(current, spec, id),
    );
  }

  Future<EngineSnapshot> selectTreeClass(
    EngineSnapshot current,
    EngineTreeClassEdit edit,
  ) async {
    final connection = _connectedTo(current);
    if (!connection.supportsTreeClass) {
      throw StateError('Для смены класса обновите движок.');
    }
    return _write(
      current,
      (connection, id) => connection.selectTreeClass(current, edit, id),
    );
  }

  bool get supportsSkillGroups => switch (_connection) {
    final EngineSkillGroupWriter writer when state.connected =>
      writer.supportsSkillGroups,
    _ => false,
  };

  Future<EngineSnapshot> editSkillGroup(
    EngineSnapshot current,
    EngineSkillGroupEdit edit,
  ) => _write(
    current,
    (connection, id) => (connection as EngineSkillGroupWriter).editSkillGroup(
      current,
      edit,
      id,
    ),
  );

  bool get supportsSkillChoice => switch (_connection) {
    final EngineSkillChoiceWriter writer when state.connected =>
      writer.supportsSkillChoice,
    _ => false,
  };

  Future<EngineSnapshot> chooseSkill(
    EngineSnapshot current,
    String control,
    int id,
  ) => _writeWithUnchangedXmlRetry(
    current,
    (connection, snapshot, requestId) => (connection as EngineSkillChoiceWriter)
        .chooseSkill(snapshot, control, id, requestId),
  );

  Future<EngineSnapshot> _writeWithUnchangedXmlRetry(
    EngineSnapshot current,
    Future<EngineSnapshot> Function(EngineConnection, EngineSnapshot, String)
    send,
  ) async {
    final connection = _connectedTo(current);
    final connectionId = _connectionId;
    Future<EngineSnapshot> write(EngineSnapshot snapshot) => _confirmWrite(
      snapshot,
      (connection, requestId) => send(connection, snapshot, requestId),
    );
    try {
      try {
        return await write(current);
      } on GrpcError catch (error) {
        if (error.code != StatusCode.aborted) rethrow;
        final fresh = await connection.snapshot(current.sessionId);
        if (!_canRetryUnchangedXml(current, fresh, connectionId)) rethrow;
        return await write(fresh);
      }
    } on GrpcError catch (error) {
      throw StateError(engineError(error));
    }
  }

  bool _canRetryUnchangedXml(
    EngineSnapshot previous,
    EngineSnapshot fresh,
    int connectionId,
  ) {
    final build = previous.build;
    return state.connected &&
        connectionId == _connectionId &&
        state.snapshot?.sessionId == previous.sessionId &&
        fresh.sessionId == previous.sessionId &&
        fresh.revision > previous.revision &&
        build != null &&
        fresh.build?.inputRevision == build.inputRevision &&
        fresh.build?.xml == build.xml;
  }

  Future<EngineSnapshot> replaceBuild(
    EngineSnapshot current,
    String xml, {
    bool retryAfterCalculation = false,
  }) {
    if (retryAfterCalculation) {
      return _writeWithUnchangedXmlRetry(
        current,
        (connection, snapshot, id) =>
            connection.replaceBuild(snapshot, xml, id),
      );
    }
    return _write(
      current,
      (connection, id) => connection.replaceBuild(current, xml, id),
    );
  }

  EngineBuildHistoryClient? get _historyClient => switch (_connection) {
    final EngineBuildHistoryClient capability => capability,
    _ => null,
  };

  bool get supportsBuildHistory => _historyClient?.supportsBuildHistory == true;
  bool get supportsBuildNotes => _historyClient?.supportsBuildNotes == true;

  bool get supportsBuildProgression => switch (_connection) {
    final EngineProgressionWriter writer => writer.supportsBuildProgression,
    _ => false,
  };

  Future<EngineSnapshot> applyBuildProgression(
    EngineSnapshot current,
    String candidate,
    Set<int>? startingNodes,
  ) => _write(
    current,
    (connection, id) => (connection as EngineProgressionWriter)
        .applyBuildProgression(current, candidate, startingNodes, id),
  );

  Future<EngineBuildHistory> readBuildHistory(EngineSnapshot current) =>
      (_connectedTo(current) as EngineBuildHistoryClient).readBuildHistory(
        current.sessionId,
      );

  Future<EngineSnapshot> moveBuildHistory(
    EngineSnapshot current,
    String action,
  ) => _write(
    current,
    (connection, id) => (connection as EngineBuildHistoryClient)
        .moveBuildHistory(current, action, id),
  );

  Future<EngineSnapshot> editBuildNotes(EngineSnapshot current, String text) =>
      _writeWithUnchangedXmlRetry(
        current,
        (connection, snapshot, id) => (connection as EngineBuildHistoryClient)
            .editBuildNotes(snapshot, text, id),
      );

  Future<Future<void> Function()?> openEditorBridge(
    McpEditorRequest execute,
    Future<void> Function(JsonMap) afterReply,
  ) async {
    final current = state.snapshot;
    if (!state.connected || current == null) return null;
    return _connectedTo(current)
        .openEditorBridge(current.sessionId, execute, afterReply);
  }

  Future<EngineSnapshot> renameShared(EngineSnapshot current, String name) =>
      _write(current, (connection, id) => connection.rename(current, name, id));

  Future<EngineSnapshot> _write(
    EngineSnapshot current,
    Future<EngineSnapshot?> Function(EngineConnection, String) send,
  ) async {
    try {
      return await _confirmWrite(current, send);
    } on GrpcError catch (error) {
      throw StateError(engineError(error));
    }
  }

  Future<EngineSnapshot> _confirmWrite(
    EngineSnapshot current,
    Future<EngineSnapshot?> Function(EngineConnection, String) send,
  ) async {
    final connection = _connectedTo(current);
    final id = engineRequestId();
    final accepted = _pendingWrites[id] = Completer<EngineSnapshot?>();
    final confirmation = accepted.future.then(
      (snapshot) =>
          snapshot ??
          (throw StateError('Подключение к общей сессии изменилось')),
    );
    try {
      final sent = _sendWrite(() => send(connection, id), accepted)
          .then<EngineSnapshot>((reply) {
            if (reply?.revision == current.revision) return current;
            return confirmation.timeout(
              const Duration(seconds: 15),
              onTimeout: () =>
                  throw StateError('Нет подтверждения правки от движка'),
            );
          });
      return await Future.any([confirmation, sent]);
    } finally {
      _pendingWrites.remove(id);
    }
  }

  Future<EngineSnapshot?> _sendWrite(
    Future<EngineSnapshot?> Function() send,
    Completer<EngineSnapshot?> accepted,
  ) async {
    try {
      return await send();
    } on GrpcError catch (error) {
      if (!_mayHaveCommitted(error)) rethrow;
    }
    if (accepted.isCompleted || !state.connected) return null;
    try {
      // Повторяет тот же запрос, включая исходную ревизию и request_id.
      return await send();
    } on GrpcError catch (error) {
      if (!_mayHaveCommitted(error)) rethrow;
      return null;
    }
  }

  bool _mayHaveCommitted(GrpcError error) =>
      error.code == StatusCode.unavailable ||
      error.code == StatusCode.deadlineExceeded;

  bool _isCurrentOffer(String sessionId, int connectionId, int revision) =>
      connectionId == _connectionId &&
      sessionId == state.snapshot?.sessionId &&
      revision == state.snapshot?.revision;

  EngineConnection _connectedTo(EngineSnapshot current) {
    final connection = _connection;
    if (!state.connected ||
        connection == null ||
        state.snapshot?.sessionId != current.sessionId) {
      throw StateError('Нет соединения с общей сессией');
    }
    return connection;
  }

  Future<void> _disposeConnection() async {
    _connectionId++;
    final watch = _watch;
    final connection = _connection;
    _watch = null;
    _connection = null;
    await watch?.cancel();
    await connection?.close();
  }

  Future<void> disconnect() async {
    _generation++;
    _watchRevision = 0;
    for (final pending in _pendingWrites.values) {
      pending.complete(null);
    }
    _pendingWrites.clear();
    _retry?.cancel();
    _retry = null;
    await _disposeConnection();
    if (!isClosed) emit(EngineSessionState(options: state.options));
  }

  @override
  Future<void> close() async {
    await disconnect();
    await super.close();
  }
}

String engineError(Object error) => switch (error) {
  GrpcError(code: StatusCode.notFound) => 'Сессия не найдена. Создайте её явно',
  GrpcError(code: StatusCode.alreadyExists) =>
    'Сессия уже существует. Подключитесь без создания',
  GrpcError(code: StatusCode.aborted) =>
    'Сборка изменилась. Дождитесь новой ревизии и повторите действие',
  GrpcError(code: StatusCode.unavailable) => 'Движок недоступен',
  _ => '$error',
};
