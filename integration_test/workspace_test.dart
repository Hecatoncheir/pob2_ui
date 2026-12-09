import 'dart:io';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as path;
import 'package:xml/xml.dart';
import 'package:pob2_ui/data/engine_components.dart';
import 'package:pob2_ui/data/installation_store.dart';
import 'package:pob2_ui/data/workbench_client.dart';
import 'package:pob2_ui/data/pob_build_library.dart';
import 'package:pob2_ui/data/tree_progression_exchange.dart';
import 'package:pob2_ui/data/appearance_repository.dart';
import 'package:pob2_ui/domain/appearance.dart';
import 'package:pob2_ui/domain/build_report.dart';
import 'package:pob2_ui/domain/progression_comparison.dart';
import 'package:pob2_ui/domain/tree_progression.dart';
import 'package:pob2_ui/ui/app.dart';
import 'package:pob2_ui/ui/tree_canvas.dart';
import 'package:pob2_ui/ui/tree_view.dart';
import 'package:pob2_ui/ui/tree_hover_card.dart';
import 'package:pob2_ui/ui/workshop_cubit.dart';
import 'package:pob2_ui/ui/progression_comparison_bloc.dart';
import 'package:pob2_ui/ui/node_power_panel.dart';
import 'package:pob2_ui/ui/node_power_cubit.dart';
import 'package:pob2_ui/ui/app_update_cubit.dart';
import 'package:pob2_ui/data/language_preferences.dart';
import 'package:pob2_ui/data/game_dictionary_repository.dart';
import 'package:pob2_ui/domain/app_language.dart';
import 'package:pob2_ui/ui/language_bloc.dart';
import 'package:pob2_ui/ui/core/spark_art.dart';
import 'package:pob2_ui/data/interface_scale_repository.dart';
import 'package:pob2_ui/ui/interface_scale_bloc.dart';
import 'package:pob2_ui/domain/tree_allocation_mode.dart';
import 'package:pob2_ui/data/xml_file_service.dart';
import 'package:pob2_ui/ui/exit_protection.dart';
import 'package:pob2_ui/ui/library_view.dart';

import '../test/support/tree_interaction.dart';

class SelectedXmlFiles implements XmlFileDialogs {
  String? path;
  @override
  Future<String?> open() async => path;
  @override
  Future<String?> save(String suggestedName) async => path;
}

