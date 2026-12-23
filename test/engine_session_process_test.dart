import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:grpc/grpc.dart' show GrpcError, StatusCode;
import 'package:pob2_ui/data/engine_components.dart';
import 'package:pob2_ui/data/engine_library_metadata.dart';
import 'package:pob2_ui/data/engine_session_client.dart';
import 'package:pob2_ui/data/installation_store.dart';
import 'package:pob2_ui/data/pob_build_document.dart';
import 'package:pob2_ui/data/pob_build_library.dart';
import 'package:pob2_ui/data/pob_share_code.dart';
import 'package:pob2_ui/data/pob_window_repository.dart';
import 'package:pob2_ui/data/tree_progression_exchange.dart';
import 'package:pob2_ui/data/workbench_client.dart';
import 'package:pob2_ui/domain/build_report.dart';
import 'package:pob2_ui/domain/condition_definition.dart';
import 'package:pob2_ui/domain/component.dart';
import 'package:pob2_ui/domain/engine_session.dart';
import 'package:pob2_ui/domain/party_effect.dart';
import 'package:pob2_ui/domain/tree_allocation_mode.dart';
import 'package:pob2_ui/domain/tree_progression.dart';
import 'package:pob2_ui/ui/condition_editor_cubit.dart';
import 'package:pob2_ui/ui/ggg_tree_art.dart';
import 'package:pob2_ui/data/game_pack.dart';
import 'package:pob2_ui/ui/node_power_cubit.dart';
import 'package:pob2_ui/ui/mcp_editor_commands.dart';
import 'package:pob2_ui/ui/tree_progression_bloc.dart';
import 'package:pob2_ui/ui/workshop_cubit.dart';
import 'package:xml/xml.dart';

import 'support/engine_mcp_peer.dart';
import 'support/temporary_directory.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final executable = Platform.environment['POB2_ENGINE_TEST_EXECUTABLE'];
  test(
    'Настоящие CLI/MCP доставляют правки Dart-клиенту, повтор и перезапуск не теряют события',
    () async {
      final root = await Directory.systemTemp.createTemp(
        'pob2-engine-process-',
      );
      final options = EngineOptions(
        executable: executable!,
        profile: 'test',
        runtimeDirectory: root.uri.resolve('runtime').toFilePath(),
        dataDirectory: root.uri.resolve('data').toFilePath(),
      );
      final args = [
        '--profile',
        options.profile,
        '--runtime-dir',
        options.runtimeDirectory,
        '--data-dir',
        options.dataDirectory,
      ];
      addTearDown(() async {
        await Process.run(executable, ['shutdown', ...args]);
        await _waitForShutdown(options);
        await removeTemporaryDirectory(root);
      });
      var connection = await EngineSessionClient.open(options);
      addTearDown(() => connection.close());
      await connection.create('main', 'Начальная', 'create');
      final xml = await File('integration_test/fixtures/v2/witch_fireball.xml')
          .readAsString();
      final imported = await connection.create(
        'workshop',
        'Ведьма',
        'create-with-xml',
        xml: xml,
      );
      expect(imported.revision, 1);
      expect(imported.buildName, 'Ведьма');
      expect(imported.build?.xml, contains('<PathOfBuilding2>'));
      expect(
        (await connection.snapshot('workshop')).build?.xml,
        imported.build?.xml,
      );
      var events = StreamIterator(connection.watch('main', 1));
      addTearDown(() => events.cancel());
      await _cli(executable, [
        'session',
        'rename',
        '--session',
        'main',
        '--name',
        'CLI',
        '--revision',
        '1',
        '--request-id',
        'cli',
        ...args,
      ]);
      expect(await events.moveNext().timeout(const Duration(seconds: 5)), true);
      expect(events.current.snapshot.buildName, 'CLI');
      final process = await Process.start(executable, [
        'mcp',
        '--attach',
        'main',
        ...args,
      ]);
      final mcp = EngineMcpPeer(process);
      addTearDown(mcp.close);
      await mcp.initialize();
      final command = {
        'name': 'rename_build',
        'arguments': {
          'build_name': 'MCP',
          'expected_revision': 2,
          'request_id': 'mcp',
        },
      };
      for (var i = 0; i < 2; i++) {
        expect(
          (await mcp.request('tools/call', command))['isError'],
          isNot(true),
        );
      }
      expect(await events.moveNext().timeout(const Duration(seconds: 5)), true);
      expect(events.current.snapshot.revision, 3);
      expect(events.current.previousName, 'CLI');
      await events.cancel();
      await connection.close();
      await _cli(executable, [
        'session',
        'rename',
        '--session',
        'main',
        '--name',
        'Пропущенная',
        '--revision',
        '3',
        '--request-id',
        'missed',
        ...args,
      ]);
      // Новый helper и новая аренда читают историю с последней применённой ревизии.
      connection = await EngineSessionClient.open(options);
      events = StreamIterator(connection.watch('main', 3));
      expect(await events.moveNext().timeout(const Duration(seconds: 5)), true);
      expect(events.current.snapshot.buildName, 'Пропущенная');
      expect(events.current.snapshot.revision, 4);
      await events.cancel();
      await connection.close();
      await mcp.close();
      await _waitForShutdown(options);
      connection = await EngineSessionClient.open(options);
      events = StreamIterator(connection.watch('main', 3));
      expect(await events.moveNext().timeout(const Duration(seconds: 5)), true);
      expect(events.current.snapshot.buildName, 'Пропущенная');
      expect(events.current.snapshot.revision, 4);
      await events.cancel();
      await connection.close();
    },
    skip: executable == null
        ? 'Нужен POB2_ENGINE_TEST_EXECUTABLE; CI запускает этот сценарий на Linux'
        : false,
    timeout: const Timeout(Duration(seconds: 35)),
  );
  final canUseWorkshop =
      executable != null && Platform.environment['POB2_UI_HOME'] != null;
  final workshopSkip = canUseWorkshop
      ? false
      : 'Нужен отдельный профиль PoB II с MCP и бинарник движка';
  test(
    'Открытый план остаётся доступен при правках через MCP и отмене',
    () => _checkLiveProgression(executable!),
    skip: workshopSkip,
    timeout: const Timeout(Duration(minutes: 2)),
  );
  test(
    'Штатное условие в общей сборке сохраняется в XML и переживает перезапуск',
    () => _checkSharedCondition(executable!),
    skip: workshopSkip,
    timeout: const Timeout(Duration(minutes: 2)),
  );
  test(
    'После остановки движка мастерская сохраняет отчёт и восстанавливает ту же сессию',
    () => _checkReportReconnect(executable!),
    skip: workshopSkip,
    timeout: const Timeout(Duration(minutes: 2)),
  );
  test(
    'Штатное дерево меняет пассивы ведьмы только в доступных режимах',
    () => _checkSharedTree(executable!),
    skip: workshopSkip,
    timeout: const Timeout(Duration(minutes: 3)),
  );
  test(
    'Штатное дерево назначает и меняет атрибут общей сборки',
    () => _checkSharedAttributes(executable!),
    skip:
        canUseWorkshop &&
            Platform.environment['POB2_ENGINE_TEST_ATTRIBUTES'] == '1'
        ? false
        : 'Для проверки атрибутов укажите POB2_ENGINE_TEST_ATTRIBUTES=1',
    timeout: const Timeout(Duration(minutes: 2)),
  );
  test(
    'Штатный выбор класса и восхождения сохраняется в общей сборке',
    () => _checkSharedTreeClass(executable!),
    skip:
        canUseWorkshop &&
            Platform.environment['POB2_ENGINE_TEST_TREE_CLASS'] == '1'
        ? false
        : 'Для проверки класса укажите POB2_ENGINE_TEST_TREE_CLASS=1',
    timeout: const Timeout(Duration(minutes: 2)),
  );
  test(
    'Штатная примерка и оружие записываются в общую сборку',
    () => _checkSharedEquipment(executable!),
    skip: _skipWorkshopRelease(canUseWorkshop),
    timeout: const Timeout(Duration(minutes: 2)),
  );
  test(
    'Штатные группы, заметки, план и Undo/Redo используют общий XML',
    () => _checkSharedWorkshopEdits(executable!),
    skip: _skipWorkshopRelease(canUseWorkshop),
    timeout: const Timeout(Duration(minutes: 2)),
  );
  test(
    'Аура союзника меняет расчёт характеристик и сохраняется в XML и истории',
    () => _checkSharedParty(executable!),
    skip: _skipWorkshopRelease(canUseWorkshop),
    timeout: const Timeout(Duration(minutes: 2)),
  );
  test(
    'Профиль библиотеки совпадает во Flutter, CLI и MCP',
    () => _checkLibraryMetadata(executable!),
    skip: _skipWorkshopRelease(canUseWorkshop),
    timeout: const Timeout(Duration(minutes: 2)),
  );
  test(
    'Штатный отчёт, дерево и путь узла читаются из общей сессии',
    () => _checkWorkshopReads(executable!),
    skip:
        canUseWorkshop &&
            Platform.environment['POB2_ENGINE_TEST_WORKSHOP_READS'] == '1'
        ? false
        : 'Для проверки отчёта и дерева укажите POB2_ENGINE_TEST_WORKSHOP_READS=1',
    timeout: const Timeout(Duration(minutes: 2)),
  );
  test(
    'Каталог условий и описание предмета приходят из общей сессии',
    () => _checkWorkshopForms(executable!),
    skip:
        canUseWorkshop &&
            Platform.environment['POB2_ENGINE_TEST_WORKSHOP_FORMS'] == '1'
        ? false
        : 'Для проверки форм укажите POB2_ENGINE_TEST_WORKSHOP_FORMS=1',
    timeout: const Timeout(Duration(minutes: 2)),
  );
  test(
    'Штатные списки выбирают вариант умения в общей сборке',
    () => _checkWorkshopSkillChoice(executable!),
    skip:
        canUseWorkshop &&
            Platform.environment['POB2_ENGINE_TEST_SKILL_CHOICE'] == '1'
        ? false
        : 'Для проверки варианта умения укажите POB2_ENGINE_TEST_SKILL_CHOICE=1',
    timeout: const Timeout(Duration(minutes: 2)),
  );
  test(
    'Библиотека восстанавливает прежнюю общую сессию и сохраняет обе стороны конфликта',
    () => _checkPrimaryLibrary(executable!),
    skip: _skipWorkshopRelease(canUseWorkshop),
    timeout: const Timeout(Duration(minutes: 3)),
  );
  test(
    'Создание и импорт персонажа открывают первую ревизию без WorkbenchService',
    () => _checkBuildFactory(executable!),
    skip: _skipWorkshopRelease(canUseWorkshop),
    timeout: const Timeout(Duration(minutes: 2)),
  );
  test(
    'Рынок через MCP редактора сохраняет предложения отдельно от XML',
    () => _checkMarketEditor(executable!),
    skip: _skipWorkshopRelease(canUseWorkshop),
    timeout: const Timeout(Duration(minutes: 2)),
  );
  test(
    'Движок передаёт команду только окну с включённым разрешением',
    () => _checkEditorBridge(executable!),
    skip: _skipWorkshopRelease(canUseWorkshop),
    timeout: const Timeout(Duration(minutes: 2)),
  );
  test(
    'Штатное дерево редактирует пустое гнездо в общем режиме',
    () => _checkSharedSocket(executable!),
    skip:
        canUseWorkshop &&
            Platform.environment['POB2_ENGINE_TEST_SOCKETS'] == '1'
        ? false
        : 'Для проверки гнёзд укажите POB2_ENGINE_TEST_SOCKETS=1 и новый движок',
    timeout: const Timeout(Duration(minutes: 2)),
  );
  test(
    'Общая мастерская устанавливает и снимает самоцвет',
    () => _checkSharedJewel(executable!),
    skip:
        canUseWorkshop && Platform.environment['POB2_ENGINE_TEST_JEWELS'] == '1'
        ? false
        : 'Для проверки самоцветов укажите POB2_ENGINE_TEST_JEWELS=1 и новый движок',
    timeout: const Timeout(Duration(minutes: 2)),
  );
  test(
    'Спецификации общей сборки переключаются в мастерской и через MCP',
    () => _checkSharedTreeSpecs(executable!),
    skip:
        canUseWorkshop &&
            Platform.environment['POB2_ENGINE_TEST_TREE_SPECS'] == '1'
        ? false
        : 'Для проверки спецификаций укажите POB2_ENGINE_TEST_TREE_SPECS=1 и новый движок',
    timeout: const Timeout(Duration(minutes: 2)),
  );
}

