import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/legacy/component_repository.dart';

import 'package:pob2_ui/data/installation_store.dart';
import 'package:pob2_ui/data/workbench_client.dart';
import 'package:pob2_ui/domain/build_report.dart';
import 'package:pob2_ui/ui/core/panels.dart';
import 'package:pob2_ui/ui/core/spark_theme.dart';
import 'package:pob2_ui/ui/report_views.dart';
import 'package:pob2_ui/ui/shell_bloc.dart';
import 'package:pob2_ui/ui/workshop_cubit.dart';
import 'package:pob2_ui/ui/workshop_state.dart';

import 'support/workshop_fixture.dart';
import 'support/dispose_widget_bloc.dart';
import 'support/editor_fakes.dart';

void main() {
  testWidgets(
    'Показатели умения отделяют постепенный урон от попадания и базовые затраты от итоговых',
    (tester) async {
      final report = BuildReport.fromJson({
        ...fixture.raw,
        'stats': {
          'BaseManaCost': 20,
          'ManaCost': 23,
          'HitDPS': 75.5055,
          'DamagePerAttempt': 37.5,
          'DirectHitDPS': 75,
          'DotDPS': 19.7333,
          'AilmentDPS': 17.75,
          'FullDPS': 112.9888,
          'BaseDuration': 5,
        },
      });
      final model = EditorWorkshop(EditorCatalogEngine(), report: report);
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        await model.close();
      });
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CalculationsView(report: report, model: model),
          ),
        ),
      );
      expect(find.text('Базовый расход маны'), findsOneWidget);
      expect(find.text('Расход маны с поддержками'), findsOneWidget);
      expect(find.text('Постепенный DPS до защиты цели'), findsOneWidget);
      expect(find.text('19,73'), findsOneWidget);
      expect(find.text('75,51'), findsOneWidget);
      expect(find.text('Урон за попытку с учётом промаха'), findsOneWidget);
      expect(find.text('DPS прямых попаданий'), findsOneWidget);
      expect(find.text('DPS одного снаряда при контакте'), findsNothing);
      expect(find.text('DPS состояний умения'), findsOneWidget);
      expect(find.text('17,75'), findsOneWidget);
      expect(find.text('Базовый предел зомби'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Расчёты показывают доступные части и варианты умения', (
    tester,
  ) async {
    const selection = {
      'entries': [
        {'id': 1, 'label': 'Первый'},
        {'id': 2, 'label': 'Второй'},
      ],
      'selected': 2,
      'enabled': true,
    };
    final model = EditorWorkshop(
      EditorCatalogEngine(),
      report: BuildReport.fromJson({
        ...fixture.raw,
        'snapshot': {
          'buildInfo': {
            ...fixture.character,
            'parts': selection,
            'statSets': selection,
          },
        },
      }),
    );
    final shell = ShellBloc()
      ..add(const WorkshopTabSelected(WorkshopTab.calculations));
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await disposeWidgetBloc(tester, shell);
      await model.close();
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CalculationsView(report: model.state.report!, model: model),
        ),
      ),
    );
    for (final control in ['parts', 'statSets']) {
      final menu = find.byKey(ValueKey('main-skill-$control'));
      expect(tester.widget<DropdownButton<int>>(menu).value, 2);
      await tester.tap(menu);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Первый').last);
      await tester.pumpAndSettle();
      expect(model.selectedMain, (control, 1));
    }
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CalculationsView(report: fixture, model: model),
        ),
      ),
    );
    expect(find.byKey(const ValueKey('main-skill-parts')), findsNothing);
    expect(find.byKey(const ValueKey('main-skill-statSets')), findsNothing);
  });

  for (final brightness in Brightness.values) {
    testWidgets(
      'Заголовок закреплён над списком, группы имеют округлую рамку: $brightness',
      (tester) async {
        final model = WorkshopCubit(
          ComponentRepository(
            store: InstallationStore(Directory('unused-panel-test')),
          ),
          WorkbenchClient(),
          initialState: WorkshopState(
            document: (
              report: BuildReport.fromJson({
                ...fixture.raw,
                'stats': {...fixture.stats, 'CommonPointsLimit': 91},
              }),
              tree: tree,
              stale: false,
              treeError: null,
            ),
          ),
        );
        final shell = ShellBloc();
        await tester.pumpWidget(
          MaterialApp(
            theme: Spark.theme(brightness: brightness),
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 330,
                  height: 480,
                  child: StatisticsPanel(model: model, shell: shell),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final header = find.byKey(const Key('statistics-header'));
        final before = tester.getRect(header);
        final viewport = tester.getRect(
          find.byKey(const Key('statistics-scroll')),
        );
        expect(viewport.top, greaterThan(before.top));
        expect(viewport.top, lessThan(before.bottom));
        expect(
          find.descendant(of: header, matching: find.byType(BackdropFilter)),
          findsOneWidget,
        );
        await tester.drag(
          find.byKey(const Key('statistics-scroll')),
          const Offset(0, -150),
        );
        await tester.pumpAndSettle();
        expect(tester.getRect(header), before);
        final group = find.byKey(const PageStorageKey('stat-group-Урон'));
        await Scrollable.ensureVisible(tester.element(group), alignment: .25);
        await tester.pumpAndSettle();
        await tester.tap(group);
        await tester.pumpAndSettle();
        final tile = tester.widget<ExpansionTile>(
          find.descendant(of: group, matching: find.byType(ExpansionTile)),
        );
        expect(
          (tile.shape! as RoundedRectangleBorder).borderRadius,
          BorderRadius.circular(14),
        );
        expect(tile.clipBehavior, Clip.antiAlias);
        expect(
          find.text('Средний урон попадания до защиты цели'),
          findsOneWidget,
        );
        for (final title in ['Сопротивления', 'Характеристики']) {
          final target = await _scrollToGroup(tester, title);
          await tester.tap(target);
          await tester.pumpAndSettle();
        }
        tester
            .state<ScrollableState>(find.byType(Scrollable).first)
            .position
            .jumpTo(0);
        await tester.pumpAndSettle();
        await _scrollToGroup(tester, 'Характеристики');
        expect(find.text('Ловкость'), findsOneWidget);
        final footer = find.widgetWithText(
          DotLabel,
          'Расчёт на Go · данные GGG',
        );
        await tester.scrollUntilVisible(
          footer,
          150,
          scrollable: find.byType(Scrollable).first,
        );
        final points = find.widgetWithText(PanelExpansionTile, 'Очки дерева');
        expect(
          tester.getTopLeft(footer).dy - tester.getBottomLeft(points).dy,
          16,
        );
        expect(tester.getRect(header), before);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        await disposeWidgetBloc(tester, shell);
        await model.close();
      },
    );
  }
}

Future<Finder> _scrollToGroup(WidgetTester tester, String title) async {
  final target = find.byKey(PageStorageKey('stat-group-$title'));
  await tester.scrollUntilVisible(
    target,
    150,
    scrollable: find.byType(Scrollable).first,
  );
  await Scrollable.ensureVisible(tester.element(target), alignment: .25);
  await tester.pumpAndSettle();
  return target;
}