Duration get _workspaceTestLimit => switch (Platform.operatingSystem) {
  'windows' => const Duration(minutes: 10),
  'linux' => const Duration(minutes: 12),
  _ => const Duration(minutes: 8),
};

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Настоящее дерево, иконки, путь Lua и XML в новом интерфейсе', (
    tester,
  ) async {
    final root = InstallationStore.defaultRoot();
    if (!Platform.environment.containsKey('POB2_UI_HOME')) {
      throw StateError(
        'Задайте отдельный профиль POB2_UI_HOME с установленными компонентами',
      );
    }
    final dialogs = SelectedXmlFiles();
    final builds = await Directory.fromUri(
      root.uri.resolve('integration-pob-builds/'),
    ).create();
    final library = PobBuildLibrary(root);
    await library.configure(builds.path);
    final model = WorkshopCubit(
      EngineComponents(store: InstallationStore(root)),
      WorkbenchClient(),
      library: library,
      files: XmlFileService(dialogs: dialogs),
    );
    addTearDown(model.close);
    final updates = AppUpdateCubit(root: root);
    addTearDown(updates.close);
    final language = LanguageBloc(
      LanguagePreferences(root),
      GameDictionaryRepository(root),
    );
    addTearDown(language.close);
    final scale = InterfaceScaleBloc(InterfaceScaleRepository(root));
    addTearDown(scale.close);
    await _stage('Подключение Lua', model.initialize);
    expect(model.state.error, isNull);
    expect(model.engine.connected, isTrue);
    final witch = model.state.classes.firstWhere(
      (entry) => entry['name'] == 'Witch',
    );
    await model.createBuild(
      witch['id'] as int,
      90,
      name: 'Проверка интерфейса Lua',
    );
    final originalId = model.state.library.activeId!;
    await _addRealSkill(model);
    expect(model.state.error, isNull);
    expect(model.state.document?.stale, isFalse);
    expect(model.state.document?.tree?.original?.commands, isNotEmpty);
    final life = model.state.report!.stats['Life'];
    expect(life, greaterThan(0));
    expect(model.state.document!.tree!.nodes.length, greaterThan(1000));
    await model.waitForTreeArtwork();
    expect(model.state.document!.tree!.iconError, isNull);
    expect(model.state.document!.tree!.icons.length, greaterThan(100));
    await tester.pumpWidget(
      RepaintBoundary(
        key: const Key('review-image'),
        child: ExitProtection(
          model: model,
          child: PobApp(
            model: model,
            updates: updates,
            language: language,
            interfaceScale: scale,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _waitForImages(tester);
    await tester.pumpAndSettle();
    expect(model.state.document!.tree!.original, isNotNull);
    await _capture(tester);
    expect(find.byType(TreeView), findsOneWidget);
    await _showProgression(tester);
    await _recordProgressionStep(tester, '1');
    await _showParameters(tester);
    await _stage('Путь, Undo и Redo', () => _searchAndAllocate(tester, model));
    await tester.pumpAndSettle();
    await _stage('Смена атрибута', () => _selectAttribute(tester, model));
    await _stage('Два набора оружия', () => _selectWeaponModes(tester, model));
    await _stage('Темы и подсказки', () => _switchTheme(tester));
    await _stage('Влияние узлов', () => _searchNodePower(tester, model));
    expect(model.state.error, isNull);
    expect(model.state.report!.stats['Life'], greaterThan(0));
    final xml = await model.exportXml();
    final stats = model.state.report!.stats;
    await model.importXml(xml!);
    expect(model.state.error, isNull);
    expect(model.state.report!.stats, stats);
    await _expectImportedPlan(model, xml);
    await _stage(
      'Файлы XML, отказ импорта и заметки',
      () => _fileWorkflow(tester, model, dialogs, root),
    );
    await _stage('Общая папка PoB', () => _sharedFolderWorkflow(model, builds));
    for (final tab in [
      'items',
      'skills',
      'conditions',
      'calculations',
      'tree',
    ]) {
      await tester.tap(find.byKey(ValueKey('tab-$tab')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
    await _stage(
      'Переводы дерева',
      () => _localizeTree(tester, model, language),
    );
    await _stage(
      'Масштаб 135, 200 и 100 процентов',
      () => _reviewScale(tester, scale),
    );
    debugPrint('Начало: компоненты и библиотека');
    await tester.tap(find.byKey(const ValueKey('page-components')));
    await tester.pumpAndSettle();
    await _capture(tester, suffix: '-components');
    await _verifyLibraryCard(tester, model, originalId);
    debugPrint('Готово: компоненты и библиотека');
    await tester.pumpWidget(
      RepaintBoundary(
        key: const Key('review-image'),
        child: ExitProtection(model: model, child: const SizedBox.shrink()),
      ),
    );
    await tester.pumpAndSettle();
  }, timeout: Timeout(_workspaceTestLimit));
}

Future<void> _verifyLibraryCard(
  WidgetTester tester,
  WorkshopCubit model,
  String id,
) async {
  await tester.tap(find.byKey(const ValueKey('page-library')));
  await tester.pumpAndSettle();
  await _waitForIdle(tester, model);
  await tester.pumpAndSettle();
  final page = find.byType(LibraryView);
  expect(page, findsOneWidget);
  expect(model.state.library.entries.map((entry) => entry.id), contains(id));
  final card = find.byKey(ValueKey('delete-build-$id'));
  await tester.scrollUntilVisible(
    card,
    160,
    scrollable: find
        .descendant(of: page, matching: find.byType(Scrollable))
        .first,
  );
  expect(card, findsOneWidget);
}

Future<void> _stage(String label, Future<void> Function() action) async {
  final watch = Stopwatch()..start();
  debugPrint('Начало: $label');
  await action();
  debugPrint('Готово: $label (${watch.elapsed.inSeconds} с)');
}

Future<void> _recordProgressionStep(
  WidgetTester tester,
  String level, {
  String title = '',
  String note = '',
}) async {
  await tester.pumpAndSettle();
  final add = find.byTooltip('Сохранить этап');
  await _waitForProgression(tester, () {
    if (add.evaluate().isEmpty) return false;
    final button = find.ancestor(of: add, matching: find.byType(IconButton));
    return tester.widget<IconButton>(button).onPressed != null;
  });
  await tester.tap(add);
  final dialog = find.byType(AlertDialog);
  await _waitForProgression(tester, () => dialog.evaluate().isNotEmpty);
  await tester.pumpAndSettle();
  await tester.enterText(find.byKey(const Key('progression-level')), level);
  if (title.isNotEmpty)
    await tester.enterText(find.byKey(const Key('progression-title')), title);
  if (note.isNotEmpty)
    await tester.enterText(find.byKey(const Key('progression-note')), note);
  await tester.tap(
    find.descendant(of: dialog, matching: find.text('Сохранить')),
  );
  final stage = find.text('Уровень $level');
  await _waitForProgression(tester, () => stage.evaluate().isNotEmpty);
}

Future<void> _reviewProgression(
  WidgetTester tester,
  WorkshopCubit model,
) async {
  final before = splitTreeProgression((await model.exportXml())!).xml;
  final tree = find.byKey(const Key('passive-tree'));
  final bounds = tester.getRect(tree);
  await _showProgression(tester);
  expect(tester.getRect(tree), bounds);
  await _recordProgressionStep(
    tester,
    '10',
    title: 'Акт 1',
    note: 'Взять новый камень',
  );
  expect(find.text('Взять новый камень'), findsOneWidget);
  expect(find.byType(ActionChip), findsWidgets);
  await _capture(tester, suffix: '-progression');
  await tester.tap(find.text('Уровень 1'));
  await tester.pumpAndSettle();
  final exported = splitTreeProgression((await model.exportXml())!);
  expect(exported.xml, before);
  expect(exported.progression!.steps.map((step) => step.level), [1, 10]);
  expect(exported.progression!.steps.last.details, (
    level: 10,
    title: 'Акт 1',
    note: 'Взять новый камень',
  ));
  await _applyProgression(tester, model, exported.progression!.steps);
  await _showParameters(tester);
}

Future<void> _applyProgression(
  WidgetTester tester,
  WorkshopCubit model,
  List<TreeProgressionStep> steps,
) async {
  final before = model.state.report!;
  final history = model.state.history.undo;
  final apply = find.byKey(const Key('apply-progression-stage'));
  for (final step in steps) {
    if (step != steps.first) {
      await tester.tap(find.text(step.title));
      await tester.pumpAndSettle();
    }
    final preview = await _previewTreeStage(tester, model, step, apply);
    await _confirmProgression(tester);
    await _waitForIdle(tester, model);
    expect(model.state.error, isNull);
    expect(model.state.report!.level, step.level);
    expect(_selectedProgressionNodes(model), step.nodes);
    expect(model.state.report!.stats['Life'], preview.after.stats['Life']);
    expect(model.state.report!.stats['Mana'], preview.after.stats['Mana']);
    expect(
      model.state.report!.stats['FullDPS'],
      preview.after.stats['FullDPS'],
    );
    expect(model.state.report!.stats['Life'], isNot(before.stats['Life']));
  }
  expect(model.state.history.undo, history + 2);
  await model.undo();
  expect(model.state.report!.level, steps.first.level);
  await model.redo();
  expect(model.state.report!.level, steps.last.level);
  expect(_selectedProgressionNodes(model), steps.last.nodes);
  await model.undo();
  await model.undo();
  expect(model.state.report!.level, before.level);
  expect(model.state.report!.stats, before.stats);
  await tester.pumpAndSettle();
  await _reviewProgressionLoadout(tester, model);
}

Future<ProgressionComparison> _previewTreeStage(
  WidgetTester tester,
  WorkshopCubit model,
  TreeProgressionStep step,
  Finder apply,
) async {
  final live = model.state.report!;
  final nodes = _selectedProgressionNodes(model);
  final history = model.state.history;
  await tester.ensureVisible(apply);
  await tester.tap(apply);
  final preview = await _readProgressionPreview(tester);
  expect(preview.before, same(live));
  expect(preview.after.level, step.level);
  expect(preview.nodes.added, step.nodes.difference(nodes));
  expect(preview.nodes.removed, nodes.difference(step.nodes));
  expect(model.state.report, same(live));
  expect(_selectedProgressionNodes(model), nodes);
  expect(model.state.history, history);
  return preview;
}

Future<ProgressionComparison> _readProgressionPreview(
  WidgetTester tester,
) async {
  final details = find.byKey(const Key('progression-comparison'));
  final elapsed = Stopwatch()..start();
  while (details.evaluate().isEmpty &&
      elapsed.elapsed < const Duration(seconds: 90)) {
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Не удалось сравнить этап'), findsNothing);
  }
  expect(details, findsOneWidget, reason: 'Предпросмотр этапа не рассчитан');
  await tester.pumpAndSettle();
  return tester
      .element(details)
      .read<ProgressionComparisonBloc>()
      .state
      .comparison!;
}

Future<void> _confirmProgression(WidgetTester tester) async {
  final dialog = find.byType(AlertDialog).last;
  await tester.tap(
    find.descendant(of: dialog, matching: find.text('Применить этап')),
  );
  await tester.pumpAndSettle();
}

Future<void> _reviewProgressionLoadout(
  WidgetTester tester,
  WorkshopCubit model,
) async {
  final original = model.state.report!;
  final nodes = _selectedProgressionNodes(model);
  const ring =
      'Item Class: Rings\nRarity: Rare\nTide Loop\nLazuli Ring\n'
      '--------\nItem Level: 80\n--------\n+50 to maximum Life\n';
  expect((await model.equipItem('Ring 1', raw: ring)).committed, isTrue);
  final lifeWithRing = model.state.report!.stats['Life'] as num;
  expect(lifeWithRing, greaterThan(original.stats['Life'] as num));
  final ice = (await model.catalogs.gems()).firstWhere(
    (gem) => gem.name == 'Ice Nova',
  );
  expect(
    (await model.addSkillGroup('Ледяная группа', [
      {'id': ice.id, 'level': 5},
    ])).committed,
    isTrue,
  );
  await tester.pumpAndSettle();
  await _applyLoadoutPart(tester, model, 'Умения');
  expect(model.state.report!.groups.length, original.groups.length);
  expect(model.state.report!.stats['Life'], lifeWithRing);
  await model.undo();
  expect(model.state.report!.groups.length, original.groups.length + 1);
  await tester.pumpAndSettle();
  await _applyLoadoutPart(tester, model, 'Экипировка');
  expect(model.state.report!.stats['Life'], original.stats['Life']);
  expect(model.state.report!.groups.length, original.groups.length + 1);
  expect(model.state.report!.level, original.level);
  expect(_selectedProgressionNodes(model), nodes);
  await model.undo();
  expect(model.state.report!.stats['Life'], lifeWithRing);
  await model.undo();
  await model.undo();
  expect(model.state.report!.stats, original.stats);
  await tester.pumpAndSettle();
}

Future<void> _applyLoadoutPart(
  WidgetTester tester,
  WorkshopCubit model,
  String label,
) async {
  final apply = find.byKey(const Key('apply-progression-stage'));
  await tester.ensureVisible(apply);
  await tester.tap(apply);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 350));
  final tree = find.widgetWithText(CheckboxListTile, 'Уровень и дерево');
  final part = find.widgetWithText(CheckboxListTile, label);
  expect(tester.widget<CheckboxListTile>(tree).value, isTrue);
  await tester.tap(tree);
  await tester.pumpAndSettle();
  expect(tester.widget<CheckboxListTile>(tree).value, isFalse);
  await tester.tap(part);
  await tester.pump();
  expect(tester.widget<CheckboxListTile>(part).value, isTrue);
  final preview = await _readProgressionPreview(tester);
  expect(preview.nodes.added, isEmpty);
  expect(preview.nodes.removed, isEmpty);
  await _confirmProgression(tester);
  await _waitForIdle(tester, model);
  expect(model.state.report!.stats['Life'], preview.after.stats['Life']);
}

Set<int> _selectedProgressionNodes(WorkshopCubit model) => {
  for (final node in model.state.document!.tree!.nodes)
    if (node.allocated && isProgressionNode(node.kind)) node.id,
};

Future<void> _showProgression(WidgetTester tester) async {
  final inspector = find.byKey(const Key('open-statistics'));
  if (inspector.evaluate().isNotEmpty) {
    await tester.tap(inspector);
    await tester.pumpAndSettle();
  }
  await tester.tap(find.byKey(const Key('inspector-plan')));
  await tester.pumpAndSettle();
}

Future<void> _showParameters(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('inspector-parameters')));
  final dialog = find.byType(Dialog);
  if (dialog.evaluate().isNotEmpty) {
    Navigator.pop(tester.element(dialog));
  }
  await tester.pumpAndSettle();
}

Future<void> _waitForProgression(
  WidgetTester tester,
  bool Function() ready,
) async {
  for (var attempt = 0; attempt < 30 && !ready(); attempt++) {
    await Future<void>.delayed(const Duration(milliseconds: 30));
    await tester.pump(const Duration(milliseconds: 100));
  }
  expect(ready(), isTrue);
  await tester.pumpAndSettle();
}

Future<void> _fileWorkflow(
  WidgetTester tester,
  WorkshopCubit model,
  SelectedXmlFiles dialogs,
  Directory root,
) async {
  final id = model.state.library.activeId!;
  final stats = model.state.report!.stats;
  await model.buildNotes.readNotes(id);
  await model.buildNotes.saveNotes(id, 'Проверка заметок с настоящим Lua');
  final file = File.fromUri(root.uri.resolve('Проверка файлового XML.xml'));
  dialogs.path = file.path;
  await _waitForIdle(tester, model);
  await model.saveXmlFile();
  expect(model.state.error, isNull);
  expect(model.state.status, 'XML сохранён');
  final xml = await file.readAsString();
  expect(xml, contains('<PathOfBuilding'));
  await _rejectBadFile(model, dialogs, root);
  dialogs.path = file.path;
  await model.openXmlFile();
  expect(model.state.error, isNull);
  expect(model.state.report!.stats, stats);
  await _expectImportedPlan(model, xml);
  expect(model.state.library.active!.title, 'Проверка файлового XML');
  expect(
    await model.buildNotes.readNotes(id),
    'Проверка заметок с настоящим Lua',
  );
  expect(
    await model.buildNotes.readNotes(model.state.library.activeId!),
    'Проверка заметок с настоящим Lua',
  );
  final before = model.state.library.entries.length;
  final active = model.state.library.activeId!;
  dialogs.path = path.join(model.sharedLibrary!.directory!, active);
  await model.openXmlFile();
  expect(model.state.library.activeId, active);
  expect(model.state.library.entries.length, before);
  await model.openBuild(id);
  await model.checkpoint();
  expect(model.state.report!.stats, stats);
}

Future<void> _expectImportedPlan(WorkshopCubit model, String xml) async {
  final expected = splitTreeProgression(xml).progression!;
  final key = model.progressionKey!;
  expect(
    (key.version, key.characterClass),
    (expected.version, expected.characterClass),
  );
  final restored = await model.progressionRepository(key).load();
  expect(
    encodeProgressionSteps(restored),
    encodeProgressionSteps(expected.steps),
  );
}

Future<void> _sharedFolderWorkflow(
  WorkshopCubit model,
  Directory builds,
) async {
  final id = model.state.library.activeId!;
  final original = File(path.join(builds.path, id));
  final xml = await original.readAsString();
  final document = XmlDocument.parse(xml);
  document.rootElement.getElement('Build')!.setAttribute('level', '89');
  final external = document.toXmlString();
  final updated = model.stream.firstWhere(
    (state) => !state.busy && state.report?.level == 89,
  );
  await original.writeAsString(external, flush: true);
  await updated.timeout(const Duration(seconds: 25));
  expect(model.state.error, isNull);
  expect(model.state.report!.level, 89);
  final local = model.state.library.entries.singleWhere(
    (entry) => entry.title.endsWith(' · правки PoB II'),
  );
  expect(await File(path.join(builds.path, local.id)).readAsString(), xml);
  expect(await original.readAsString(), external);
  await model.buildNotes.readNotes(id);
  await model.buildNotes.saveNotes(id, 'Заметка в общей папке');
  expect(await original.readAsString(), contains('Заметка в общей папке'));
  expect(model.state.library.activeId, id);
}

Future<void> _rejectBadFile(
  WorkshopCubit model,
  SelectedXmlFiles dialogs,
  Directory root,
) async {
  final id = model.state.library.activeId;
  final stats = model.state.report!.stats;
  final history = model.state.history;
  final bad = File.fromUri(root.uri.resolve('invalid.xml'));
  await bad.writeAsString('<broken>');
  dialogs.path = bad.path;
  await model.openXmlFile();
  expect(model.state.error, isNotNull);
  expect(model.state.library.activeId, id);
  expect(model.state.report!.stats, stats);
  expect(model.state.document!.stale, isFalse);
  expect(model.state.history, history);
  dialogs.path = null;
  await model.openXmlFile();
  expect(model.state.library.activeId, id);
}

Future<void> _capture(WidgetTester tester, {String suffix = ''}) async {
  final path = Platform.environment['POB2_UI_SCREENSHOT'];
  if (path == null) return;
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(const Key('review-image')),
  );
  final image = await boundary.toImage();
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  final output = File(path.replaceFirst('.png', '$suffix.png'));
  await output.parent.create(recursive: true);
  await output.writeAsBytes(data!.buffer.asUint8List());
  image.dispose();
}