Future<void> _checkLibraryMetadata(String executable) async {
  final temporary = await Directory.systemTemp.createTemp(
    'pob2-library-metadata-',
  );
  addTearDown(() => removeTemporaryDirectory(temporary));
  final root = Directory(await temporary.resolveSymbolicLinks());
  final metadata = EngineLibraryMetadata(executable, root);
  const fileName = 'Ведьма огня.xml';
  final builds = await Directory.fromUri(root.uri.resolve('builds')).create();
  await File('integration_test/fixtures/v2/witch_fireball.xml')
      .copy(builds.uri.resolve(fileName).toFilePath());
  await File.fromUri(root.uri.resolve('pob-builds.json'))
      .writeAsString(jsonEncode({'directory': builds.path, 'migrated': true}));
  final library = PobBuildLibrary(root, metadata: metadata);
  expect((await library.load()).entries.single.id, fileName);
  await library.activate(fileName);
  expect((await library.load()).activeId, fileName);
  final options = EngineOptions(
    executable: executable,
    sessionId: 'main',
    profile: 'library-test',
    runtimeDirectory: root.uri.resolve('runtime').toFilePath(),
    dataDirectory: root.uri.resolve('data').toFilePath(),
  );
  await _checkMetadataThroughMcp(root, options, metadata, fileName);
}

Future<void> _checkMetadataThroughMcp(
  Directory root,
  EngineOptions options,
  EngineLibraryMetadata metadata,
  String fileName,
) async {
  final connection = await EngineSessionClient.open(
    options,
    environment: {'POB2_ENGINE_LIBRARY_DIR': root.path},
  );
  addTearDown(() async {
    await connection.close();
    await _waitForShutdown(options);
  });
  await connection.create('main', 'Сборка', 'create');
  final mcp = EngineMcpPeer(
    await Process.start(options.executable, [
      'mcp',
      '--attach',
      'main',
      '--profile',
      options.profile,
      '--runtime-dir',
      options.runtimeDirectory,
      '--data-dir',
      options.dataDirectory,
    ]),
  );
  addTearDown(mcp.close);
  await mcp.initialize();
  final response = await mcp.call('get_library_metadata');
  final local = await metadata.read();
  expect(local['active'], fileName);
  expect(response['settings'], local);
}

Future<void> _checkSharedCondition(String executable) async {
  final (:model, :options, :flags, :file) = await _startWorkshop(
    executable,
    'witch_fireball',
  );
  expect(model.state.report!.config['areaLevel'], 67);
  final mcp = EngineMcpPeer(
    await Process.start(executable, ['mcp', '--attach', 'main', ...flags]),
  );
  addTearDown(mcp.close);
  await mcp.initialize();
  await _editWorkshopCondition(model, mcp);
  await mcp.close();
  await model.disconnectEngine();
  await Process.run(executable, ['shutdown', ...flags]);
  await _waitForShutdown(options);
  await model.connectEngine(
    options,
    bindCurrentBuild: true,
    useSessionXml: true,
  );
  expect(model.state.report!.config['areaLevel'], 79);
  final saved = await file.readAsString();
  expect(await _cliBuildXml(executable, flags), saved);
  await _rejectDivergedFile(model, file, saved);
}

Future<void> _checkReportReconnect(String executable) async {
  final (:model, :flags, :file, options: _) = await _startWorkshop(
    executable,
    'witch_fireball',
  );
  final before = model.engineSession.state.snapshot!;
  final report = model.state.report!;
  final xml = await file.readAsString();
  final lost = model.stream.firstWhere(
    (state) => state.document?.stale == true,
  );
  final restored = model.stream.firstWhere(
    (state) =>
        state.document?.stale == false && state.report != report && !state.busy,
  );

  final stopped = await Process.run(executable, ['shutdown', ...flags]);
  expect(stopped.exitCode, 0, reason: '${stopped.stderr}');
  expect(
    (await lost.timeout(const Duration(seconds: 15))).report,
    same(report),
  );
  final recovered = await restored.timeout(const Duration(seconds: 45));
  expect(recovered.report!.stats, report.stats);
  expect(recovered.error, isNull);
  expect(model.workspaceConnected, isTrue);
  expect(model.engineSession.state.snapshot!.sessionId, before.sessionId);
  expect(model.engineSession.state.snapshot!.revision, before.revision);
  expect(await file.readAsString(), xml);
}

Future<void> _rejectDivergedFile(
  WorkshopCubit model,
  File file,
  String saved,
) async {
  final form = _conditionForm(model)..text('81');
  final external = saved.replaceFirst(
    'name="areaLevel" number="79"',
    'name="areaLevel" number="80"',
  );
  expect(external, isNot(saved));
  await file.writeAsString(external);
  final revision = model.engineSession.state.snapshot!.revision;
  expect(await form.save(), isFalse);
  expect(await file.readAsString(), external);
  expect(model.engineSession.state.snapshot!.revision, revision);
  expect(model.engineSession.state.snapshot!.build!.xml, saved);
}

typedef _SharedWorkshop = ({
  WorkshopCubit model,
  EngineOptions options,
  List<String> flags,
  File file,
});

