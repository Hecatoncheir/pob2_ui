import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:grpc/grpc.dart';
import 'package:material_ui/material_ui.dart';

import 'support/legacy/component_repository.dart';

import 'package:pob2_ui/data/installation_store.dart';
import 'package:pob2_ui/data/engine_session_client.dart';
import 'package:pob2_ui/data/workbench_client.dart';
import 'package:pob2_ui/data/pob_build_library.dart';
import 'package:pob2_ui/domain/engine_session.dart';
import 'package:pob2_ui/ui/engine_session_cubit.dart';
import 'package:pob2_ui/ui/engine_session_view.dart';
import 'package:pob2_ui/ui/workshop_cubit.dart';
import 'package:pob2_ui/ui/workshop_state.dart';

import 'support/engine_connection_fake.dart';
import 'support/temporary_directory.dart';
import 'support/workshop_fixture.dart';
import 'support/dispose_widget_bloc.dart';

class _XmlEngine extends WorkbenchClient {
  @override
  Future<Map<String, dynamic>> call(
    String name, [
    Map<String, dynamic> arguments = const {},
  ]) async => switch (name) {
    'pob_export_xml' => {
      'xml': '<PathOfBuilding2><Build className="Witch" level="90"/><Notes/></PathOfBuilding2>',
    },
    'pob_import_xml' => {},
    'pob_check_build' => {'report': fixture.raw},
    _ => throw StateError(name),
  };
}

class _EquipmentConnection extends FakeEngineConnection {
  final applied = <EngineEquipmentEdit>[];

  @override
  bool get supportsEquipmentPreview => true;

  @override
  Future<EngineEquipmentPreview> previewEquipment(
    EngineSnapshot current,
    EngineEquipmentEdit edit,
  ) async {
    const report = EngineCalculation(status: 'complete', warnings: []);
    return (
      revision: current.revision,
      before: report,
      after: report,
      deltas: const <EngineStatDelta>[],
    );
  }

  @override
  Future<EngineSnapshot> editEquipment(
    EngineSnapshot current,
    EngineEquipmentEdit edit,
    String requestId,
  ) async {
    applied.add(edit);
    return current;
  }
}

class _CalculationConflictConnection extends FakeEngineConnection
    implements EngineSkillChoiceWriter {
  _CalculationConflictConnection(EngineBuild original, this.freshBuild)
    : super(EngineSnapshot('main', 'Начальная', 1, build: original));

  final EngineBuild freshBuild;
  final attemptedRevisions = <int>[];

  @override
  bool get supportsSkillChoice => true;

  @override
  Future<EngineSnapshot> chooseSkill(
    EngineSnapshot snapshot,
    String control,
    int id,
    String requestId,
  ) => _write(snapshot);

  @override
  Future<EngineSnapshot> replaceBuild(
    EngineSnapshot snapshot,
    String xml,
    String requestId,
  ) => _write(snapshot);

  Future<EngineSnapshot> _write(EngineSnapshot snapshot) async {
    attemptedRevisions.add(snapshot.revision);
    if (attemptedRevisions.length == 1) {
      current = EngineSnapshot('main', 'Начальная', 2, build: freshBuild);
      throw const GrpcError.aborted();
    }
    return snapshot;
  }
}

class _SkillGroupConnection extends FakeEngineConnection
    implements EngineSkillGroupWriter {
  final edits =
      <({int revision, EngineSkillGroupEdit edit, String requestId})>[];

  @override
  bool get supportsSkillGroups => true;

  @override
  Future<EngineSnapshot> editSkillGroup(
    EngineSnapshot current,
    EngineSkillGroupEdit edit,
    String requestId,
  ) async {
    edits.add((revision: current.revision, edit: edit, requestId: requestId));
    return EngineSnapshot(
      current.sessionId,
      current.buildName,
      current.revision + 1,
    );
  }
}

class _RenameConnection extends FakeEngineConnection {
  _RenameConnection(this.reply);

  final Future<EngineSnapshot> Function(
    _RenameConnection connection,
    String name,
    String requestId,
  )
  reply;