Future<void> _reviewScale(WidgetTester tester, InterfaceScaleBloc scale) async {
  await tester.tap(find.byKey(const Key('appearance-settings')));
  await tester.pumpAndSettle();
  scale.add(const InterfaceScaleSet(125));
  await tester.pumpAndSettle();
  await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  await tester.sendKeyEvent(LogicalKeyboardKey.equal);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
  await tester.pumpAndSettle();
  expect(scale.state.percent, 135);
  await _capture(tester, suffix: '-scale-settings');
  await tester.tap(find.text('Готово'));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('tree-search')));
  await tester.pump();
  await tester.enterText(find.byKey(const Key('tree-search')), 'Интеллект');
  await tester.pump();
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await tester.pumpAndSettle();
  await tester.ensureVisible(treeInteractionViewport());
  await tester.pumpAndSettle();
  final mouse = await tester.createGesture(kind: ui.PointerDeviceKind.mouse);
  await mouse.addPointer(location: Offset.zero);
  await mouse.moveTo(treeInteractionCenter(tester));
  await _waitForHover(tester);
  final tooltip = tester.getRect(find.byType(TreeHoverCard));
  final bounds = tester.getRect(find.byKey(const Key('review-image')));
  expect(tooltip.left, greaterThanOrEqualTo(bounds.left));
  expect(tooltip.right, lessThanOrEqualTo(bounds.right + 1));
  expect(tooltip.bottom, lessThanOrEqualTo(bounds.bottom + 1));
  await _capture(tester, suffix: '-scale-tooltip');
  await mouse.moveTo(const Offset(4, 4));
  await mouse.removePointer();
  expect(
    await InterfaceScaleRepository(InstallationStore.defaultRoot()).load(),
    135,
  );
  scale.add(const InterfaceScaleSet(200));
  await tester.pumpAndSettle();
  await _waitForImages(tester);
  await _capture(tester, suffix: '-scale-maximum');
  expect(tester.takeException(), isNull);
  scale.add(const InterfaceScaleSet(100));
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}