Future<void> _checkPrimaryLibrary(String executable) async {
  final root = await Directory.systemTemp.createTemp('pob2-primary-library-');
  final options = EngineOptions(
    executable: executable,
    profile: 'primary-test',
    pobDirectory: Platform.environment['POB2_ENGINE_POB_DIR'],
    pobNativeDirectory: Platform.environment['POB2_ENGINE_POB_NATIVE_DIR'],
    runtimeDirectory: root.uri.resolve('runtime').toFilePath(),
    dataDirectory: root.uri.resolve('data').toFilePath(),
  );
  final flags = [
    '--profile',
    options.profile,
    '--runtime-dir',
    options.runtimeDirectory,
    '--data-dir',
    options.dataDirectory,
  ];
  addTearDown(() async {
    await Process.run(executable, ['shutdown', ...flags]);
    await _waitForShutdown(options);
    await removeTemporaryDirectory(root);
  });
  final model = await _openWorkshop(
    root,
    'witch_fireball',
    executable: executable,
    primary: options,
  );
  await _initializePrimary(model);
  final id = model.engineSession.state.snapshot!.sessionId;
  expect(id, startsWith('build-'));
  final initialFile = File.fromUri(root.uri.resolve('builds/Fireball.xml'));
  expect(
    await initialFile.readAsBytes(),
    await File('integration_test/fixtures/v2/witch_fireball.xml').readAsBytes(),
  );
  final file = await _renamePrimaryBuild(model, root);
  expect(
    await _cliBuildXml(executable, flags, session: id),
    await file.readAsString(),
  );
  await model.close();
  await Process.run(executable, ['shutdown', ...flags]);
  await _waitForShutdown(options);

  final diskEdit = PobBuildDocument(await file.readAsString())
      .withNotes('Правка файла');
  await file.writeAsString(diskEdit);
  final resumed = _primaryWorkshop(
    root,
    options.executable,
    primary: options,
    deferTree: true,
    workbench: _SessionReportWorkbench(options.executable),
  );
  await _initializePrimary(resumed);
  expect(resumed.state.report, isNotNull);
  expect(resumed.state.classes, isEmpty);
  expect(resumed.state.document!.tree, isNull);
  await Future.wait([resumed.requestTree(), resumed.requestTree()]);
  expect(resumed.state.document!.tree!.nodes, isNotEmpty);
  expect(resumed.state.document!.tree!.original, isNull);
  await resumed.waitForTreeArtwork();
  await _checkSharedArtwork(resumed);
  expect(resumed.state.document!.tree!.iconError, isNull);
  expect(await resumed.loadClasses(), isTrue);
  expect(resumed.engineSession.state.snapshot!.sessionId, id);
  expect(await file.readAsString(), diskEdit);
  final exported = await _cliBuildXml(executable, flags, session: id);
  expect(PobBuildDocument(exported).notes, 'Правка файла');
  await _checkPrimaryShareCode(resumed, file, id);
  await resumed.openBuild('Fireball renamed.xml');
  expect(resumed.state.error, isNull);
  expect(resumed.engineSession.state.snapshot!.sessionId, id);
  expect(await file.readAsString(), diskEdit);
  await _checkPrimaryConfirmedEdit(resumed, file);
  await _checkPrimaryWorkbenchIsolation(resumed, file);
  await _checkStaleWorkbenchPreview(resumed);
  await _checkPrimaryCreation(resumed);
  await resumed.close();

  await _checkPrimaryConflict(root, options, file, id);
}

Future<void> _checkPrimaryConfirmedEdit(WorkshopCubit model, File file) async {
  await model.engineSession.waitForSnapshot();
  final before = model.engineSession.state.snapshot!;
  final undoCount = model.state.history.undo;
  final save = model.sharedNotesEditor(model.state.library.activeId!)!;
  await save('Правка из мастерской');
  await model.engineSession.waitForSnapshot();

  final confirmed = model.engineSession.state.changes.singleWhere(
    (event) => event.snapshot.revision == before.revision + 1,
  );
  expect(confirmed.kind, 'build_changed');
  expect(confirmed.requestId, isNotEmpty);
  final xml = confirmed.snapshot.build!.xml;
  expect(PobBuildDocument(xml).notes, 'Правка из мастерской');
  expect(await file.readAsString(), xml);
  expect(model.state.history.undo, (undoCount + 1).clamp(0, 2));
}

Future<void> _checkPrimaryWorkbenchIsolation(
  WorkshopCubit model,
  File file,
) async {
  final before = model.engineSession.state.snapshot!;
  final xml = await file.readAsString();
  expect(model.workspaceConnected, isTrue);
  expect(model.engine.connected, isFalse);
  expect(await model.exportXml(), before.build!.xml);
  await model.refreshReport();
  expect(model.state.error, isNull);
  await model.requestTree();
  final captured = await model.captureProgression(model.progressionKey!);
  expect(captured, isNotNull, reason: model.state.error);
  expect(captured!.parts, {
    ProgressionPart.tree,
    ProgressionPart.skills,
    ProgressionPart.equipment,
  });

  late WorkbenchClient temporary;
  final preview = await model.withWorkbenchPreview((client) async {
    temporary = client;
    await client.call('pob_set_config', {
      'values': {'areaLevel': 77},
    });
    return client.exportBuildXml();
  });
  expect(temporary, isNot(same(model.engine)));
  expect(temporary.connected, isFalse);
  final condition = XmlDocument.parse(preview)
      .findAllElements('Input')
      .singleWhere((input) => input.getAttribute('name') == 'areaLevel');
  expect(condition.getAttribute('number'), '77');
  expect(PobBuildDocument(preview).notes, PobBuildDocument(xml).notes);
  expect(model.engineSession.state.snapshot, same(before));
  expect(await file.readAsString(), xml);

  await model.executeMcpEditorTool('pob_set_config', {
    'values': {'areaLevel': 81},
  }, edit: true);
  final confirmed = model.engineSession.state.changes.last;
  expect(confirmed.snapshot.revision, before.revision + 1);
  expect(model.state.report!.config['areaLevel'], 81);
  expect(await file.readAsString(), confirmed.snapshot.build!.xml);
}

Future<void> _initializePrimary(WorkshopCubit model) async {
  addTearDown(() async {
    if (!model.isClosed) await model.close();
  });
  await model.initialize();
  await model.waitForPrimarySession();
  expect(model.hasSharedTree, isTrue, reason: model.state.error);
}

Future<void> _checkStaleWorkbenchPreview(WorkshopCubit model) async {
  final before = model.engineSession.state.snapshot!;
  final external = await EngineSessionClient.open(
    model.engineSession.state.options,
  );
  addTearDown(external.close);
  final change = model.engineSession.stream.firstWhere(
    (state) => state.snapshot?.revision == before.revision + 1,
  );
  late WorkbenchClient temporary;
  await expectLater(
    model.withWorkbenchPreview((client) async {
      temporary = client;
      await external.setCondition(before, 'areaLevel', 82, 'preview-conflict');
      await change;
      return client.exportBuildXml();
    }),
    throwsStateError,
  );
  expect(temporary.connected, isFalse);
  await model.engineSession.waitForSnapshot();
  expect(model.state.report!.config['areaLevel'], 82);
}

Future<void> _checkPrimaryCreation(WorkshopCubit model) async {
  final original = model.engineSession.state.snapshot!;
  await model.copyBuild();
  expect(model.state.error, isNull);
  expect(
    model.engineSession.state.snapshot!.sessionId,
    isNot(original.sessionId),
  );
  expect(await model.exportXml(), original.build!.xml);
  await model.createBuild(1, 12, name: 'Новая Ведьма');
  expect(model.state.error, isNull);
  expect(model.state.report!.level, 12);
  expect(model.workspaceConnected, isTrue);
  expect(model.engine.connected, isFalse);
}

Future<void> _checkBuildFactory(String executable) async {
  final root = await Directory.systemTemp.createTemp('pob2-factory-');
  addTearDown(() => removeTemporaryDirectory(root));
  final builds = await Directory.fromUri(root.uri.resolve('builds/')).create();
  final library = PobBuildLibrary(root);
  await library.configure(builds.path);
  final options = EngineOptions(
    executable: executable,
    profile: 'factory-test',
    runtimeDirectory: root.uri.resolve('runtime').toFilePath(),
    dataDirectory: root.uri.resolve('data').toFilePath(),
  );
  addTearDown(() async {
    await Process.run(executable, [
      'shutdown',
      '--profile',
      options.profile,
      '--runtime-dir',
      options.runtimeDirectory,
      '--data-dir',
      options.dataDirectory,
    ]);
    await _waitForShutdown(options);
  });
  final window = _CharacterWindow();
  final model = WorkshopCubit(
    EngineComponents(store: InstallationStore(root), executable: executable),
    _UnexpectedWorkbench(),
    createEngine: _UnexpectedWorkbench.new,
    library: library,
    primaryEngine: options,
    pobWindow: window,
    deferTree: true,
  );
  addTearDown(model.close);
  await model.initialize();
  expect(model.workspaceConnected, isTrue, reason: model.state.error);
  final classes = await model.loadNewBuildClasses();
  final witch =
      classes.singleWhere((row) => row['name'] == 'Witch')['id'] as int;
  await model.createBuild(witch, 12, name: 'Ведьма из формы');
  final created = _expectFirstRevision(model, 'Ведьма из формы', 12);
  await _checkRejectedCreation(model, created, witch);

  await model.importPobCharacter('Персонаж из данных GGG');
  final imported = _expectFirstRevision(model, 'Персонаж из данных GGG', 42);
  expect(imported.sessionId, isNot(created.sessionId));
  expect(await model.exportXml(), imported.build!.xml);
  window.valid = false;
  await model.importPobCharacter('Повреждённый персонаж');
  expect(model.state.error, isNotNull);
  expect(model.engineSession.state.snapshot, same(imported));
  expect((await library.scan()).entries.length, 2);
}

EngineSnapshot _expectFirstRevision(
  WorkshopCubit model,
  String title,
  int level,
) {
  expect(model.state.error, isNull);
  final snapshot = model.engineSession.state.snapshot!;
  expect(snapshot.revision, 1);
  expect(snapshot.build!.inputRevision, 1);
  expect(snapshot.buildName, title);
  expect(model.state.report!.characterClass, 'Witch');
  expect(model.state.report!.level, level);
  return snapshot;
}

Future<void> _checkRejectedCreation(
  WorkshopCubit model,
  EngineSnapshot created,
  int witch,
) async {
  await model.createBuild(999, 12, name: 'Несуществующий класс');
  expect(model.state.error, contains('неизвестный класс GGG'));
  expect(model.engineSession.state.snapshot, same(created));
  final connection = await EngineSessionClient.open(
    model.engineSession.state.options,
  );
  addTearDown(connection.close);
  final factory = connection as EngineBuildFactory;
  final first = await factory.createBuild(
    'direct',
    'Проверка повтора',
    'factory-id',
    classId: witch,
    level: 90,
  );
  final again = await factory.createBuild(
    'direct',
    'Проверка повтора',
    'factory-id',
    classId: witch,
    level: 90,
  );
  expect(again.revision, 1);
  expect(again.build!.xml, first.build!.xml);
  final events = StreamIterator(connection.watch('direct', 0));
  addTearDown(events.cancel);
  expect(await events.moveNext(), isTrue);
  expect(events.current.snapshot.revision, 1);
}

