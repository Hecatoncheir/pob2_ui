import 'support/workshop_fixture.dart';
import 'support/dispose_widget_bloc.dart';
import 'support/editor_fakes.dart';

import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/legacy/component_repository.dart';

import 'package:pob2_ui/data/installation_store.dart';
import 'package:pob2_ui/data/trade_leagues.dart';
import 'package:pob2_ui/data/workbench_client.dart';
import 'package:pob2_ui/domain/library_entry.dart';
import 'package:pob2_ui/ui/app.dart';
import 'package:pob2_ui/ui/build_dialogs.dart';
import 'package:pob2_ui/ui/core/spark_theme.dart';
import 'package:pob2_ui/ui/workshop_cubit.dart';
import 'package:pob2_ui/ui/workshop_state.dart';
import 'package:pob2_ui/data/interface_scale_repository.dart';
import 'package:pob2_ui/ui/interface_scale_bloc.dart';

class _ClassPickerModel extends WorkshopCubit {
  _ClassPickerModel()
    : super(
        ComponentRepository(
          store: InstallationStore(Directory('test-components')),
        ),
        WorkbenchClient(),
        tradeLeagues: TradeLeagues(
          fetch: () async => [
            {'Value': 'Прошлая лига', 'IsCurrent': false},
            {'Value': 'HC Новая лига', 'IsCurrent': true},
            {'Value': 'Новая лига', 'IsCurrent': true},
          ],
        ),
        initialState: WorkshopState(
          classes: [
            {'id': 1, 'name': 'Witch'},
            {'id': 4, 'name': 'Monk'},
            {'id': 7, 'name': 'Druid'},
          ],
        ),
      );

  int? selectedClass;
  String? selectedLeague;