Future<void> _switchTheme(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('appearance-settings')));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Тёмная'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Готово'));
  await tester.pumpAndSettle();
  expect(
    Theme.of(tester.element(find.byType(Scaffold))).brightness,
    Brightness.dark,
  );
  await _capture(tester, suffix: '-dark');
  final mouse = await tester.createGesture(kind: ui.PointerDeviceKind.mouse);
  await mouse.addPointer(location: Offset.zero);
  await mouse.moveTo(treeInteractionCenter(tester));
  await _waitForHover(tester);
  await _capture(tester, suffix: '-dark-hover');
  await mouse.moveTo(const Offset(4, 4));
  await mouse.removePointer();
  await tester.pumpAndSettle();
  final saved = await AppearanceRepository(InstallationStore.defaultRoot())
      .load();
  expect(saved, AppTheme.dark);
}

Future<void> _searchNodePower(WidgetTester tester, WorkshopCubit model) async {
  expect(model.engine.tools, contains('pob_node_power'));
  await tester.tap(find.byTooltip('Найти узлы по характеристике'));
  await tester.pump();
  expect(_powerButton(tester).selected, isTrue);
  final panel = find.byType(NodePowerPanel);
  for (var attempt = 0; attempt < 100; attempt++) {
    await tester.pump(const Duration(milliseconds: 100));
    if (tester.widget<NodePowerPanel>(panel).model.state.metrics.isNotEmpty)
      break;
  }
  final power = tester.widget<NodePowerPanel>(panel).model;
  expect(power.state.error, isNull);
  final xml = await model.exportXml();
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('node-power-calculate')));
  for (
    var attempt = 0;
    attempt < 1800 && power.state.report == null;
    attempt++
  ) {
    await tester.pump(const Duration(milliseconds: 100));
    if (power.state.error != null) fail(power.state.error!);
  }
  expect(power.state.report!.entries, isNotEmpty);
  await tester.pumpAndSettle();
  final target = power.state.report!.entries.first['id'] as int;
  final viewer = tester.widget<InteractiveViewer>(
    find.byKey(const Key('passive-tree')),
  );
  final before = viewer.transformationController!.value.clone();
  await tester.tap(find.byKey(ValueKey('power-node-$target')));
  await tester.pumpAndSettle();
  expect(viewer.transformationController!.value, isNot(before));
  expect(await model.exportXml(), xml);
  await tester.pumpAndSettle();
  await _capture(tester, suffix: '-power');
  expect(tester.takeException(), isNull);
  await model.treeAction(target, false);
  await tester.pumpAndSettle();
  expect(power.state.report, isNotNull);
  expect(
    power.state.report!.entries.any((entry) => entry['id'] == target),
    isFalse,
  );
  await _waitForPower(tester, power);
  await model.undo();
  await tester.pumpAndSettle();
  await _waitForPower(tester, power);
  await tester.tap(find.byTooltip('Найти узлы по характеристике'));
  await tester.pumpAndSettle();
  expect(_powerButton(tester).selected, isFalse);
}