class _UnexpectedWorkbench extends WorkbenchClient {
  @override
  Future<void> connect(Installations pair) async =>
      fail('Сценарий запустил WorkbenchService');
}

class _CharacterWindow extends PobWindowRepository {
  bool valid = true;

  @override
  Future<JsonMap> readCharacter(Installations components, String name) async =>
      {
        'name': name,
        'class': 'Witch',
        'level': 42,
        'passives': [valid ? _sharedPassive : 61419],
      };
}

Future<File> _renamePrimaryBuild(WorkshopCubit model, Directory root) async {
  final renamed = model.stream.firstWhere(
    (state) => !state.busy && state.library.active?.title == 'Fireball renamed',
  );
  await model.renameBuild('Fireball renamed');
  await renamed.timeout(const Duration(seconds: 30));
  await model.engineSession.waitForSnapshot();
  final revision = model.engineSession.state.snapshot!.revision;
  await model.undo();
  expect(model.state.library.activeId, 'Fireball.xml');
  expect(model.engineSession.state.snapshot!.revision, revision + 1);
  await model.redo();
  expect(model.state.library.activeId, 'Fireball renamed.xml');
  expect(model.engineSession.state.snapshot!.revision, revision + 2);
  return File.fromUri(root.uri.resolve('builds/Fireball%20renamed.xml'));
}

Future<void> _checkPrimaryShareCode(
  WorkshopCubit model,
  File file,
  String sourceId,
) async {
  final saved = await file.readAsString();
  String? code;
  await model.copyShareCode((value) async => code = value);
  expect(code, isNotEmpty);
  await model.importShareCode(code!);
  final report = model.state.report;
  expect(model.hasSharedTree, isTrue);
  await model.waitForPrimarySession();
  expect(model.state.error, isNull);
  expect(model.state.report, same(report));
  final copy = model.engineSession.state.snapshot!;
  expect(copy.sessionId, isNot(sourceId));
  expect(copy.revision, 1);
  expect(PobBuildDocument(copy.build!.xml).notes, 'Правка файла');
  expect(await file.readAsString(), saved);

  final target = model.state.library.activeId;
  await model.importXml('<PathOfBuilding2><Build>');
  expect(model.state.error, isNotNull);
  expect(model.state.library.activeId, target);
  expect(model.state.report, same(report));
  expect(model.engineSession.state.snapshot, same(copy));
}

Future<void> _checkPrimaryConflict(
  Directory root,
  EngineOptions options,
  File file,
  String id,
) async {
  final connection = await EngineSessionClient.open(options.forBuild(id));
  addTearDown(connection.close);
  final snapshot = await connection.snapshot(id);
  final doc = PobBuildDocument(snapshot.build!.xml);
  final remote = await connection.replaceBuild(
    snapshot,
    doc.withNotes('Правка движка'),
    'remote-note',
  );
  final local = doc.withNotes('Независимая правка файла');
  await file.writeAsString(local);
  final library = PobBuildLibrary(root);
  await library.load();
  await library.activate('Fireball renamed.xml');
  final conflict = _primaryWorkshop(root, options.executable, primary: options);
  addTearDown(conflict.close);
  await conflict.initialize();
  await conflict.waitForPrimarySession();
  expect(conflict.hasSharedTree, isFalse);
  expect(conflict.state.error, contains('Проверьте версии'));
  expect(await file.readAsString(), local);
  expect((await connection.snapshot(id)).build!.xml, remote.build!.xml);
}

WorkshopCubit _primaryWorkshop(
  Directory root,
  String executable, {
  EngineOptions? primary,
  bool deferTree = false,
  WorkbenchClient? workbench,
}) => WorkshopCubit(
  EngineComponents(store: InstallationStore(root), executable: executable),
  workbench ?? WorkbenchClient(executable),
  library: PobBuildLibrary(root),
  createEngine: () => WorkbenchClient(executable),
  primaryEngine: primary,
  deferTree: deferTree,
);

class _SessionReportWorkbench extends WorkbenchClient {
  _SessionReportWorkbench(super.executable);

  @override
  Future<JsonMap> call(String name, [JsonMap arguments = const {}]) {
    if ({
      'pob_check_build',
      'pob_get_tree',
      'pob_import_xml',
      'pob_export_xml',
      'pob_set_config',
    }.contains(name)) {
      fail('Операция $name обратилась к постоянному WorkbenchClient');
    }
    return super.call(name, arguments);
  }
}

Future<_SharedWorkshop> _startWorkshop(
  String executable,
  String fixture,
) async {
  final root = await Directory.systemTemp.createTemp('pob2-workshop-session-');
  final options = EngineOptions(
    executable: executable,
    profile: 'test',
    runtimeDirectory: root.uri.resolve('runtime').toFilePath(),
    dataDirectory: root.uri.resolve('data').toFilePath(),
  );
  final flags = [
    '--profile',
    options.profile,
    '--runtime-dir',
    options.runtimeDirectory,
    '--data-dir',
    options.dataDirectory,
  ];
  addTearDown(() async {
    await Process.run(executable, ['shutdown', ...flags]);
    await _waitForShutdown(options);
    await removeTemporaryDirectory(root);
  });
  final model = await _openWorkshop(root, fixture, executable: executable);
  addTearDown(model.close);
  await model.initialize();
  expect(model.state.error, isNull);
  await model.connectEngine(
    options,
    createName: 'Fireball',
    bindCurrentBuild: true,
    importOpenBuild: true,
  );
  return (
    model: model,
    options: options,
    flags: flags,
    file: File.fromUri(root.uri.resolve('builds/Fireball.xml')),
  );
}

const _sharedPassive = 44871;

Future<void> _checkSharedTree(String executable) async {
  final opened = await _startWorkshop(executable, 'witch_fireball');
  final mcp = EngineMcpPeer(
    await Process.start(executable, [
      'mcp',
      '--attach',
      'main',
      ...opened.flags,
    ]),
  );
  addTearDown(mcp.close);
  await mcp.initialize();
  await _rejectStaleTreePreview(opened, mcp);
  for (final mode in const [
    TreeAllocationMode.common,
    TreeAllocationMode.weaponOne,
    TreeAllocationMode.weaponTwo,
  ]) {
    await _editWorkshopTree(opened, mcp, mode);
  }
  final before = await mcp.call('export_build');
  await opened.model.selectTreeMode(TreeAllocationMode.weaponThree);
  await expectLater(
    opened.model.previewSharedTreeNode(_sharedPassive),
    throwsA(
      isA<GrpcError>()
          .having((error) => error.code, 'code', StatusCode.invalidArgument)
          .having((error) => error.message, 'message', contains('50042')),
    ),
  );
  expect(await mcp.call('export_build'), before);
  expect(
    await _cliBuildXml(executable, opened.flags),
    await opened.file.readAsString(),
  );
}

Future<void> _checkSharedAttributes(String executable) async {
  final opened = await _startWorkshop(executable, 'witch_fireball');
  final model = opened.model;
  const nodeId = 18407;
  void expectAttribute(String name) {
    final node = model.state.document!.tree!.nodes.singleWhere(
      (n) => n.id == nodeId,
    );
    expect(node.name, name);
    expect(node.isAttribute, isTrue);
    expect(node.icon, endsWith('/plus${name.toLowerCase()}.png'));
  }

  expect(model.engineSession.supportsTreeAttributes, isTrue);
  final allocate = await model.previewSharedTreeNode(
    nodeId,
    action: EngineTreeAction.allocate,
    attribute: EnginePassiveAttribute.dexterity,
  );
  expect(allocate.offer.preview.added, contains(nodeId));
  final added = await model.applySharedTreeNode(allocate);
  expect(added.committed, isTrue, reason: added.error);
  await model.requestTree();
  expectAttribute('Dexterity');
  final xml = await opened.file.readAsString();
  final swap = await model.previewSharedTreeNode(
    nodeId,
    action: EngineTreeAction.setAttribute,
    attribute: EnginePassiveAttribute.intelligence,
  );
  expect(swap.offer.preview.added, isEmpty);
  expect(swap.offer.preview.removed, isEmpty);
  expect(swap.offer.preview.attributes, [
    (
      nodeId: nodeId,
      before: EnginePassiveAttribute.dexterity,
      after: EnginePassiveAttribute.intelligence,
    ),
  ]);
  expect(await opened.file.readAsString(), xml);
  expectAttribute('Dexterity');
  final applied = await model.applySharedTreeNode(swap);
  expect(applied.committed, isTrue, reason: applied.error);
  await model.requestTree();
  expectAttribute('Intelligence');
  final snapshot = model.engineSession.state.snapshot!;
  expect(
    snapshot.build!.tree!.attributes[nodeId],
    EnginePassiveAttribute.intelligence,
  );
  expect(
    await _cliBuildXml(executable, opened.flags),
    await opened.file.readAsString(),
  );
}

Future<void> _checkSharedTreeClass(String executable) async {
  final opened = await _startWorkshop(executable, 'warrior_witch_specs');
  final model = opened.model;
  final select = model.treeClassSelection();
  final before = await opened.file.readAsString();
  final blocked = await select((classId: 1, ascendancyId: 1, mode: ''));
  expect(blocked.committed, isFalse);
  expect(blocked.error, contains('соединения или сброса'));
  expect(await opened.file.readAsString(), before);
  final result = await select((classId: 1, ascendancyId: 1, mode: 'reset'));
  expect(result.committed, isTrue, reason: result.error);
  expect(model.state.report!.characterClass, 'Witch');
  expect(model.state.report!.character['ascendancy'], 'Infernalist');
  final updated = await opened.file.readAsString();
  expect(updated, contains('className="Witch"'));
  expect(updated, contains('ascendClassName="Infernalist"'));
  expect(await _cliBuildXml(executable, opened.flags), updated);
  final stale = await select((classId: 6, ascendancyId: 0, mode: 'reset'));
  expect(stale.committed, isFalse);
  expect(await opened.file.readAsString(), updated);
}

