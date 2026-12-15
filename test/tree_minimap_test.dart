import 'dart:io';
import 'dart:ui' show FragmentProgram, PointerDeviceKind, SemanticsAction;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pob2_ui/data/engine_components.dart';
import 'package:pob2_ui/data/installation_store.dart';
import 'package:pob2_ui/data/workbench_client.dart';
import 'package:pob2_ui/ui/app.dart';
import 'package:pob2_ui/ui/tree_minimap_painter.dart';
import 'package:pob2_ui/ui/core/spark_art.dart';
import 'package:pob2_ui/ui/core/spark_theme.dart';
import 'package:pob2_ui/ui/core/tree_glass.dart';
import 'package:pob2_ui/ui/core/ui_translation.dart';
import 'package:pob2_ui/ui/tree_canvas.dart';
import 'package:pob2_ui/ui/tree_view.dart';
import 'package:pob2_ui/ui/workshop_cubit.dart';
import 'package:pob2_ui/ui/workshop_state.dart';

import 'support/workshop_fixture.dart';

final _map = find.byKey(const Key('tree-minimap'));
final _frame = find.byKey(const Key('tree-minimap-viewport'));
final _canvas = find.byKey(const Key('passive-tree'));
final _artwork = find.byWidgetPredicate(
  (widget) => widget is CustomPaint && widget.painter is TreePainter,
);

WorkshopCubit _model() {
  final model = WorkshopCubit(
    EngineComponents(store: InstallationStore(Directory('unused-minimap'))),
    WorkbenchClient(),
    initialState: WorkshopState(
      document: (report: fixture, tree: tree, stale: false, treeError: null),
    ),
  );
  addTearDown(model.close);
  return model;
}

Future<WorkshopCubit> _openTree(WidgetTester tester) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(1280, 800);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  final model = _model();
  await tester.pumpWidget(PobApp(model: model));
  await tester.pumpAndSettle();
  await tester.ensureVisible(
    find.byKey(const Key('tree-interaction-viewport')),
  );
  await tester.pumpAndSettle();
  expect(_map.hitTestable(), findsOneWidget);
  return model;
}

TransformationController _camera(WidgetTester tester) =>
    tester.widget<InteractiveViewer>(_canvas).transformationController!;

Rect _viewport(WidgetTester tester) =>
    tester.widget<TreeFrost>(find.byType(TreeFrost)).viewport!;

int? _selection(WidgetTester tester) =>
    (tester.widget<CustomPaint>(_artwork).painter! as TreePainter).selected;

Offset _sceneAtMapPoint(WidgetTester tester, Offset point) {
  final map = tester.getRect(_map);
  return (point - map.topLeft) * (tester.getSize(_artwork).width / map.width);
}

void _expectCameraAt(WidgetTester tester, Offset mapPoint) {
  final focus = _camera(tester).toScene(_viewport(tester).center);
  expect(
    focus,
    offsetMoreOrLessEquals(_sceneAtMapPoint(tester, mapPoint), epsilon: .01),
  );
}

Rect _expectSynchronizedFrame(WidgetTester tester) {
  final map = tester.getRect(_map);
  final scale = map.width / tester.getSize(_artwork).width;
  final camera = _camera(tester);
  final viewport = _viewport(tester);
  final expected = Rect.fromPoints(
    map.topLeft + camera.toScene(viewport.topLeft) * scale,
    map.topLeft + camera.toScene(viewport.bottomRight) * scale,
  ).intersect(map);
  final actual = tester.getRect(_frame);
  expect(actual, rectMoreOrLessEquals(expected, epsilon: .01));
  return actual;
}

Finder _treeButton(String icon) => find.byWidgetPredicate(
  (widget) => widget is ArtIconButton && widget.icon == icon,
);