Future<void> _waitForPower(WidgetTester tester, NodePowerCubit power) async {
  for (var attempt = 0; attempt < 1800; attempt++) {
    await tester.pump(const Duration(milliseconds: 100));
    if (power.state.error != null) fail(power.state.error!);
    if (power.state.progress == null && power.state.stale == false) return;
  }
  fail('Lua не завершил обновление списка узлов');
}

ArtIconButton _powerButton(WidgetTester tester) =>
    tester.widget<ArtIconButton>(find.byKey(const Key('node-power-toggle')));

Future<void> _localizeTree(
  WidgetTester tester,
  WorkshopCubit model,
  LanguageBloc language,
) async {
  final xml = await model.exportXml();
  final stats = model.state.report!.stats;
  await _selectLanguage(language, AppLanguage.russian);
  expect(language.state.error, isNull);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('tree-search')));
  await tester.pump();
  await tester.enterText(find.byKey(const Key('tree-search')), 'Интеллект');
  await tester.pump();
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await tester.pumpAndSettle();
  final painter = tester
      .widgetList<CustomPaint>(find.byType(CustomPaint))
      .map((widget) => widget.painter)
      .whereType<TreePainter>()
      .first;
  expect(painter.matches, isNotEmpty);
  expect(painter.query, 'Интеллект');
  expect(painter.scene.nodes[painter.selected]!.name, 'Intelligence');
  final mouse = await tester.createGesture(kind: ui.PointerDeviceKind.mouse);
  await mouse.addPointer(location: Offset.zero);
  await mouse.moveTo(treeInteractionCenter(tester));
  await _waitForHover(tester);
  expect(
    find.descendant(
      of: find.byType(TreeHoverCard),
      matching: find.text('Интеллект'),
    ),
    findsOneWidget,
  );
  await _capture(tester, suffix: '-ru');
  await mouse.moveTo(const Offset(4, 4));
  await mouse.removePointer();
  await _selectLanguage(language, AppLanguage.japanese);
  expect(language.state.error, isNull);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('tree-search')));
  await tester.pump();
  await tester.enterText(find.byKey(const Key('tree-search')), '知性');
  await tester.pump();
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await tester.pumpAndSettle();
  await _capture(tester, suffix: '-ja');
  expect(model.state.report!.stats, stats);
  expect(await model.exportXml(), xml);
  await _selectLanguage(language, AppLanguage.russian);
  await tester.pumpAndSettle();
  expect(
    await LanguagePreferences(InstallationStore.defaultRoot()).load(),
    AppLanguage.russian,
  );
  expect(tester.takeException(), isNull);
}