Object _skipWorkshopRelease(bool canUseWorkshop) =>
    canUseWorkshop && Platform.environment['POB2_ENGINE_TEST_WORKSHOP'] == '1'
    ? false
    : 'Для этих сценариев укажите POB2_ENGINE_TEST_WORKSHOP=1';

Future<void> _checkSharedEquipment(String executable) async {
  final opened = await _startWorkshop(executable, 'witch_fireball');
  final model = opened.model;
  const slot = 'Ring 1';
  const raw = 'Rarity: NORMAL\nLazuli Ring\nImplicits: 1\n+25 to maximum Mana';
  final initial = model.engineSession.state.snapshot!;
  final calculated = model.engineSession.stream.firstWhere(
    (state) => (state.snapshot?.revision ?? 0) > initial.revision,
  );
  await model.engineSession.calculate(initial);
  await calculated;
  final original = await model.previewEquipmentItem(slot, raw: raw);
  final revision = original.buildRevision!;
  expect(original.compatible, isTrue);
  expect(original.comparison?.rows, isNotEmpty);
  expect(revision, model.engineSession.state.snapshot!.revision);
  expect(revision, greaterThan(initial.revision));
  final moved = await model.selectWeaponSet(2);
  expect(moved.committed, isTrue, reason: moved.error);
  final stale = await model.equipItem(
    slot,
    raw: raw,
    expectedRevision: revision,
  );
  expect(stale.committed, isFalse);
  final fresh = await model.previewEquipmentItem(slot, raw: raw);
  expect(fresh.buildRevision, isNot(revision));
  final equipped = await model.equipItem(
    slot,
    raw: raw,
    expectedRevision: fresh.buildRevision!,
  );
  expect(equipped.committed, isTrue, reason: equipped.error);
  final xml = await opened.file.readAsString();
  expect(xml, contains('Lazuli Ring'));
  expect(await _cliBuildXml(executable, opened.flags), xml);
}

Future<void> _checkSharedWorkshopEdits(String executable) async {
  final opened = await _startWorkshop(executable, 'witch_fireball');
  final model = opened.model;
  final add = await model.addSkillGroup('Дополнительная группа', [
    {'id': 'Metadata/Items/Gems/SkillGemFlameWall', 'level': 1, 'quality': 0},
  ]);
  expect(add.committed, isTrue, reason: add.error);
  final immediate = await model.previewEquipmentItem(
    'Ring 1',
    raw: 'Rarity: NORMAL\nLazuli Ring\n--------\n+25 to maximum Mana',
  );
  expect(immediate.compatible, isTrue);
  expect(immediate.buildRevision, model.engineSession.state.snapshot!.revision);
  final groups = await opened.file.readAsString();
  expect(groups, contains('Дополнительная группа'));
  expect(await _cliBuildXml(executable, opened.flags), groups);
  await _checkSharedNotesHistory(executable, opened, groups);
  await _checkSharedProgression(executable, opened);
}

Future<void> _checkSharedParty(String executable) async {
  final opened = await _startWorkshop(executable, 'witch_fireball');
  final model = opened.model;
  final before = model.state.report!.stats['Life'] as num;
  final exported = await File(
    'integration_test/fixtures/v2/party_aura_export.xml',
  ).readAsString();
  final windowsXml = exported.replaceAll('\r\n', '\n').replaceAll('\n', '\r\n');
  final code = await encodePobShareCode(windowsXml);
  final effects = PobBuildDocument(await decodePobShareCode(code))
      .partyEffects(exported: true);
  expect(effects[PartyEffect.aura], isNot(contains('\r')));
  final editor = model.openPartyEditor()!;
  final applied = await editor.apply(effects);
  expect(applied.committed, isTrue, reason: applied.error);
  final withAura = before + 42;
  expect(model.state.report!.stats['Life'], withAura);
  final xml = await opened.file.readAsString();
  expect(PobBuildDocument(xml).partyEffects(), effects);
  expect(await _cliBuildXml(executable, opened.flags), xml);
  await _checkPartyHistory(model, before, withAura);
  expect(model.openPartyEditor()!.effects, effects);
  final invalid = await model.openPartyEditor()!.apply({
    PartyEffect.enemyModifiers: '10|Skill:PartyFixture|FireResist|BASE|-|-|-',
  });
  expect(invalid.committed, isFalse);
  expect(model.state.report!.stats['Life'], withAura);
  expect(await opened.file.readAsString(), xml);
  expect(await _cliBuildXml(executable, opened.flags), xml);
  final reopened = _primaryWorkshop(
    opened.file.parent.parent,
    executable,
    primary: opened.options,
    deferTree: true,
  );
  await _initializePrimary(reopened);
  expect(reopened.state.report!.stats['Life'], withAura);
  expect(reopened.openPartyEditor()!.effects, effects);
}

Future<void> _checkPartyHistory(
  WorkshopCubit model,
  num before,
  num withAura,
) async {
  final removed = await model.openPartyEditor()!.apply({});
  expect(removed.committed, isTrue, reason: removed.error);
  expect(model.state.report!.stats['Life'], before);
  await model.undo();
  expect(model.state.report!.stats['Life'], withAura);
  await model.redo();
  expect(model.state.report!.stats['Life'], before);
  await model.undo();
  expect(model.state.report!.stats['Life'], withAura);
}

Future<void> _checkSharedNotesHistory(
  String executable,
  _SharedWorkshop opened,
  String before,
) async {
  final model = opened.model;
  final save = model.sharedNotesEditor(model.state.library.activeId!)!;
  const notes = 'План & проверка';
  await save(notes);
  final withNotes = await opened.file.readAsString();
  expect(withNotes, contains('План &amp; проверка'));
  expect(await _cliBuildXml(executable, opened.flags), withNotes);
  await model.undo();
  expect(await opened.file.readAsString(), before);
  expect(await _cliBuildXml(executable, opened.flags), before);
  await model.redo();
  expect(await opened.file.readAsString(), withNotes);
  expect(await _cliBuildXml(executable, opened.flags), withNotes);
}

Future<void> _checkLiveProgression(String executable) async {
  final opened = await _startWorkshop(executable, 'witch_fireball');
  final key = opened.model.progressionKey!;
  final planned = File.fromUri(opened.file.parent.uri.resolve('Plan.xml'));
  await planned.writeAsString(
    attachTreeProgression(await opened.file.readAsString(), (
      version: key.version,
      characterClass: key.characterClass,
      steps: [TreeProgressionStep(5, {}, title: 'Первый этап')],
    )),
  );
  final model = _primaryWorkshop(
    opened.file.parent.parent,
    executable,
    primary: opened.options,
    deferTree: true,
  );
  await _initializePrimary(model);
  await model.openBuild('Plan.xml');
  expect(model.state.error, isNull);
  final active = model.progressionKey!;
  final panel = model.openProgression(active);
  addTearDown(panel.close);
  expect((await panel.stream.firstWhere((s) => s.ready)).steps, hasLength(1));

  final captured = panel.stream.firstWhere((s) => s.steps.length == 2);
  await McpEditorCommands(model)
      .call('pob_editor_progression', {'action': 'capture', 'title': 'Из MCP'});
  expect(model.progressionKey, active);
  final step = (await captured).steps.last;
  final edited = panel.stream.firstWhere(
    (s) => s.error != null || s.selected != null,
  );
  panel.add(
    TreeProgressionEdited(step, (
      level: step.level,
      title: 'Из панели',
      note: '',
    )),
  );
  expect((await edited).error, isNull);
  expect(
    splitTreeProgression(await planned.readAsString())
        .progression!
        .steps
        .last
        .title,
    'Из панели',
  );

  final undone = panel.stream.firstWhere((s) => s.steps.last.title == 'Из MCP');
  await model.undo();
  expect((await undone).steps.length, 2);
  expect(model.progressionKey, active);
}

Future<void> _checkSharedProgression(
  String executable,
  _SharedWorkshop opened,
) async {
  final model = opened.model;
  final repository = model.progressionRepository(model.progressionKey!);
  await repository.save([TreeProgressionStep(10, {}, title: 'Первые пассивы')]);
  final xml = await opened.file.readAsString();
  expect(xml, contains('<!-- PoB II progression:'));
  expect(await _cliBuildXml(executable, opened.flags), xml);
  expect((await repository.load()).single.title, 'Первые пассивы');
  await model.undo();
  expect(await repository.load(), isEmpty);
  expect(
    await _cliBuildXml(executable, opened.flags),
    isNot(contains('PoB II progression:')),
  );
  await model.redo();
  expect((await repository.load()).single.title, 'Первые пассивы');
  expect(await _cliBuildXml(executable, opened.flags), xml);
  await _checkSharedStage(executable, opened, xml);
}