void main() {
  test('Рамка следует закруглениям карты при полном и частичном обзоре', () {
    for (final height in [168.0, 60.0]) {
      final frame = Rect.fromLTWH(0, 0, 168, height);
      final path = MinimapFramePainter(168, frame, false).outline();
      expect(path.computeMetrics().single.isClosed, isTrue);
      expect(path.contains(const Offset(4, 4)), isFalse);
      expect(path.contains(const Offset(12, 12)), isTrue);
      expect(path.contains(Offset(84, height - 4)), isTrue);
      expect(path.getBounds().left, closeTo(2.5, .01));
      expect(
        path.getBounds().bottom,
        closeTo(height == 168 ? 165.5 : 59.25, .01),
      );
    }
  });

  test('Маленькая рамка внутри миникарты сохраняет положение камеры', () {
    const frame = Rect.fromLTWH(32, 54, 41, 18);
    final path = const MinimapFramePainter(168, frame, true).outline();
    expect(path.getBounds(), frame.deflate(.75));
    expect(path.computeMetrics().single.isClosed, isTrue);
    expect(
      const MinimapFramePainter(
        168,
        Rect.zero,
        true,
      ).outline().computeMetrics(),
      isEmpty,
    );
  });

  testWidgets('Шейдер преломления доступен из комплекта приложения', (
    tester,
  ) async {
    final program = await tester.runAsync(
      () => FragmentProgram.fromAsset('shaders/minimap_glass.frag'),
    );
    expect(program, isNotNull);
    program!.fragmentShader().dispose();
  });

  testWidgets('Размытие ограничено мини-картой и остаётся под узлами', (
    tester,
  ) async {
    await _openTree(tester);
    final glass = find.byKey(const Key('tree-minimap-glass'));
    expect(tester.widget<BackdropFilter>(glass).enabled, isTrue);
    expect(tester.getRect(glass), tester.getRect(_map));
    expect(
      find.ancestor(of: glass, matching: find.byType(ClipRRect)),
      findsWidgets,
    );
    expect(find.descendant(of: glass, matching: _frame), findsOneWidget);
  });
  testWidgets(
    'Щелчок по мини-карте центрирует камеру и сохраняет выбранный узел',
    (tester) async {
      final model = await _openTree(tester);
      final search = find.byKey(const Key('tree-search'));
      await tester.enterText(search, '1');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(_selection(tester), 1);

      final before = _camera(tester).value.getMaxScaleOnAxis();
      final center = tester.getCenter(_map);
      await tester.tapAt(center);
      await tester.pumpAndSettle();
      _expectCameraAt(tester, center);

      final frame = _expectSynchronizedFrame(tester);
      final inside = frame.center + Offset(frame.width / 4, 0);
      await tester.tapAt(inside);
      await tester.pumpAndSettle();
      _expectCameraAt(tester, inside);
      expect(_camera(tester).value.getMaxScaleOnAxis(), before);
      expect(_selection(tester), 1);
      expect(model.state.report, same(fixture));
    },
  );

  testWidgets('Щелчок по мини-карте останавливает инерцию основного дерева', (
    tester,
  ) async {
    await _openTree(tester);
    final map = tester.getRect(_map);
    await tester.tapAt(map.center);
    await tester.pumpAndSettle();
    final viewportCenter = _viewport(tester).center;
    final canvasBox = tester.renderObject<RenderBox>(_canvas);
    final camera = _camera(tester);
    await tester.flingFrom(
      canvasBox.localToGlobal(viewportCenter),
      const Offset(150, 0),
      1800,
    );
    await tester.pump();
    final released = camera.toScene(viewportCenter);
    await tester.pump(const Duration(milliseconds: 32));
    expect(
      (camera.toScene(viewportCenter) - released).distance,
      greaterThan(1),
    );

    final destination = map.center + Offset(map.width / 4, map.height / 5);
    await tester.tapAt(destination);
    _expectCameraAt(tester, destination);
    await tester.pumpAndSettle();
    _expectCameraAt(tester, destination);
    _expectSynchronizedFrame(tester);
  });

  testWidgets('Рамка движется вместе с указателем и сохраняет точку захвата', (
    tester,
  ) async {
    await _openTree(tester);
    final map = tester.getRect(_map);
    await tester.tapAt(map.center);
    await tester.pumpAndSettle();

    final frame = _expectSynchronizedFrame(tester);
    final start = frame.center + Offset(frame.width / 4, frame.height / 4);
    final shift = Offset(map.width / 5, -map.height / 7);
    final mouse = await tester.startGesture(
      start,
      kind: PointerDeviceKind.mouse,
    );
    await mouse.moveTo(start + shift);
    await tester.pump();
    expect(
      _expectSynchronizedFrame(tester).center,
      offsetMoreOrLessEquals(frame.center + shift, epsilon: .01),
    );
    await mouse.up();
    await tester.pumpAndSettle();
    _expectCameraAt(tester, frame.center + shift);

    final outside = map.center - Offset(map.width / 4, map.height / 4);
    final end = outside + Offset(map.width / 7, map.height / 5);
    final touch = await tester.startGesture(outside);
    await touch.moveTo(end);
    await tester.pump();
    _expectCameraAt(tester, end);
    await touch.up();
    await tester.pumpAndSettle();
    expect(_selection(tester), isNull);
  });

  testWidgets('Рамка следует за перемещением и масштабом основного дерева', (
    tester,
  ) async {
    await _openTree(tester);
    _expectSynchronizedFrame(tester);
    await tester.tapAt(tester.getCenter(_map));
    await tester.pumpAndSettle();
    final before = _expectSynchronizedFrame(tester);
    final canvasBox = tester.renderObject<RenderBox>(_canvas);
    final center = canvasBox.localToGlobal(_viewport(tester).center);
    await tester.dragFrom(center, const Offset(90, 40));
    await tester.pumpAndSettle();
    final moved = _expectSynchronizedFrame(tester);
    expect(moved.center.dx, lessThan(before.center.dx));

    await tester.tap(_treeButton('plus'));
    await tester.pumpAndSettle();
    final zoomed = _expectSynchronizedFrame(tester);
    expect(zoomed.width, lessThan(moved.width));
    expect(zoomed.height, lessThan(moved.height));
    expect(_selection(tester), isNull);
  });

  testWidgets(
    'Карта сохраняет масштаб обзора, а кнопки изменяют его относительно текущего',
    (tester) async {
      await _openTree(tester);
      final camera = _camera(tester);
      await tester.tap(_treeButton('fit'));
      await tester.pumpAndSettle();
      final fitted = camera.value.entry(0, 0);
      expect(fitted, lessThan(1));
      final map = tester.getRect(_map);
      final point = map.center - Offset(map.width / 8, 0);
      await tester.tapAt(point);
      await tester.pumpAndSettle();
      expect(camera.value.entry(0, 0), closeTo(fitted, .00001));
      _expectCameraAt(tester, point);
      await tester.tap(_treeButton('plus'));
      await tester.pumpAndSettle();
      expect(camera.value.entry(0, 0), closeTo(fitted * 1.25, .00001));
      await tester.tap(_treeButton('minus'));
      await tester.pumpAndSettle();
      expect(camera.value.entry(0, 0), closeTo(fitted, .00001));
      _expectSynchronizedFrame(tester);
    },
  );

  testWidgets(
    'Мини-карта доступна с клавиатуры и через команды экранного диктора',
    (tester) async {
      await _openTree(tester);
      await tester.tapAt(tester.getCenter(_map));
      await tester.pumpAndSettle();
      final frame = _expectSynchronizedFrame(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      _expectCameraAt(tester, frame.center + Offset(frame.width / 2, 0));
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      _expectCameraAt(tester, frame.center);

      final label = translateUi(
        tester.element(_map),
        'Мини-карта дерева пассивных умений',
      );
      final accessibleMap = find.semantics.byLabel(label);
      expect(accessibleMap, findsOne);
      tester.semantics.performAction(accessibleMap, SemanticsAction.scrollDown);
      await tester.pumpAndSettle();
      _expectCameraAt(tester, frame.center + Offset(0, frame.height / 2));
      tester.semantics.performAction(accessibleMap, SemanticsAction.scrollUp);
      await tester.pumpAndSettle();
      _expectCameraAt(tester, frame.center);
      expect(_selection(tester), isNull);
    },
  );

  testWidgets(
    'В отдельном дереве карта остаётся в границах холста и скрывается при нехватке места',
    (tester) async {
      final model = _model();
      Future<void> resize(double height) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: Spark.theme(),
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 600,
                  height: height,
                  child: TreeView(model: model, tree: tree),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await resize(450);
      final canvas = tester.getRect(_canvas);
      final map = tester.getRect(_map);
      expect(canvas.intersect(map), map);
      expect(map.center.dx, greaterThan(canvas.center.dx));
      expect(map.center.dy, greaterThan(canvas.center.dy));
      await tester.tapAt(map.center);
      await tester.pumpAndSettle();
      final focus = _camera(tester)
          .toScene(tester.getSize(_canvas).center(Offset.zero));
      expect(
        focus,
        offsetMoreOrLessEquals(
          _sceneAtMapPoint(tester, map.center),
          epsilon: .01,
        ),
      );
      await resize(150);
      expect(_map, findsNothing);
      expect(_canvas, findsOneWidget);
    },
  );
}