  @override
  Future<EngineSnapshot> rename(
    EngineSnapshot current,
    String name,
    String requestId,
  ) {
    renames.add((before: current, name: name, requestId: requestId));
    return reply(this, name, requestId);
  }
}

void main() {
  const original = EngineBuild(xml: '<Build/>', level: 1, inputRevision: 1);
  for (final (name, fresh, retry) in [
    ('Расчёт не мешает выбрать умение', original, true),
    (
      'Новая входная ревизия отклоняет выбор умения',
      const EngineBuild(xml: '<Build/>', level: 1, inputRevision: 2),
      false,
    ),
    (
      'Изменённый XML отклоняет выбор умения',
      const EngineBuild(xml: '<Build level="2"/>', level: 2, inputRevision: 1),
      false,
    ),
  ]) {
    test(name, () async {
      final connection = _CalculationConflictConnection(original, fresh);
      final cubit = EngineSessionCubit(open: (_) async => connection);
      addTearDown(connection.events.close);
      addTearDown(cubit.close);

      await cubit.connect(const EngineOptions());
      final choice = cubit.chooseSkill(cubit.state.snapshot!, 'groups', 2);
      if (retry) {
        expect((await choice).revision, 2);
      } else {
        await expectLater(choice, throwsStateError);
      }
      expect(connection.attemptedRevisions, retry ? [1, 2] : [1]);
    });
  }

  for (final changeXml in [false, true]) {
    test(
      changeXml
          ? 'Внешняя правка XML отклоняет сохранение заметки'
          : 'Расчёт не отклоняет сохранение заметки к прежнему XML',
      () async {
        final fresh = changeXml
            ? const EngineBuild(
                xml: '<Build level="2"/>',
                level: 2,
                inputRevision: 1,
              )
            : original;
        final connection = _CalculationConflictConnection(original, fresh);
        final cubit = EngineSessionCubit(open: (_) async => connection);
        addTearDown(connection.events.close);
        addTearDown(cubit.close);
        await cubit.connect(const EngineOptions());

        final save = cubit.replaceBuild(
          cubit.state.snapshot!,
          '<Build><Notes>План</Notes></Build>',
          retryAfterCalculation: true,
        );
        if (changeXml) {
          await expectLater(save, throwsStateError);
        } else {
          expect((await save).revision, 2);
        }
        expect(connection.attemptedRevisions, changeXml ? [1] : [1, 2]);
      },
    );
  }

  test('После переподключения та же ревизия требует новой примерки', () async {
    final first = _EquipmentConnection();
    final second = _EquipmentConnection();
    var next = first;
    final cubit = EngineSessionCubit(open: (_) async => next);
    addTearDown(first.events.close);
    addTearDown(second.events.close);
    addTearDown(cubit.close);

    const options = EngineOptions();
    const edit = (slot: 'Ring 1', raw: 'Rarity: NORMAL\nIron Ring', itemId: 0);
    await cubit.connect(options);
    final original = await cubit.previewEquipment(cubit.state.snapshot!, edit);
    expect(cubit.isCurrentEquipmentOffer(original), isTrue);

    next = second;
    await cubit.connect(options);
    expect(cubit.state.snapshot!.revision, original.preview.revision);
    await expectLater(cubit.editEquipment(original), throwsStateError);
    expect(second.applied, isEmpty);
    final renewed = await cubit.previewEquipment(cubit.state.snapshot!, edit);
    await cubit.editEquipment(renewed);
    expect(second.applied, [edit]);
  });

  test(
    'Последнее подключение отменяет предыдущее до открытия процесса',
    () async {
      final opened = <String>[];
      final connection = FakeEngineConnection();
      final cubit = EngineSessionCubit(
        open: (options) async {
          opened.add(options.profile);
          return connection;
        },
      );
      addTearDown(connection.events.close);
      addTearDown(cubit.close);
      final first = cubit.connect(const EngineOptions(profile: 'first'));
      final second = cubit.connect(const EngineOptions(profile: 'second'));
      await Future.wait([first, second]);
      expect(opened, ['second']);
      expect(cubit.state.options.profile, 'second');
      expect(cubit.state.connected, true);
    },
  );

  test(
    'Привязка следует за именем XML при внешних правках, правке UI и Undo',
    () async {
      final root = await Directory.systemTemp.createTemp('pob2-engine-xml-');
      addTearDown(() => removeTemporaryDirectory(root));
      final builds = await Directory.fromUri(root.uri.resolve('builds/'))
          .create();
      final library = PobBuildLibrary(root);
      await library.configure(builds.path);
      final connection = FakeEngineConnection();
      final model = WorkshopCubit(
        ComponentRepository(store: InstallationStore(root)),
        _XmlEngine(),
        library: library,
        openEngineSession: (_) async => connection,
        initialState: WorkshopState(
          document: (
            report: fixture,
            tree: tree,
            stale: false,
            treeError: null,
          ),
        ),
      );
      addTearDown(connection.events.close);
      addTearDown(model.close);
      await model.renameBuild('Начальная');
      await model.connectEngine(const EngineOptions(), bindCurrentBuild: true);
      await Future<void>.delayed(Duration.zero);
      for (final name in ['CLI', 'MCP']) {
        final changed = model.stream.firstWhere(
          (state) => state.library.active?.title == name && !state.busy,
        );
        connection.change(name);
        await changed.timeout(const Duration(seconds: 3));
        expect(model.state.library.activeId, '$name.xml');
      }
      final renamed = model.stream.firstWhere(
        (state) => state.library.active?.title == 'UI' && !state.busy,
      );
      await model.renameBuild('UI');
      await renamed.timeout(const Duration(seconds: 3));
      expect(connection.renames.single.name, 'UI');
      await model.undo();
      expect(model.state.error, isNull);
      expect(connection.renames.last.name, 'MCP');
      expect(model.state.library.activeId, 'MCP.xml');
      expect((await library.load()).active!.title, 'MCP');
    },
  );

  testWidgets(
    'Внешняя правка сразу показывает имя, ревизию и изменённое поле',
    (tester) async {
      final connection = FakeEngineConnection();
      final cubit = EngineSessionCubit(open: (_) async => connection);
      addTearDown(() async {
        await disposeWidgetBloc(tester, cubit);
        unawaited(connection.events.close());
        await tester.pump();
      });
      await cubit.connect(const EngineOptions());
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: EngineSessionBar(cubit: cubit, configure: () {}),
          ),
        ),
      );
      connection.change('Из MCP');
      await tester.pump();
      expect(find.textContaining('Из MCP · ревизия 2'), findsOneWidget);
      expect(find.textContaining('«Начальная» → «Из MCP»'), findsOneWidget);
      connection.events.add(connection.history.single);
      await tester.pump();
      expect(cubit.state.changes.length, 2);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  test('Переподключение догружает каждую пропущенную ревизию', () async {
    final first = FakeEngineConnection();
    final second = FakeEngineConnection();
    second.change('CLI');
    second.change('MCP');
    var opens = 0;
    final applied = <int>[];
    final cubit = EngineSessionCubit(
      open: (_) async => opens++ == 0 ? first : second,
      onSnapshot: (snapshot) async => applied.add(snapshot.revision),
    );
    addTearDown(first.events.close);
    addTearDown(second.events.close);
    addTearDown(cubit.close);
    await cubit.connect(const EngineOptions());
    final lost = cubit.stream.firstWhere((state) => !state.connected);
    final restored = cubit.stream.firstWhere(
      (state) =>
          state.snapshot?.revision == 3 &&
          state.changes.last.snapshot.revision == 3,
    );
    first.events.addError(StateError('соединение потеряно'));
    expect((await lost.timeout(const Duration(seconds: 2))).connected, false);
    await restored.timeout(const Duration(seconds: 3));
    await cubit.waitForSnapshot();
    expect(second.watchedRevisions, [1]);
    expect(applied, [1, 3]);
    expect(cubit.state.snapshot!.buildName, 'MCP');
    expect(cubit.state.changes.map((event) => event.snapshot.revision), [
      1,
      2,
      3,
    ]);
    await cubit.disconnect();
    expect(second.closed, true);
  });

  test('Правка UI передаёт текущую ревизию и уникальный request_id', () async {
    final connection = FakeEngineConnection();
    final cubit = EngineSessionCubit(open: (_) async => connection);
    addTearDown(connection.events.close);
    addTearDown(cubit.close);
    await cubit.connect(const EngineOptions());
    await Future<void>.delayed(Duration.zero);
    await cubit.rename('Из приложения');
    expect(connection.renames.single.before.revision, 1);
    expect(
      connection.renames.single.requestId,
      matches(RegExp(r'^[a-f0-9]{32}$')),
    );
    expect(cubit.state.snapshot!.buildName, 'Из приложения');
    expect(cubit.state.snapshot!.revision, 2);
  });

  test('Подтверждение после обрыва не откатывает актуальный снимок', () async {
    final second = FakeEngineConnection();
    final lost = Completer<void>();
    final first = _RenameConnection((connection, name, id) async {
      second.change(name, requestId: id);
      second.change('Более новая правка');
      connection.events.addError(const GrpcError.unavailable());
      await lost.future;
      throw const GrpcError.unavailable();
    });
    var opens = 0;
    final cubit = EngineSessionCubit(
      open: (_) async => opens++ == 0 ? first : second,
      onConnectionLost: lost.complete,
    );
    addTearDown(first.events.close);
    addTearDown(second.events.close);
    addTearDown(cubit.close);
    await cubit.connect(const EngineOptions());

    final confirmed = await cubit
        .renameShared(cubit.state.snapshot!, 'Правка UI')
        .timeout(const Duration(seconds: 5));
    expect(confirmed.revision, 2);
    expect(cubit.state.snapshot!.revision, 3);
    expect(cubit.state.snapshot!.buildName, 'Более новая правка');
    expect(first.renames, hasLength(1));
  });

  test('Ответ команды и чужое событие не подтверждают правку', () async {
    final connection = _RenameConnection(
      (_, _, _) async => const EngineSnapshot('main', 'Имя из ответа', 3),
    );
    final cubit = EngineSessionCubit(open: (_) async => connection);
    addTearDown(connection.events.close);
    addTearDown(cubit.close);
    await cubit.connect(const EngineOptions());

    EngineSnapshot? result;
    final saving = cubit
        .renameShared(cubit.state.snapshot!, 'Новое имя')
        .then((snapshot) => result = snapshot);
    await Future<void>.delayed(Duration.zero);
    expect(result, isNull);
    expect(cubit.state.snapshot!.revision, 1);

    connection.change('Внешняя правка');
    await Future<void>.delayed(Duration.zero);
    expect(result, isNull);
    expect(cubit.state.snapshot!.buildName, 'Внешняя правка');

    final id = connection.renames.single.requestId;
    connection.change('Подтверждённое имя', requestId: id);
    expect(await saving, same(connection.current));
  });

  test(
    'Применение поддержки ждёт события группы с тем же request_id',
    () async {
      final connection = _SkillGroupConnection();
      final cubit = EngineSessionCubit(open: (_) async => connection);
      addTearDown(connection.events.close);
      addTearDown(cubit.close);
      await cubit.connect(const EngineOptions());
      const EngineSkillGroupEdit edit = (
        id: 1,
        label: '',
        delete: false,
        gems: [
          {'id': 'pierce', 'level': 1, 'quality': 0},
        ],
      );
      EngineSnapshot? confirmed;
      final saving = cubit
          .editSkillGroup(cubit.state.snapshot!, edit)
          .then((snapshot) => confirmed = snapshot);
      await Future<void>.delayed(Duration.zero);
      final request = connection.edits.single;
      expect(request.revision, 1);
      expect(request.requestId, isNotEmpty);
      expect(request.edit, edit);
      expect(confirmed, isNull);
      expect(cubit.state.snapshot!.revision, 1);

      connection.events.add(
        EngineChange(
          snapshot: connection.current,
          kind: 'snapshot',
          requestId: 'external',
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(confirmed, isNull);
      connection.events.add(
        EngineChange(
          snapshot: const EngineSnapshot('main', 'Начальная', 2),
          kind: 'edited',
          requestId: request.requestId,
        ),
      );
      expect((await saving).revision, 2);
    },
  );

  test('Подтверждение из потока завершает запись до ответа команды', () async {
    final reply = Completer<EngineSnapshot>();
    final connection = _RenameConnection((_, _, _) => reply.future);
    final cubit = EngineSessionCubit(open: (_) async => connection);
    addTearDown(connection.events.close);
    addTearDown(cubit.close);
    await cubit.connect(const EngineOptions());

    final saving = cubit.renameShared(cubit.state.snapshot!, 'Новое имя');
    final id = connection.renames.single.requestId;
    connection.change('Новое имя', requestId: id);
    expect(
      await saving.timeout(const Duration(seconds: 1)),
      connection.current,
    );
    // Ответ первого вызова теряется уже после принятия правки.
    reply.completeError(const GrpcError.unavailable());
    await Future<void>.delayed(Duration.zero);
    expect(connection.renames, hasLength(1));
  });

  test('При потере ответа повтор сохраняет ревизию и request_id', () async {
    final connection = _RenameConnection((connection, name, id) async {
      if (connection.renames.length == 1) {
        throw const GrpcError.deadlineExceeded();
      }
      connection.change(name, requestId: id);
      return connection.current;
    });
    final cubit = EngineSessionCubit(open: (_) async => connection);
    addTearDown(connection.events.close);
    addTearDown(cubit.close);
    await cubit.connect(const EngineOptions());

    final confirmed = await cubit.renameShared(
      cubit.state.snapshot!,
      'Новое имя',
    );
    final id = connection.renames.first.requestId;
    expect(connection.renames.map((request) => request.before.revision), [
      1,
      1,
    ]);
    expect(connection.renames.map((request) => request.requestId), [id, id]);
    expect(confirmed.revision, 2);
    expect(
      cubit.state.changes.where((event) => event.requestId == id),
      hasLength(1),
    );
  });

  test('Конфликт ожидаемой ревизии не повторяет правку', () async {
    final connection = _RenameConnection((_, _, _) async {
      throw const GrpcError.aborted();
    });
    final cubit = EngineSessionCubit(open: (_) async => connection);
    addTearDown(connection.events.close);
    addTearDown(cubit.close);
    await cubit.connect(const EngineOptions());

    await expectLater(
      cubit.renameShared(cubit.state.snapshot!, 'Новое имя'),
      throwsStateError,
    );
    expect(connection.renames, hasLength(1));
    expect(cubit.state.snapshot!.revision, 1);
  });

  test(
    'Привязанная сборка сохраняет внешнее имя без обратной команды',
    () async {
      final root = await Directory.systemTemp.createTemp(
        'pob2-engine-binding-',
      );
      addTearDown(() => removeTemporaryDirectory(root));
      final connection = FakeEngineConnection();
      final model = WorkshopCubit(
        ComponentRepository(store: InstallationStore(root)),
        _XmlEngine(),
        openEngineSession: (_) async => connection,
        initialState: WorkshopState(
          document: (
            report: fixture,
            tree: tree,
            stale: false,
            treeError: null,
          ),
        ),
      );
      addTearDown(connection.events.close);
      addTearDown(model.close);
      await model.renameBuild('Начальная');
      await model.connectEngine(const EngineOptions(), bindCurrentBuild: true);
      await Future<void>.delayed(Duration.zero);
      connection.change('Через CLI');
      await model.stream
          .firstWhere(
            (state) =>
                state.library.active?.title == 'Через CLI' && !state.busy,
          )
          .timeout(const Duration(seconds: 3));
      expect(connection.renames, isEmpty);
      expect(model.state.error, isNull);
      final entries = await model.library.load();
      expect(entries.active!.title, 'Через CLI');
    },
  );
}