Future<void> _checkSharedStage(
  String executable,
  _SharedWorkshop opened,
  String xml,
) async {
  final model = opened.model;
  final key = model.progressionKey!;
  final step = TreeProgressionStep(10, {});
  final preview = model.progressionSourceRevision;
  final before = preview.snapshot!;
  final calculated = model.engineSession.stream.firstWhere(
    (state) => state.snapshot?.revision == before.revision + 1,
  );
  await model.engineSession.calculate(before);
  expect(
    (await calculated).snapshot!.build!.inputRevision,
    before.build!.inputRevision,
  );

  await model.applyProgression(key, step, revision: preview);
  expect(model.state.error, isNull);
  expect(model.state.report!.level, 10);
  final applied = model.engineSession.state.changes.last;
  expect(applied.kind, 'build_changed');
  expect(applied.requestId, isNotEmpty);
  expect(applied.snapshot.revision, before.revision + 2);
  final after = applied.snapshot.build!.xml;
  expect(
    splitTreeProgression(after).progression!.steps.single.title,
    'Первые пассивы',
  );
  expect(await opened.file.readAsString(), after);

  await model.undo();
  expect(model.engineSession.state.snapshot!.revision, before.revision + 3);
  expect(await opened.file.readAsString(), xml);
  await model.redo();
  expect(model.engineSession.state.snapshot!.revision, before.revision + 4);
  expect(await _cliBuildXml(executable, opened.flags), after);
  await _rejectStaleStage(opened, key, step);
}

Future<void> _rejectStaleStage(
  _SharedWorkshop opened,
  TreeProgressionKey key,
  TreeProgressionStep step,
) async {
  final model = opened.model;
  await model.undo();
  expect(model.state.history.redo, 1);
  final preview = model.progressionSourceRevision;
  final before = preview.snapshot!;
  final connection = await EngineSessionClient.open(opened.options);
  addTearDown(connection.close);
  final xml = PobBuildDocument(before.build!.xml)
      .withNotes('Правка из другого клиента');
  final watched = model.engineSession.stream.firstWhere(
    (state) => state.snapshot?.revision == before.revision + 1,
  );
  final external = await connection.replaceBuild(
    before,
    xml,
    'external-stage-edit',
  );
  await watched;
  await model.engineSession.waitForSnapshot();

  expect(model.state.history.redo, 0);
  await model.redo();
  await model.applyProgression(key, step, revision: preview);
  expect(model.state.error, contains('Откройте этап снова'));
  expect(
    (await connection.snapshot(before.sessionId)).revision,
    external.revision,
  );
  expect(await opened.file.readAsString(), external.build!.xml);
}

Future<void> _checkWorkshopReads(String executable) async {
  final opened = await _startWorkshop(executable, 'warrior_witch_specs');
  final model = opened.model;
  final report = await _cli(executable, [
    'build-report',
    '--session',
    'main',
    ...opened.flags,
  ]);
  expect(model.state.report!.raw, (jsonDecode(report) as Map)['report']);

  final geometry = await _cli(executable, [
    'tree-geometry',
    '--session',
    'main',
    ...opened.flags,
  ]);
  final tree = model.state.document!.tree!;
  final graph = jsonDecode(geometry) as Map;
  expect(tree.nodes.length, (graph['nodes'] as List).length);
  expect(tree.edges.length, (graph['edges'] as List).length);
  expect(tree.version, '1.0.1');
  expect(await model.progressionPath(13397), [3936, 13397]);
  if (Platform.environment['POB2_ENGINE_TEST_WORKSHOP_TEXTURES'] == '1') {
    await _checkSharedArtwork(model);
    await _checkSharedPower(model);
    await _checkSharedPaths(executable, opened);
  }
}

Future<void> _checkSharedArtwork(WorkshopCubit model) async {
  await model.waitForTreeArtwork();
  final tree = model.state.document!.tree!;
  expect(tree.version, '1.0.1');
  expect(
    tree.nodes.where((node) => (node.icon ?? '').isNotEmpty).length,
    greaterThan(1000),
  );
  final art = await GggTreeArt.load(
    model.state.report!.characterClass,
    pack: GamePack(Directory('assets/ggg'), GameFile.tree),
  );
  expect(art, isNotNull);
  expect(tree.iconError, isNull);
}

Future<void> _checkSharedPower(WorkshopCubit model) async {
  final hovered = await model.previewNode(13397);
  expect(hovered.path, [13397, 3936]);
  expect(hovered.lines, isNotEmpty);

  final power = NodePowerCubit(
    model.engine,
    model.loadTreeSceneImages,
    sharedMetrics: model.readSharedPowerMetrics,
    sharedPower: model.watchSharedPower,
  );
  addTearDown(power.close);
  final updates = <double>[];
  final subscription = power.stream.listen((state) {
    if (state.progress case final progress?) updates.add(progress);
  });
  addTearDown(subscription.cancel);
  await power.load();
  expect(
    power.state.metrics.map((metric) => metric['id']),
    contains('armourPct'),
  );
  await power.configure((
    stat: 'armourPct',
    distance: 8,
    allocation: 'unallocated',
  ));
  await power.calculate();
  expect(power.state.error, isNull);

  expect(power.state.report?.entries, isNotEmpty);
  expect(updates, isNotEmpty);
}

Future<void> _checkSharedPaths(
  String executable,
  _SharedWorkshop opened,
) async {
  final model = opened.model;
  final before = await opened.file.readAsString();
  final comparison = await model.compareTreePaths(3936, 13397);
  expect(comparison.enginePaths, isNotNull);
  expect(comparison.reports.first.points, 1);
  expect(comparison.reports.second.nodes, [3936, 13397]);
  expect(comparison.reports.second.points, 2);
  expect(await opened.file.readAsString(), before);
  final applied = await model.applyTreePath(comparison, first: false);
  expect(applied.committed, isTrue, reason: applied.error);
  final xml = await _cliBuildXml(executable, opened.flags);
  expect(xml, await opened.file.readAsString());
  expect(PobBuildDocument(xml).allocatedNodes, containsAll([3936, 13397]));
  expect(
    (await model.applyTreePath(comparison, first: true)).committed,
    isFalse,
  );
}

Future<void> _checkWorkshopForms(String executable) async {
  final opened = await _startWorkshop(executable, 'warrior_witch_specs');
  final model = opened.model;
  final before = await opened.file.readAsString();
  final conditions = jsonRows(model.state.report!.raw['conditionDefinitions']);
  expect(conditions.any((row) => row['id'] == 'areaLevel'), isTrue);
  final description = await model.equipmentRepository().inspect(
    slot: 'Weapon 1',
    itemId: 1,
    compare: true,
  );
  expect(description.item.base, 'Wooden Club');
  expect(description.lines, isNotEmpty);
  final ring = await model.equipmentRepository().inspect(
    slot: 'Ring 1',
    raw: 'Rarity: NORMAL\nLazuli Ring\n--------\n+25 to maximum Mana',
    compare: true,
  );
  expect(ring.comparison?.rows, isNotEmpty);
  expect(
    description.buildRevision,
    model.engineSession.state.snapshot!.revision,
  );
  expect(await opened.file.readAsString(), before);
}

Future<void> _checkWorkshopSkillChoice(String executable) async {
  final opened = await _startWorkshop(executable, 'witch_fireball');
  final model = opened.model;
  expect(model.engineSession.supportsSkillChoice, isTrue);
  final added = await model.addSkillGroup('Ball Lightning', [
    {
      'id': 'Metadata/Items/Gems/SkillGemBallLightning',
      'level': 1,
      'quality': 0,
    },
  ]);
  expect(added.committed, isTrue, reason: added.error);
  await model.selectMain(
    'groups',
    model.state.report!.groups.last['id'] as int,
  );
  expect(model.state.error, isNull);

  final before = model.state.report!;
  final options = before.skillStatSetSelector;
  final base = options['selected'] as int;
  final infused =
      jsonRows(options['entries']).singleWhere(
            (row) => row['label'] == 'Взрыв с усилением огнём',
          )['id']
          as int;
  final choose = model.mainSkillEditor();
  await choose('statSets', infused);
  expect(model.state.error, isNull);
  final after = model.state.report!;
  expect(after.skillStatSetSelector['selected'], infused);
  expect(options['enabled'], isTrue);
  expect(after.raw['dataLeague'], 'Conquerors of Wraeclast');
  expect(after.raw['clientBuild'], '27615557');
  expect(after.stats['CritChance'], 9);
  expect(after.stats['AverageDamage'], closeTo(24 * 1.09, 1e-8));
  expect(after.stats['HitDPS'], greaterThan(before.stats['HitDPS'] as num));
  final saved = await opened.file.readAsString();
  expect(saved, await _cliBuildXml(executable, opened.flags));

  await choose('statSets', base);
  expect(model.state.error, contains('Сборка изменилась'));
  expect(await opened.file.readAsString(), saved);
  await model.selectMain('statSets', base);
  expect(model.state.error, isNull);
  expect(model.state.report!.skillStatSetSelector['selected'], base);
  await _checkSummonOptions(opened, executable);
}

Future<void> _checkSummonOptions(
  _SharedWorkshop opened,
  String executable,
) async {
  final model = opened.model;
  final changed = await model.addSkillGroup('Зомби', [
    {
      'id': 'Metadata/Items/Gems/SkillGemRaiseZombie',
      'level': 10,
      'quality': 0,
    },
  ]);
  expect(changed.committed, isTrue, reason: changed.error);
  await model.selectMain(
    'groups',
    model.state.report!.groups.last['id'] as int,
  );
  await model.selectMain('minion_count', 2);
  await model.selectMain('minion_level', 32);
  expect(model.state.error, isNull);
  final report = model.state.report!;
  expect(report.groupSettingSelector('minionCount')['selected'], 2);
  expect(report.groupSettingSelector('minionLevel')['selected'], 32);
  expect(report.stats['MinionCount'], 2);
  expect(report.stats['MinionLevel'], 32);
  expect(
    await opened.file.readAsString(),
    await _cliBuildXml(executable, opened.flags),
  );
  await model.selectMain('minion_count', 0);
  expect(model.state.error, isNull);
  expect(model.state.report!.stats['MinionCount'], 1);
  await model.selectMain('groups', 1);
  expect(model.state.report!.groupSettingSelector('minionCount'), isEmpty);
  await _checkRotationPriority(opened);
}