Future<void> _selectLanguage(LanguageBloc bloc, AppLanguage language) async {
  final loaded = bloc.stream.firstWhere(
    (state) => state.language == language && !state.loading,
  );
  bloc.add(LanguageSelected(language));
  await loaded;
  await bloc.pendingSave;
}

Future<void> _selectAttribute(WidgetTester tester, WorkshopCubit model) async {
  final catalog = await model.engine.call('pob_catalog', {
    'kind': 'nodes',
    'query': 'Attribute',
    'limit': 200,
  });
  final candidates = jsonRows(catalog['entries'])
      .where(
        (node) =>
            node['allocated'] != true &&
            jsonRows(node['attributeOptions']).isNotEmpty,
      )
      .toList();
  candidates.sort((a, b) => (a['points'] as num).compareTo(b['points'] as num));
  final target = candidates.first['id'] as int;
  final before = model.state.report!.stats['Dex'];
  await tester.tap(find.byKey(const Key('tree-search')));
  await tester.pump();
  await tester.enterText(find.byKey(const Key('tree-search')), '$target');
  await tester.pump();
  final input = find.descendant(
    of: find.byKey(const Key('tree-search')),
    matching: find.byType(EditableText),
  );
  expect(tester.widget<EditableText>(input).controller.text, '$target');
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await tester.pumpAndSettle();
  await tester.tapAt(treeInteractionCenter(tester));
  for (
    var attempt = 0;
    attempt < 100 && find.byKey(const Key('attribute-2')).evaluate().isEmpty;
    attempt++
  ) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  if (find.byKey(const Key('attribute-2')).evaluate().isEmpty) {
    await _capture(tester, suffix: '-attribute-error');
  }
  await tester.tap(find.byKey(const Key('attribute-2')));
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
  await _capture(tester, suffix: '-attributes');
  await tester.tap(find.text('Выбрать путь'));
  await _waitForIdle(tester, model);
  final allocated = model.state.document!.tree!.nodes.firstWhere(
    (node) => node.id == target,
  );
  expect(allocated.allocated, isTrue);
  expect(allocated.name, 'Dexterity');
  expect(model.state.report!.stats['Dex'], greaterThan(before as num));
  await tester.pumpAndSettle();
  final nodes = model.state.report!.raw['allocatedNodes'];
  final points = model.state.report!.points;
  await tester.tapAt(treeInteractionCenter(tester));
  await _waitForAttributePicker(tester);
  await tester.tap(find.byKey(const Key('attribute-3')));
  await tester.tap(find.text('Применить'));
  await _waitForIdle(tester, model);
  await tester.pumpAndSettle();
  final changed = model.state.document!.tree!.nodes.firstWhere(
    (node) => node.id == target,
  );
  expect(changed.allocated, isTrue);
  expect(changed.name, 'Intelligence');
  expect(model.state.report!.raw['allocatedNodes'], nodes);
  expect(model.state.report!.points, points);
  await tester.tapAt(treeInteractionCenter(tester));
  await _waitForAttributePicker(tester);
  await tester.tap(find.text('Вернуть очко'));
  await _waitForIdle(tester, model);
  await tester.pumpAndSettle();
  expect(
    model.state.document!.tree!.nodes
        .firstWhere((node) => node.id == target)
        .allocated,
    isFalse,
  );
}

