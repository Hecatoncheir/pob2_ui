import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pob2_ui/data/engine_session_client.dart';
import 'package:pob2_ui/data/game_catalog_repository.dart';
import 'package:pob2_ui/data/installation_store.dart';
import 'package:pob2_ui/data/pob_build_library.dart';
import 'package:pob2_ui/domain/build_report.dart';
import 'package:pob2_ui/domain/engine_session.dart';
import 'package:pob2_ui/domain/skill_gem.dart';
import 'package:pob2_ui/l10n/generated/app_localizations.dart';
import 'package:pob2_ui/ui/core/spark_theme.dart';
import 'package:pob2_ui/ui/skill_group_cubit.dart';
import 'package:pob2_ui/ui/skill_group_sockets.dart';
import 'package:pob2_ui/ui/skill_group_dialog.dart';
import 'package:pob2_ui/ui/skill_socket_summary.dart';
import 'package:pob2_ui/ui/skill_support_comparison_dialog.dart';
import 'package:pob2_ui/ui/workshop_cubit.dart';
import 'package:pob2_ui/ui/workshop_state.dart';

import 'skill_workspace_widget_test.dart' show workspaceReport;
import 'support/editor_fakes.dart';
import 'support/engine_connection_fake.dart';
import 'support/legacy/component_repository.dart';
import 'support/temporary_directory.dart';

const _valid = 'support-a';
const _invalid = 'support-b';
const _warning = 'Der Effekt gilt nur unter den gewählten Bedingungen.';
const _error =
    'Der ursprüngliche Rechner konnte diese Variante nicht berechnen.';
const _gems = [
  fireball,
  {
    'id': _valid,
    'name': 'Unterstützung für kontrollierte Zerstörung',
    'support': true,
  },
  {
    'id': _invalid,
    'name': 'Unterstützung für konzentrierten Wirkungsbereich',
    'support': true,
  },
];