Future<void> _checkRotationPriority(_SharedWorkshop opened) async {
  final model = opened.model;
  final changed = await model.addSkillGroup('Ледяной снаряд', [
    {'id': 'Metadata/Items/Gems/SkillGemFrostbolt', 'level': 10, 'quality': 0},
  ]);
  expect(changed.committed, isTrue, reason: changed.error);
  final id = model.state.report!.groups.last['id'] as int;
  await model.selectMain('groups', id);
  await model.selectMain('rotation_priority', 7);
  expect(model.state.error, isNull);
  final report = model.state.report!;
  expect(report.groupSettingSelector('rotationPriority')['selected'], 7);
  expect(report.stats['Group${id}RotationPosition'], 1);
  expect(await opened.file.readAsString(), contains('rotationPriority="7"'));
  await model.selectMain('rotation_priority', 0);
  expect(model.state.error, isNull);
  expect(
    model.state.report!.stats['Group${id}RotationPosition'],
    greaterThan(1),
  );
}

Future<void> _checkEditorBridge(String executable) async {
  final opened = await _startWorkshop(executable, 'witch_fireball');
  final model = opened.model;
  final editor = model.mcpEditor;
  final mcp = EngineMcpPeer(
    await Process.start(executable, [
      'mcp',
      '--attach',
      'main',
      ...opened.flags,
    ]),
  );
  addTearDown(mcp.close);
  await mcp.initialize();
  const status = {'name': 'pob_editor_status', 'arguments': {}};
  expect((await mcp.request('tools/call', status))['isError'], isTrue);
  editor.uiAction = (arguments) async => {'snapshotId': 'test', 'nodes': []};
  await editor.enable();
  expect(editor.enabled, isTrue, reason: editor.state.error);
  final snapshot = await mcp.call('pob_editor_ui', {'action': 'snapshot'});
  expect(snapshot['snapshotId'], 'test');
  await editor.disable();
  expect((await mcp.request('tools/call', status))['isError'], isTrue);
}

Future<void> _checkSharedSocket(String executable) async {
  final opened = await _startWorkshop(executable, 'witch_fireball');
  final model = opened.model;
  expect(model.engineSession.supportsTreeSockets, isTrue);
  const socket = 61419;
  final mcp = EngineMcpPeer(
    await Process.start(executable, [
      'mcp',
      '--attach',
      'main',
      ...opened.flags,
    ]),
  );
  addTearDown(mcp.close);
  await mcp.initialize();
  await model.selectTreeMode(TreeAllocationMode.weaponTwo);
  final before = await mcp.call('export_build');
  final allocate = await model.previewSharedTreeNode(socket);
  expect(allocate.offer.edit.allocationMode, TreeAllocationMode.common);
  expect(allocate.offer.preview.added, contains(socket));
  expect(await mcp.call('export_build'), before);
  expect(await opened.file.readAsString(), before['xml']);
  await _applyWorkshopTree(opened, mcp, allocate, allocated: true);
  final refund = await model.previewSharedTreeNode(socket);
  expect(refund.offer.edit.allocationMode, TreeAllocationMode.common);
  expect(refund.offer.preview.removed, [socket]);
  await _applyWorkshopTree(opened, mcp, refund, allocated: false);
  expect(
    await _cliBuildXml(executable, opened.flags),
    await opened.file.readAsString(),
  );
}

const _jewelNode = 61419;
const _rubyText =
    'Rarity: RARE\nReference Ruby\nRuby\n--------\n+17% to Fire Resistance';

Future<void> _checkSharedJewel(String executable) async {
  final opened = await _startWorkshop(executable, 'witch_fireball');
  final model = opened.model;
  expect(model.canEditSharedJewel, isTrue);
  final mcp = EngineMcpPeer(
    await Process.start(executable, [
      'mcp',
      '--attach',
      'main',
      ...opened.flags,
    ]),
  );
  addTearDown(mcp.close);
  await mcp.initialize();
  await _applyWorkshopTree(
    opened,
    mcp,
    await model.previewSharedTreeNode(_jewelNode),
    allocated: true,
  );
  final fireResist = model.state.report!.stats['FireResist'] as num;
  const edit = (nodeId: _jewelNode, itemId: 0, raw: _rubyText);
  await _rejectStaleJewelPreview(opened, mcp, edit);
  final installed = await _applyWorkshopJewel(opened, mcp, edit);
  final id = model.state.report!.socketedItems[_jewelNode]!['id'] as int;
  final count = model.state.report!.items.length;
  expect(model.state.report!.stats['FireResist'], fireResist + 17);
  await _applyWorkshopJewel(opened, mcp, (
    nodeId: _jewelNode,
    itemId: 0,
    raw: '',
  ));
  expect(model.state.report!.socketedItems[_jewelNode], isNull);
  expect(model.state.report!.items.length, count);
  expect(model.state.report!.stats['FireResist'], fireResist);
  final restored = await _applyWorkshopJewel(opened, mcp, (
    nodeId: _jewelNode,
    itemId: id,
    raw: '',
  ));
  expect(restored, installed);
  expect(model.state.report!.socketedItems[_jewelNode]?['id'], id);
  expect(model.state.report!.items.length, count);
  expect(await _cliBuildXml(executable, opened.flags), restored);
}

Future<void> _rejectStaleJewelPreview(
  _SharedWorkshop opened,
  EngineMcpPeer mcp,
  EngineJewelEdit edit,
) async {
  final model = opened.model;
  final before = await mcp.call('export_build');
  final old = await model.previewSharedJewel(edit);
  final seen = model.stream.firstWhere(
    (state) => !state.busy && state.report?.config['areaLevel'] == 68,
  );
  await mcp.call('edit_build', {
    'expected_revision': before['revision'],
    'request_id': 'jewel-outdated',
    'edit': {
      'config': {
        'name': 'areaLevel',
        'value': {'type': 'number', 'value': '68'},
      },
    },
  });
  await seen.timeout(const Duration(seconds: 25));
  final latest = await mcp.call('export_build');
  expect(model.isCurrentSharedJewelOffer(old), isFalse);
  expect((await model.applySharedJewel(old)).committed, isFalse);
  expect(await mcp.call('export_build'), latest);
}

Future<String> _applyWorkshopJewel(
  _SharedWorkshop opened,
  EngineMcpPeer mcp,
  EngineJewelEdit edit,
) async {
  final (:model, :file, options: _, flags: _) = opened;
  final before = await mcp.call('export_build');
  final preview = await model.previewSharedJewel(edit);
  expect(await mcp.call('export_build'), before);
  expect(await file.readAsString(), before['xml']);
  final result = await model.applySharedJewel(preview);
  expect(result.committed, isTrue, reason: result.error);
  final exported = await mcp.call('export_build');
  expect(exported['revision'], preview.offer.preview.revision + 1);
  final saved = await file.readAsString();
  expect(saved, exported['xml']);
  expect(
    model.state.document!.tree!.nodes
        .singleWhere((node) => node.id == _jewelNode)
        .allocated,
    isTrue,
  );
  return saved;
}

Future<void> _checkSharedTreeSpecs(String executable) async {
  final (:model, :flags, :file, options: _) = await _startWorkshop(
    executable,
    'warrior_witch_specs',
  );
  final mcp = EngineMcpPeer(
    await Process.start(executable, ['mcp', '--attach', 'main', ...flags]),
  );
  addTearDown(mcp.close);
  await mcp.initialize();
  expect(model.state.report?.activeTreeSpec, 1);
  expect(model.state.report?.characterClass, 'Warrior');
  await _rejectStaleSpecMenu(model, mcp);
  final original = await file.readAsString();
  final result = await model.selectTreeSpec(2);
  expect(result.committed, isTrue, reason: result.error);
  expect(model.state.report?.activeTreeSpec, 2);
  expect(model.state.report?.characterClass, 'Witch');
  expect(model.state.report?.socketedItems[61419]?['id'], 2);
  expect(model.state.report?.stats['FireResistTotal'], 17);
  expect(model.state.report?.stats['FireResistPenalty'], -20);
  expect(model.state.report?.stats['FireResist'], -3);
  expect(model.state.treeMode, TreeAllocationMode.weaponTwo);
  final selected = await mcp.call('export_build');
  expect(await file.readAsString(), selected['xml']);
  expect(selected['xml'], contains('activeSpec="2"'));
  expect(
    selected['xml'],
    contains('Обе спецификации и заметка должны сохраниться.'),
  );
  final restored = model.stream.firstWhere(
    (state) => !state.busy && state.report?.activeTreeSpec == 1,
  );
  await mcp.call('edit_build', {
    'expected_revision': selected['revision'],
    'request_id': 'spec-restore',
    'edit': {
      'selection': {
        'sets': {'tree': 1},
      },
    },
  });
  await restored.timeout(const Duration(seconds: 25));
  expect(model.state.report?.characterClass, 'Warrior');
  expect(model.state.report?.socketedItems[61419], isNull);
  expect(await file.readAsString(), original);
  expect(await _cliBuildXml(executable, flags), original);
}

