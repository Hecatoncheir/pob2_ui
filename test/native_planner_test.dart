import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pob2_ui/data/native_calculator.dart';
import 'package:pob2_ui/main.dart' show useNativePlanner;
import 'package:pob2_ui/domain/native_plan.dart';
import 'package:pob2_ui/ui/native_plan_cubit.dart';
import 'package:pob2_ui/ui/native_planner.dart';

class _Calculator implements NativeCalculator {
  final inputs = <PlanJson>[];
  @override
  Future<PlanJson> calculate(PlanJson plan, String search) async {
    inputs.add(plan);
    if (plan['class'] == 'Unknown')
      throw const FormatException('Неизвестный класс');
    return {
      'tree': '1.0.0',
      'classes': ['Warrior', 'Witch'],
      'start': 47175,
      'points': plan.targets.length,
      'totals': {'strength': 25, 'armour': 140},
      'matches': [
        {'name': 'Attribute', 'position': 13397, 'cost': 1},
      ],
      if (plan.containsKey('hit'))
        'hit': {'dps': 222.75, 'average': 178.2, 'rate': 1.25},
      if (plan.targets.contains(13397))
        'nodes': [
          {
            'position': 13397,
            'name': 'Attribute',
            'stats': {'choice': 5},
          },
        ],
    };
  }
}

class _Delayed implements NativeCalculator {
  final pending = Completer<PlanJson>();
  @override
  Future<PlanJson> calculate(PlanJson plan, String search) {
    if (plan['class'] == 'Warrior') return pending.future;
    return Future.value({'class': plan['class']});
  }
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pumpAndSettle();
}

void main() {
  test('По умолчанию открывается мастерская, планировщик запускается явно', () {
    expect(useNativePlanner(const []), isFalse);
    expect(useNativePlanner(const ['--offline']), isFalse);
    expect(useNativePlanner(const ['--planner']), isTrue);
    expect(useNativePlanner(const ['--mcp-editor']), isFalse);
    expect(useNativePlanner(const [], installerCheck: true), isFalse);
    expect(
      useNativePlanner(const ['--planner'], installerCheck: true),
      isFalse,
    );
  });

  testWidgets('Добавление цели, выбор характеристики и новый план', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1240, 880));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final calculator = _Calculator();
    await tester.pumpWidget(
      MaterialApp(home: NativePlanner(engine: calculator)),
    );
    await tester.pumpAndSettle();
    expect(find.text('222,75'), findsOneWidget);
    await tester.tap(find.text('Attribute'));
    await _settle(tester);
    expect(calculator.inputs.last.targets, [5710, 1913, 13397]);
    await tester.tap(find.byKey(const ValueKey('attribute-13397')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ловкость').last);
    await _settle(tester);
    expect(calculator.inputs.last['choices'], {'13397': 'dexterity'});
    await tester.tap(find.byTooltip('Новый план'));
    await tester.pumpAndSettle();
    expect(calculator.inputs.last.targets, isEmpty);
    expect(find.text('222,75'), findsNothing);
  });

  testWidgets('Узкое окно и ввод десятичной запятой', (tester) async {
    await tester.binding.setSurfaceSize(const Size(590, 780));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final calculator = _Calculator();
    await tester.pumpWidget(
      MaterialApp(home: NativePlanner(engine: calculator)),
    );
    await tester.pumpAndSettle();
    final field = find.byKey(const ValueKey('hit.seconds'));
    await tester.ensureVisible(field);
    await tester.enterText(field, '1,25');
    await _settle(tester);
    expect(calculator.inputs.last.fields('hit')['seconds'], 1.25);
    expect(tester.takeException(), isNull);
  });

  test('Ошибочный импорт не заменяет открытый документ', () async {
    final model = NativePlanCubit(_Calculator());
    addTearDown(model.close);
    await model.calculate(examplePlan);
    await model.calculate(const {'class': 'Unknown'}, replace: true);
    expect(model.state.plan, examplePlan);
    expect(model.state.error, isNotNull);
  });

  test('Поздний ответ не заменяет новый результат', () async {
    final delayed = _Delayed();
    final model = NativePlanCubit(delayed);
    addTearDown(model.close);
    final old = model.calculate(examplePlan);
    await model.calculate({...examplePlan, 'class': 'Witch'});
    delayed.pending.complete({'class': 'Warrior'});
    await old;
    expect(model.state.report['class'], 'Witch');
  });

  final executable = Platform.environment['POB2_NATIVE_TEST_EXECUTABLE'];
  test('Расчёт в локальном Go-процессе, включая частичный ответ', () async {
    final engine = NativeEngine(executable: executable);
    final result = await engine.calculate(examplePlan, '');
    expect(result['points'], 7);
    expect(result.fields('hit')['dps'], closeTo(222.75, 1e-8));
    final partial = await engine.calculate({
      ...examplePlan,
      'targets': [13397],
    }, 'Brutal');
    expect(partial['status'], 'partial');
    expect(partial.rows('matches').first['position'], 5710);
    expect(partial.strings('issues'), isNotEmpty);
  }, skip: executable == null ? 'Укажите POB2_NATIVE_TEST_EXECUTABLE' : false);
}