void main() {
  for (final (width, height, compact) in [
    (288.0, 235.0, false),
    (434.0, 100.0, true),
  ]) {
    testWidgets('Пять поддержек в два ряда без прокрутки при ширине $width', (
      tester,
    ) async {
      final gems = <JsonMap>[
        fireball,
        for (var i = 1; i <= 5; i++)
          {
            'name': 'Камень $i',
            'id': 'support-$i',
            'support': true,
            'enabled': true,
            'level': 1,
            'quality': 0,
          },
      ];
      final engine = EditorCatalogEngine(gemEntries: gems);
      final model = EditorWorkshop(engine, report: workspaceReport());
      addTearDown(model.close);
      final group = {...model.state.report!.skillGroups.first, 'gems': gems};
      final editor = SkillGroupCubit(
        GameCatalogRepository(engine),
        model.skillGroupEditor(1),
        groupId: 1,
        group: group,
        initial: groupGemDrafts(group),
      );
      addTearDown(editor.close);
      await tester.pumpWidget(
        MaterialApp(
          theme: Spark.theme(),
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: width,
                child: SkillGroupSockets(
                  editor: editor,
                  state: editor.state,
                  supportsOnly: true,
                  compact: compact,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final grid = find.byKey(const Key('gem-socket-strip'));
      expect(
        find.descendant(of: grid, matching: find.byType(Scrollable)),
        findsNothing,
      );
      final cells = [
        for (int i = 1; i <= 5; i++) find.byKey(ValueKey('gem-socket-$i')),
      ];
      final rects = cells.map(tester.getRect).toList();
      expect(rects.map((r) => r.top).toSet().length, 2);
      for (final cell in rects) {
        expect(cell.left, greaterThanOrEqualTo(0));
        expect(cell.right, lessThanOrEqualTo(width));
        expect(cell.bottom, lessThanOrEqualTo(height));
      }
      await tester.tap(cells.last);
      await tester.pump();
      expect(editor.state.selectedKey, 5);
      await tester.dragFrom(
        tester.getCenter(cells.last),
        tester.getCenter(cells.first) - tester.getCenter(cells.last),
      );
      await tester.pumpAndSettle();
      expect(editor.state.gems[1].key, 5);
    });
  }
  testWidgets('В каталоге поддержек есть отступы перед поиском и камнями', (
    tester,
  ) async {
    final engine = EditorCatalogEngine(gemEntries: _gems);
    final model = EditorWorkshop(engine, report: workspaceReport());
    addTearDown(model.close);
    final group = model.state.report!.skillGroups.first;
    final editor = SkillGroupCubit(
      GameCatalogRepository(engine),
      model.skillGroupEditor(1),
      groupId: 1,
      group: group,
      initial: groupGemDrafts(group),
    );
    addTearDown(editor.close);
    await editor.load();
    await tester.pump();
    await tester.pumpWidget(
      MaterialApp(
        theme: Spark.theme(),
        home: Scaffold(
          body: SkillGemCatalog(
            editor,
            editor.state,
            supportsOnly: true,
            compare: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final summary = find.byType(SkillSocketSummary);
    final search = find.byKey(const Key('gem-search'));
    expect(tester.getTopLeft(search).dy - tester.getBottomLeft(summary).dy, 8);
    final compare = find.byKey(const Key('compare-supports'));
    final tile = find.byKey(const ValueKey('catalog-gem-$_valid'));
    expect(
      tester.getTopLeft(tile).dy - tester.getBottomLeft(compare).dy,
      greaterThanOrEqualTo(8),
    );
  });

  testWidgets(
    'Сравнение в узком окне показывает дробный DPS и ошибки варианта',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(610, 780));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final model = (await tester.runAsync(_openWorkshop))!;
      final group = model.state.report!.skillGroups.singleWhere(
        (g) => g['id'] == 1,
      );
      final editor = SkillGroupCubit(
        GameCatalogRepository(model.engine),
        model.skillGroupEditor(1),
        groupId: 1,
        group: group,
        initial: groupGemDrafts(group),
      );
      addTearDown(editor.close);
      await editor.load();
      expect(editor.state.catalog.map((gem) => gem.id), contains(_valid));
      expect(model.skillSupportSource, isNotNull);
      await tester.pumpWidget(
        MaterialApp(
          theme: Spark.theme(),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('de'),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () =>
                    showSkillSupportComparison(context, model, editor),
                child: const Text('Öffnen'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Öffnen'));
      await tester.pumpAndSettle();
      await _choose(tester, _valid);
      await _choose(tester, _invalid);
      expect(find.textContaining('12.82'), findsOneWidget);
      expect(find.textContaining('13.57 (+0.75)\n$_warning'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('apply-compared-support-$_valid')),
        findsOneWidget,
      );
      final failed = find.byKey(const ValueKey('compare-result-$_invalid'));
      await tester.scrollUntilVisible(
        failed,
        60,
        scrollable: find.descendant(
          of: find.byKey(const Key('support-comparison-results')),
          matching: find.byType(Scrollable),
        ),
      );
      expect(find.text(_error), findsOneWidget);
      expect(
        find.byKey(const ValueKey('apply-compared-support-$_invalid')),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
      Navigator.of(tester.element(failed)).pop();
      await tester.pumpAndSettle();
    },
  );
}

Future<void> _choose(WidgetTester tester, String id) async {
  await tester.tap(find.byKey(ValueKey('compare-choice-$id')));
  await tester.pump(const Duration(milliseconds: 220));
  await tester.pumpAndSettle();
}

Future<WorkshopCubit> _openWorkshop() async {
  final root = await Directory.systemTemp.createTemp('pob-support-comparison-');
  addTearDown(() => removeTemporaryDirectory(root));
  final folder = await Directory.fromUri(root.uri.resolve('builds/')).create();
  final file = await File('integration_test/fixtures/witch_fireball.xml')
      .copy(folder.uri.resolve('Fireball.xml').toFilePath());
  final connection = _ComparisonConnection(await file.readAsString());
  addTearDown(connection.events.close);
  final library = PobBuildLibrary(root);
  await library.configure(folder.path);
  await library.activate('Fireball.xml');
  final workshop = WorkshopCubit(
    ComponentRepository(store: InstallationStore(root)),
    EditorCatalogEngine(gemEntries: _gems),
    library: library,
    openEngineSession: (_) async => connection,
    deferTree: true,
    initialState: WorkshopState(
      library: await library.scan(),
      document: (
        report: workspaceReport(),
        tree: null,
        stale: false,
        treeError: null,
      ),
    ),
  );
  addTearDown(workshop.close);
  await workshop.connectEngine(
    const EngineOptions(),
    bindCurrentBuild: true,
    useSessionXml: true,
  );
  return workshop;
}

class _ComparisonConnection extends FakeEngineConnection
    implements EngineSkillSupportReader, EngineWorkshopReader {
  _ComparisonConnection(String xml)
    : super(
        EngineSnapshot(
          'main',
          'Fireball',
          1,
          build: EngineBuild(xml: xml, level: 90, inputRevision: 1),
        ),
      );

  @override
  bool get supportsSkillComparison => true;

  @override
  Future<BuildReport?> readReport(EngineSnapshot snapshot) async =>
      workspaceReport();

  @override
  Future<Set<String>> compatibleSkillSupports(
    EngineSnapshot current,
    int group,
    int position,
  ) async => const {_valid, _invalid};

  @override
  Future<EngineSupportComparison> compareSkillSupports(
    EngineSnapshot current,
    EngineSupportDraft draft,
    List<String> supports,
  ) async => (
    xmlHash: 'comparison-fixture',
    effectId: 'FireballPlayer',
    revision: current.revision,
    before: 12.817708333333,
    results: <EngineSupportVariant>[
      for (final id in supports)
        if (id == _valid)
          (
            id: id,
            after: 13.567708333333,
            delta: .75,
            warnings: [_warning],
            error: null,
            errorCode: null,
          )
        else
          (
            id: id,
            after: null,
            delta: null,
            warnings: [],
            error: _error,
            errorCode: 'UNSUPPORTED',
          ),
    ],
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