Future<void> _rejectStaleSpecMenu(
  WorkshopCubit model,
  EngineMcpPeer mcp,
) async {
  await model.selectTreeMode(TreeAllocationMode.weaponTwo);
  final oldSelection = model.treeSpecSelection();
  final original = await mcp.call('export_build');
  final updated = model.stream.firstWhere(
    (state) => !state.busy && state.report?.config['areaLevel'] == 41,
  );
  await mcp.call('edit_build', {
    'expected_revision': original['revision'],
    'request_id': 'spec-stale',
    'edit': {
      'config': {
        'name': 'areaLevel',
        'value': {'type': 'number', 'value': '41'},
      },
    },
  });
  await updated.timeout(const Duration(seconds: 25));
  final before = await mcp.call('export_build');
  final stale = await oldSelection(2);
  expect(stale.committed, isFalse);
  expect(stale.error, contains('Сборка изменилась'));
  expect(await mcp.call('export_build'), before);
}

Future<void> _rejectStaleTreePreview(
  _SharedWorkshop opened,
  EngineMcpPeer mcp,
) async {
  final (:model, :file, options: _, flags: _) = opened;
  final before = await mcp.call('export_build');
  final old = await model.previewSharedTreeNode(_sharedPassive);
  expect(await mcp.call('export_build'), before);
  final seen = model.stream.firstWhere(
    (state) => !state.busy && state.report?.config['areaLevel'] == 68,
  );
  await mcp.call('edit_build', {
    'expected_revision': before['revision'],
    'request_id': 'tree-outdated',
    'edit': {
      'config': {
        'name': 'areaLevel',
        'value': {'type': 'number', 'value': '68'},
      },
    },
  });
  await seen.timeout(const Duration(seconds: 25));
  expect(model.isCurrentSharedTreeOffer(old), isFalse);
  final after = await mcp.call('export_build');
  expect((await model.applySharedTreeNode(old)).committed, isFalse);
  expect(await mcp.call('export_build'), after);
  expect(await file.readAsString(), after['xml']);
}

Future<void> _editWorkshopTree(
  _SharedWorkshop opened,
  EngineMcpPeer mcp,
  TreeAllocationMode mode,
) async {
  final (:model, :file, options: _, flags: _) = opened;
  final before = await mcp.call('export_build');
  await model.selectTreeMode(mode);
  final added = await model.previewSharedTreeNode(_sharedPassive);
  expect(added.offer.edit.allocationMode, mode);
  expect(added.offer.preview.added, contains(_sharedPassive));
  expect(added.offer.preview.points, isNotNull);
  expect(await mcp.call('export_build'), before);
  expect(await file.readAsString(), before['xml']);
  await _applyWorkshopTree(opened, mcp, added, allocated: true);
  await model.selectTreeMode(
    mode == TreeAllocationMode.common
        ? TreeAllocationMode.weaponTwo
        : TreeAllocationMode.common,
  );
  final removed = await model.previewSharedTreeNode(_sharedPassive);
  expect(removed.offer.edit.allocationMode, mode);
  expect(removed.offer.preview.removed, contains(_sharedPassive));
  await _applyWorkshopTree(opened, mcp, removed, allocated: false);
}

Future<void> _applyWorkshopTree(
  _SharedWorkshop opened,
  EngineMcpPeer mcp,
  WorkshopTreeOffer preview, {
  required bool allocated,
}) async {
  final (:model, :file, options: _, flags: _) = opened;
  final result = await model.applySharedTreeNode(preview);
  expect(result.committed, isTrue, reason: result.error);
  await model.requestTree();
  final node = model.state.document!.tree!.nodes.singleWhere(
    (node) => node.id == preview.offer.edit.nodeId,
  );
  expect(node.allocated, allocated);
  if (allocated)
    expect(node.allocationMode, preview.offer.edit.allocationMode!.luaValue);
  final remote = await mcp.call('export_build');
  expect(remote['revision'], preview.offer.preview.comparison.revision + 1);
  expect(await file.readAsString(), remote['xml']);
  final expected = preview.offer.preview.comparison.after.life;
  expect(expected, isNotNull);
  expect(model.state.report!.stats['Life'], expected);
}

Future<WorkshopCubit> _openWorkshop(
  Directory root,
  String fixture, {
  required String executable,
  EngineOptions? primary,
}) async {
  final builds = await Directory.fromUri(root.uri.resolve('builds/')).create();
  await File('integration_test/fixtures/v2/$fixture.xml')
      .copy(builds.uri.resolve('Fireball.xml').toFilePath());
  final library = PobBuildLibrary(root);
  await library.configure(builds.path);
  await library.activate('Fireball.xml');
  return _primaryWorkshop(root, executable, primary: primary);
}

ConditionEditorCubit _conditionForm(WorkshopCubit model) {
  final editor = ConditionEditorCubit(
    ConditionDefinition(
      id: 'areaLevel',
      name: 'Уровень противника',
      type: 'count',
    ),
    model.state.report!.config['areaLevel'],
    model.conditionEditorCommit(),
  );
  addTearDown(editor.close);
  return editor;
}

Future<void> _editWorkshopCondition(
  WorkshopCubit model,
  EngineMcpPeer mcp,
) async {
  final stale = _conditionForm(model);
  final afterExternal = model.stream.firstWhere(
    (state) => !state.busy && state.report?.config['areaLevel'] == 68,
  );
  await mcp.call('edit_build', {
    'expected_revision': 1,
    'request_id': 'condition-mcp',
    'edit': {
      'config': {
        'name': 'areaLevel',
        'value': {'type': 'number', 'value': '68'},
      },
    },
  });
  await afterExternal.timeout(const Duration(seconds: 30));
  stale.text('69');
  expect(await stale.save(), isFalse);
  expect(stale.state.error, contains('Сборка изменилась'));
  final editor = _conditionForm(model)..text('79');
  expect(await editor.save(), isTrue, reason: editor.state.error);
  expect(model.state.report!.config['areaLevel'], 79);
  final exported = await mcp.call('export_build');
  expect(exported['xml'], contains('name="areaLevel" number="79"'));
  final timer = Stopwatch()..start();
  while (model.engineSession.state.snapshot?.build?.calculation == null) {
    if (timer.elapsed > const Duration(seconds: 25)) {
      fail('Движок не опубликовал расчёт новой ревизии');
    }
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }
  expect(
    model.engineSession.state.snapshot?.build?.calculation?.life,
    greaterThan(0),
  );
}

Future<String> _cliBuildXml(
  String executable,
  List<String> flags, {
  String session = 'main',
}) async {
  final result = await Process.run(executable, [
    'build',
    'export',
    '--session',
    session,
    '--raw',
    ...flags,
  ], stdoutEncoding: utf8);
  expect(result.exitCode, 0, reason: '${result.stderr}');
  return result.stdout as String;
}

Future<String> _cli(String executable, List<String> args) async {
  final result = await Process.run(
    executable,
    args,
    stdoutEncoding: utf8,
    stderrEncoding: utf8,
  );
  expect(result.exitCode, 0, reason: '${result.stderr}');
  return result.stdout as String;
}

Future<void> _waitForShutdown(EngineOptions options) async {
  final record = File.fromUri(
    Directory(options.runtimeDirectory).uri
        .resolve('pob2-engine/${options.profile}/connection.json'),
  );
  final deadline = DateTime.now().add(const Duration(seconds: 8));
  while (await record.exists()) {
    if (DateTime.now().isAfter(deadline))
      throw StateError('Сервер не завершился после отключения клиентов');
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }
}

Future<void> _checkMarketEditor(String executable) async {
  final opened = await _startWorkshop(executable, 'witch_fireball');
  final before = await opened.file.readAsString();
  final model = opened.model;
  await model.mcpEditor.enable();
  expect(model.mcpEditor.enabled, isTrue, reason: model.mcpEditor.state.error);
  final endpoint = model.components.store.root.uri.resolve(
    'mcp-editor/endpoint.json',
  );
  final peer = EngineMcpPeer(
    await Process.start(executable, [
      'editor',
      '--endpoint',
      endpoint.toFilePath(),
    ]),
  );
  addTearDown(peer.close);
  await peer.initialize();
  const tool = 'pob_editor_market';
  final first = await peer.call(tool, {'action': 'read'});
  final prices = jsonMap(
    (await peer.call(tool, {
      'action': 'prices',
      'category': 'armour',
      'refresh': false,
    }))['result'],
  );
  expect(prices['league'], jsonMap(first['result'])['league']);
  expect(jsonRows(prices['feeds']), hasLength(2));
  final named = await peer.call('pob_trade_prices', {
    'league': 'Standard',
    'category': 'accessory',
    'source': 'scout',
  });
  expect(jsonRows(jsonMap(named['result'])['feeds']).single['source'], 'scout');
  expect(jsonMap(first['result'])['bookVersion'], 0);
  final added = await peer.call(tool, {
    'action': 'add',
    'bookVersion': 0,
    'expectedRevision': first['revision'],
    'items': [
      {
        'slot': 'Ring 1',
        'raw': 'Rarity: Normal\nIron Ring\n--------\n+21 to Strength',
        'currency': 'divine',
        'price': 2,
      },
    ],
  });
  expect(jsonMap(added['result'])['bookVersion'], 1);
  final analysis = await peer.call('pob_trade_analyze_build', {
    'slots': ['Ring 1'],
  });
  expect(
    jsonRows(jsonMap(analysis['result'])['slots']).single['slot'],
    'Ring 1',
  );
  final compared = jsonMap(
    (await peer.call(tool, {'action': 'optimize'}))['result'],
  );
  expect(jsonRows(compared['items']).single['error'], isNull);
  expect(compared['evaluated'], 1);
  final id = jsonRows(compared['items']).single['id'];
  final bought = jsonMap(
    (await peer.call(tool, {
      'action': 'purchase',
      'ids': [id],
      'bookVersion': 1,
    }))['result'],
  );
  expect(bought['spent'], 2);
  expect(
    (await model.marketRepository().load()).offers.single.status,
    'bought',
  );
  expect(await opened.file.readAsString(), before);
  await model.mcpEditor.disable();
}