Future<void> _waitForAttributePicker(WidgetTester tester) async {
  for (var attempt = 0; attempt < 100; attempt++) {
    await tester.pump(const Duration(milliseconds: 100));
    if (find.byKey(const Key('attribute-3')).evaluate().isNotEmpty) return;
  }
  fail('Не открылся выбор атрибута');
}

Future<void> _selectWeaponModes(
  WidgetTester tester,
  WorkshopCubit model,
) async {
  final first = await _allocateWeaponNode(
    tester,
    model,
    TreeAllocationMode.weaponOne,
  );
  final second = await _allocateWeaponNode(
    tester,
    model,
    TreeAllocationMode.weaponTwo,
  );
  final xml = await model.exportXml();
  expect(xml, contains('<WeaponSet1'));
  expect(xml, contains('<WeaponSet2'));
  await model.importXml(xml!);
  expect(model.state.treeMode, TreeAllocationMode.weaponTwo);
  final nodes = model.state.document!.tree!.nodes;
  expect(nodes.firstWhere((node) => node.id == first).allocationMode, 1);
  expect(nodes.firstWhere((node) => node.id == second).allocationMode, 2);
  await tester.pumpAndSettle();
  await _capture(tester, suffix: '-weapon-mode');
  await tester.ensureVisible(find.byKey(const Key('tree-mode-0')));
  await tester.tap(find.byKey(const Key('tree-mode-0')));
  await _waitForIdle(tester, model);
  expect(model.state.treeMode, TreeAllocationMode.common);
}

Future<int> _allocateWeaponNode(
  WidgetTester tester,
  WorkshopCubit model,
  TreeAllocationMode mode,
) async {
  final button = find.byKey(Key('tree-mode-${mode.luaValue}'));
  await tester.ensureVisible(button);
  await tester.tap(button);
  await _waitForIdle(tester, model);
  expect(model.state.treeMode, mode);
  await tester.pumpAndSettle();
  final catalog = await model.engine.call('pob_catalog', {
    'kind': 'nodes',
    'query': 'Damage',
    'limit': 200,
  });
  final candidates = jsonRows(catalog['entries'])
      .where(
        (node) =>
            node['allocated'] != true &&
            node['type'] == 'Normal' &&
            jsonRows(node['attributeOptions']).isEmpty &&
            node['points'] is num,
      )
      .toList();
  candidates.sort((a, b) => (a['points'] as num).compareTo(b['points'] as num));
  final id = candidates.first['id'] as int;
  await tester.ensureVisible(find.byKey(const Key('tree-search')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('tree-search')));
  await tester.pump();
  await tester.enterText(find.byKey(const Key('tree-search')), '$id');
  await tester.pump();
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await tester.pumpAndSettle();
  await tester.ensureVisible(treeInteractionViewport());
  await tester.pumpAndSettle();
  await tester.tapAt(treeInteractionCenter(tester));
  await _waitForIdle(tester, model);
  await tester.pumpAndSettle();
  await _capture(tester, suffix: '-weapon-${mode.luaValue}');
  final node = model.state.document!.tree!.nodes.firstWhere(
    (node) => node.id == id,
  );
  expect(node.allocated, isTrue);
  expect(node.allocationMode, mode.luaValue);
  expect(model.state.error, isNull);
  return id;
}

