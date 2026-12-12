import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/legacy/component_repository.dart';

import 'package:pob2_ui/data/engine_maintenance.dart';
import 'package:pob2_ui/data/installation_store.dart';
import 'package:pob2_ui/data/workbench_client.dart';
import 'package:pob2_ui/domain/component.dart';
import 'package:pob2_ui/domain/engine_session.dart';
import 'package:pob2_ui/ui/components_view.dart';
import 'package:pob2_ui/ui/core/panels.dart';
import 'package:pob2_ui/ui/core/spark_theme.dart';
import 'package:pob2_ui/ui/workshop_cubit.dart';

void main() {
  testWidgets('Панель показывает версии и результат doctor', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final model = WorkshopCubit(
      ComponentRepository(
        store: InstallationStore(Directory('unused-engine-test')),
      ),
      WorkbenchClient(),
    );
    addTearDown(model.close);
    await tester.pumpWidget(
      MaterialApp(
        theme: Spark.theme(),
        home: Scaffold(
          body: ComponentsView(model: model, maintenance: const _Maintenance()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Установлена: v0.0.15'), findsOneWidget);
    await tester.tap(find.text('Проверить обновления'));
    await tester.pumpAndSettle();
    expect(find.text('Последняя: v0.0.16'), findsOneWidget);
    expect(find.text('Данные игры'), findsOneWidget);
    expect(find.text('Обновить PoB2Engine'), findsOneWidget);
    expect(find.byKey(const Key('client-catalog')), findsOneWidget);
    await tester.tap(find.text('Запустить doctor'));
    await tester.pumpAndSettle();
    expect(find.text('Локальная проверка пройдена'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final width in [420.0, 1200.0]) {
    testWidgets('Карточки движка и данных адаптируются к ширине $width', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(Size(width, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      const directory = 'C:/PoB/data/PathOfBuildingCommunity/v0.23.1';
      const logLine = 'Подключён PoB2Engine';
      final components =
          ComponentRepository(
              store: InstallationStore(Directory('unused-components-test')),
            )
            ..active = {
              Component.pob: const Installation(
                tag: 'v0.23.1',
                commit: '7d6f530cbdab20389ff8bc6ba97a37ac27f74e41',
                directory: directory,
              ),
            };
      final model = WorkshopCubit(components, WorkbenchClient())
        ..addLog(logLine);
      await tester.pumpWidget(
        MaterialApp(
          theme: Spark.theme(),
          home: Scaffold(body: ComponentsView(model: model)),
        ),
      );
      await tester.pumpAndSettle();
      final pob = tester.getRect(find.byKey(const Key('client-catalog')));
      final engine = tester.getRect(
        find.byKey(const Key('engine-management-panel')),
      );
      if (width > 760) {
        expect(pob.top, engine.top);
        expect(pob.left, greaterThan(engine.right));
      } else {
        expect(pob.top, greaterThan(engine.bottom));
        expect(pob.left, engine.left);
      }
      expect(find.text('Изображения камней и вещей'), findsNothing);
      expect(find.text('Изображения дерева GGG'), findsNothing);
      expect(
        find.text('Встроенное дерево GGG 1.0.0 - 10 классов'),
        findsOneWidget,
      );
      final panel = find.byKey(const Key('client-catalog'));
      expect(
        find.descendant(of: panel, matching: find.byType(SelectableText)),
        findsNothing,
      );
      final packs = find.byKey(const Key('game-pack-management'));
      await _checkExpansion(tester, packs, 'Изображения дерева GGG');
      await tester.ensureVisible(find.byKey(const Key('client-catalog')));
      await tester.pumpAndSettle();
      final journal = find.byKey(const Key('engine-profile-log'));
      expect(tester.widget(journal), isA<PanelExpansionTile>());
      expect(find.textContaining('Встроенное дерево GGG'), findsOneWidget);
      await _checkExpansion(tester, journal, logLine);

      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await model.close();
    });
  }
}

Future<void> _checkExpansion(
  WidgetTester tester,
  Finder tile,
  String detail,
) async {
  final content = find.descendant(
    of: tile,
    matching: find.textContaining(detail),
  );
  final heading = find.descendant(of: tile, matching: find.byType(ListTile));
  await tester.ensureVisible(heading);
  await tester.pumpAndSettle();
  expect(content, findsNothing);
  await tester.tap(heading);
  await tester.pumpAndSettle();
  expect(content, findsOneWidget);
  await tester.tap(heading);
  await tester.pumpAndSettle();
  expect(content, findsNothing);
}

class _Maintenance extends EngineMaintenance {
  const _Maintenance() : super('fixture');

  @override
  Future<Map<String, dynamic>> version() async => {
    'version': 'v0.0.15',
    'protocol_version': 'pob2.v1',
  };

  @override
  Future<EngineUpdates> checkUpdates() async => (
    engine: (latest: 'v0.0.16', status: 'available', message: null),
    pob: (latest: 'v0.24.0', status: 'available', message: null),
  );

  @override
  Future<Map<String, dynamic>> doctor([EngineOptions? options]) async => {
    'status': 'ok',
  };
}