  void openBuildInLeague(String league) {
    emit(
      state.copyWith(
        library: LibraryState(
          activeId: 'Сборка.xml',
          entries: [
            LibraryEntry(
              id: 'Сборка.xml',
              title: 'Сборка',
              characterClass: 'Monk',
              level: 90,
              updated: DateTime(2026, 12, 19),
              league: league,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Future<void> createBuild(
    int classId,
    int level, {
    String name = 'Новая сборка',
    String? league,
  }) async {
    selectedClass = classId;
    selectedLeague = league;
  }
}

void main() {
  testWidgets('Класс новой сборки выбирается кнопкой с иконкой', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final model = _ClassPickerModel();
    addTearDown(model.close);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showNewBuild(context, model),
              child: const Text('Открыть'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Открыть'));
    await tester.pumpAndSettle();
    final submit = find.text('Создать сборку');
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('Выберите класс'), findsOneWidget);

    final monk = find.byKey(const ValueKey('build-class-4'));
    expect(
      find.descendant(
        of: monk,
        matching: find.byIcon(Icons.self_improvement_rounded),
      ),
      findsOneWidget,
    );
    await tester.ensureVisible(monk);
    await tester.tap(monk);
    await tester.pumpAndSettle();
    expect(tester.widget<ChoiceChip>(monk).selected, isTrue);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(model.selectedClass, 4);
    expect(model.selectedLeague, 'Новая лига');

    model.openBuildInLeague('HC Новая лига');
    await tester.tap(find.text('Открыть'));
    await tester.pumpAndSettle();
    final picker = find.byKey(const Key('build-league'));
    expect(tester.state<FormFieldState<String>>(picker).value, 'HC Новая лига');
    await tester.ensureVisible(picker);
    await tester.tap(picker);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hardcore').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(monk);
    await tester.tap(monk);
    await tester.pumpAndSettle();
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(model.selectedLeague, 'Hardcore');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Рабочее дерево при масштабе 200% в небольшом окне', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final model = WorkshopCubit(
      ComponentRepository(
        store: InstallationStore(Directory('test-components')),
      ),
      WorkbenchClient(),
      initialState: WorkshopState(
        document: (report: fixture, tree: tree, stale: false, treeError: null),
      ),
    );
    final scale = InterfaceScaleBloc(
      InterfaceScaleRepository(Directory('test-components')),
      initialPercent: 200,
    );
    await tester.pumpWidget(PobApp(model: model, interfaceScale: scale));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.byKey(const Key('tree-search')));
    await tester.tap(find.byKey(const Key('tree-search')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await disposeWidgetBloc(tester, scale);
    await model.close();
  });
  for (final connected in [false, true]) {
    testWidgets('Боковая панель показывает состояние PoB2Engine: $connected', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(1280, 850));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final model = WorkshopCubit(
        ComponentRepository(
          store: InstallationStore(Directory('test-components')),
        ),
        connected ? EditorCatalogEngine() : WorkbenchClient(),
      );
      addTearDown(model.close);
      await tester.pumpWidget(PobApp(model: model));
      await tester.pumpAndSettle();

      final status = find.byKey(const Key('engine-connection-status'));
      final label = find.descendant(
        of: status,
        matching: find.text(
          connected ? 'PoB2Engine' : 'PoB2Engine не подключён',
        ),
      );
      expect(label, findsOneWidget);
      expect(
        find.bySemanticsLabel(
          connected ? 'Подключён PoB2Engine' : 'PoB2Engine не подключён',
        ),
        findsOneWidget,
      );
      final text = tester.widget<Text>(label);
      expect(text.textAlign, TextAlign.center);
      expect(text.maxLines, 2);
      expect(text.textWidthBasis, TextWidthBasis.longestLine);
      final dot = find.descendant(of: status, matching: find.byType(Container));
      final colors = Spark.of(tester.element(dot));
      final decoration =
          tester.widget<Container>(dot).decoration! as BoxDecoration;
      expect(decoration.color, connected ? colors.green : colors.warning);
      final group = tester.getRect(dot).expandToInclude(tester.getRect(label));
      expect(group.center.dx, closeTo(tester.getCenter(status).dx, 0.1));
      expect(group.width, lessThan(tester.getSize(status).width));
      expect(find.text('Lua подключён'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  for (final size in const [
    Size(360, 800),
    Size(768, 850),
    Size(1280, 800),
    Size(1366, 768),
    Size(1920, 1080),
  ]) {
    testWidgets('Новая навигация без переполнения: ${size.width}', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final model = WorkshopCubit(
        ComponentRepository(
          store: InstallationStore(Directory('test-components')),
        ),
        WorkbenchClient(),
      );
      addTearDown(model.close);
      await tester.pumpWidget(PobApp(model: model));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Ваша следующая сборка'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('page-market')));
      await tester.pumpAndSettle();
      expect(find.text('Открыть PoB2Engine'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const ValueKey('page-components')));
      await tester.pumpAndSettle();
      expect(find.text('Проверить обновления'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const ValueKey('page-library')));
      await tester.pumpAndSettle();
      expect(find.text('Здесь будут ваши сборки'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Отчёт, предупреждения и пять разделов: ${size.width}', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final model = WorkshopCubit(
        ComponentRepository(
          store: InstallationStore(Directory('test-components')),
        ),
        WorkbenchClient(),
        initialState: WorkshopState(
          document: (
            report: fixture,
            tree: tree,
            stale: false,
            treeError: null,
          ),
        ),
      );
      addTearDown(model.close);
      await tester.pumpWidget(PobApp(model: model));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Предупреждения: 1'), findsOneWidget);
      await tester.tap(find.text('Предупреждения: 1'));
      await tester.pumpAndSettle();
      expect(find.text('Недостаточно интеллекта'), findsOneWidget);
      await tester.tap(find.text('Закрыть'));
      await tester.pumpAndSettle();
      for (final tab in [
        'Предметы',
        'Умения',
        'Условия',
        'Расчёты',
        'Дерево',
      ]) {
        final finder = find.text(tab).first;
        await tester.ensureVisible(finder);
        await tester.tap(finder);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    });
  }
}