Future<void> _addRealSkill(WorkshopCubit model) async {
  final result = await model.engine.call('pob_catalog', {
    'kind': 'gems',
    'query': 'Fireball',
  });
  final gem = jsonRows(result['entries']).first;
  await model.engine.call('pob_add_skill_group', {
    'label': 'Огненный шар',
    'gems': [
      {'id': gem['id'], 'level': 1},
    ],
  });
  await model.refreshReport();
}

Future<void> _waitForImages(WidgetTester tester) async {
  for (var attempt = 0; attempt < 600; attempt++) {
    final error = find.byKey(const Key('tree-decode-error'));
    if (error.evaluate().isNotEmpty) fail(tester.widget<Text>(error).data!);
    final painters = tester.widgetList<CustomPaint>(find.byType(CustomPaint));
    final tree = painters
        .map((widget) => widget.painter)
        .whereType<TreePainter>()
        .first;
    if (tree.icons.length > 100) return;
    await tester.pump(const Duration(milliseconds: 100));
  }
  fail('Flutter не декодировал иконки дерева');
}

Future<void> _searchAndAllocate(
  WidgetTester tester,
  WorkshopCubit model,
) async {
  final tree = model.state.document!.tree!;
  final candidates = await model.engine.call('pob_catalog', {
    'kind': 'nodes',
    'query': 'Damage',
    'limit': 50,
  });
  final target = jsonRows(candidates['entries']).first['id'] as int;
  final file = File(
    path.join(model.sharedLibrary!.directory!, model.state.library.activeId!),
  );
  final original = await file.readAsString();
  final node = tree.nodes.firstWhere((node) => node.id == target);
  await tester.enterText(find.byKey(const Key('tree-search')), '${node.id}');
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await tester.pumpAndSettle();
  final center = treeInteractionCenter(tester);
  final mouse = await tester.createGesture(kind: ui.PointerDeviceKind.mouse);
  await mouse.addPointer(location: Offset.zero);
  await mouse.moveTo(center);
  await _waitForHover(tester);
  final tooltip = tester.widget<TreeHoverCard>(find.byType(TreeHoverCard));
  expect(tooltip.title, node.name);
  expect(tooltip.state.preview!.path, contains(target));
  expect(tooltip.state.preview!.scene!.commands.length, greaterThan(2));
  expect(tooltip.state.preview!.path.length, greaterThan(1));
  expect(
    model.state.document!.tree!.nodes
        .firstWhere((entry) => entry.id == target)
        .allocated,
    isFalse,
  );
  await _capture(tester);
  await mouse.moveTo(const Offset(4, 4));
  await tester.pumpAndSettle();
  await tester.tapAt(center);
  await tester.pumpAndSettle();
  await _waitForIdle(tester, model);
  expect(
    model.state.document!.tree!.nodes
        .firstWhere((entry) => entry.id == target)
        .allocated,
    isTrue,
  );
  expect(await file.readAsString(), isNot(original));
  await tester.tap(find.byKey(const Key('undo-build')));
  await _waitForIdle(tester, model);
  expect(
    XmlDocument.parse(await file.readAsString()).rootElement
        .getElement('Tree')!
        .toXmlString(),
    XmlDocument.parse(original).rootElement.getElement('Tree')!.toXmlString(),
  );
  expect(
    model.state.document!.tree!.nodes
        .firstWhere((entry) => entry.id == target)
        .allocated,
    isFalse,
  );
  await tester.tapAt(center);
  await _waitForIdle(tester, model);
  await tester.pumpAndSettle();
  await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  await tester.sendKeyEvent(LogicalKeyboardKey.keyZ);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
  await _waitForIdle(tester, model);
  expect(
    model.state.document!.tree!.nodes
        .firstWhere((node) => node.id == target)
        .allocated,
    isFalse,
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('redo-build')));
  await _waitForIdle(tester, model);
  expect(
    model.state.document!.tree!.nodes
        .firstWhere((node) => node.id == target)
        .allocated,
    isTrue,
  );
  final restoredStats = model.state.report!.stats;
  await model.undo();
  await tester.pumpAndSettle();
  await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
  await tester.sendKeyEvent(LogicalKeyboardKey.keyZ);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
  await _waitForIdle(tester, model);
  expect(
    model.state.document!.tree!.nodes
        .firstWhere((node) => node.id == target)
        .allocated,
    isTrue,
  );
  expect(model.state.report!.stats, restoredStats);
  await _stage(
    'План прокачки на дереве Lua',
    () => _reviewProgression(tester, model),
  );
  await model.undo();
  await mouse.removePointer();
}

Future<void> _waitForHover(WidgetTester tester) async {
  for (var attempt = 0; attempt < 300; attempt++) {
    final card = find.byType(TreeHoverCard);
    if (card.evaluate().isNotEmpty) {
      final state = tester.widget<TreeHoverCard>(card).state;
      if (state.error != null) fail(state.error!);
      if (state.preview != null) return;
    }
    await tester.pump(const Duration(milliseconds: 100));
  }
  fail('Подсказка Lua не появилась');
}

Future<void> _waitForIdle(WidgetTester tester, WorkshopCubit model) async {
  for (var attempt = 0; attempt < 300 && model.state.busy; attempt++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  expect(model.state.busy, isFalse);
  expect(model.state.error, isNull);
}
