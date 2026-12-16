import 'dart:ui' show PointerDeviceKind;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pob2_ui/domain/build_report.dart';
import 'package:pob2_ui/domain/combat_timeline.dart';
import 'package:pob2_ui/ui/combat_log.dart';
import 'package:pob2_ui/ui/core/spark_theme.dart';

const _log = <String, dynamic>{
  'seconds': 2.5,
  'damage': [8, 4, 0],
  'events': [
    {
      'at': 0,
      'kind': 'use',
      'mana': 150,
      'life': 250,
      'shield': 10,
      'charges': [0, 0, 0],
    },
    {
      'at': 1,
      'kind': 'trap',
      'mana': 120,
      'life': 250,
      'shield': 0,
      'charges': [0, 1, 0],
    },
    {
      'at': 1,
      'kind': 'trigger',
      'mana': 100,
      'life': 250,
      'shield': 0,
      'charges': [0, 1, 0],
    },
    {
      'at': 1.1,
      'kind': 'hit',
      'mana': 110,
      'life': 200,
      'shield': 0,
      'charges': [0, 0, 0],
    },
  ],
  'effects': [
    {'kind': 'freeze', 'start': .5, 'end': 1.5, 'chance': 1},
    {'kind': 'ignite', 'start': 1.1, 'end': 2.5, 'chance': .25},
    {'kind': 'shock', 'start': 1, 'end': 1, 'chance': 1},
  ],
};

Widget _host(JsonMap log) => MaterialApp(
  theme: Spark.theme(),
  home: Scaffold(
    body: ListView(
      children: [
        CombatLog(
          BuildReport.fromJson({'source': 'ggg-native', 'combatLog': log}),
        ),
      ],
    ),
  ),
);

void main() {
  test('Цвета не подменяют отсутствующие данные и не меняют сумму', () {
    final t = CombatTimeline({
      'damage': [8, 4, 0, 3, 5],
      'damageByType': [
        {'Physical': 5, 'Cold': 3},
        {'Fire': 3, 'Extra': 1},
        null,
        {'Lightning': 4},
      ],
    });
    expect(t.breakdown.first.map((p) => p.fraction), [5 / 8, 3 / 8]);
    expect(t.breakdown[1].last.id, 'Other');
    expect(t.breakdown[1].last.damage, 1);
    expect(t.breakdown[2], isEmpty);
    expect(t.breakdown[3].single.id, 'Other');
    expect(t.breakdown[4].single.id, 'Other');
    expect(t.totalByType.last.damage, 9);
  });

  testWidgets('Пять цветов, доли урона за бой и за выбранную секунду', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 870));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      _host({
        ..._log,
        'damage': [10, 10, 0],
        'damageByType': [
          {'Physical': 1, 'Cold': 3, 'Fire': 2, 'Lightning': 3, 'Chaos': 1},
          {'Fire': 10},
          {},
        ],
      }),
    );
    await tester.tap(find.byType(ExpansionTile));
    await tester.pumpAndSettle();
    expect(find.text('Огонь · 60,0 %'), findsOneWidget);
    final first = find.byKey(const ValueKey('combat-bin-0'));
    final bar = tester.widget<Container>(
      find.descendant(of: first, matching: find.byType(Container)),
    );
    final gradient =
        (bar.decoration! as BoxDecoration).gradient! as LinearGradient;
    expect(gradient.colors.where((c) => c.a == 1).toSet(), hasLength(5));
    expect(gradient.stops![3], closeTo(.3, 1e-8));
    expect(gradient.stops![4], gradient.stops![3]);
    final tooltip = tester.widget<Tooltip>(
      find.ancestor(of: first, matching: find.byType(Tooltip)).first,
    );
    expect(tooltip.message, contains('Молния · 3,00 · 30,0 %'));
    await tester.tap(first);
    await tester.pumpAndSettle();
    expect(find.text('Огонь · 20,0 %'), findsOneWidget);
    expect(find.text('Хаос · 10,0 %'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test(
    'Единая шкала, пограничные действия, расход зарядов и неполная секунда',
    () {
      final t = CombatTimeline(_log);
      expect(t.end(2), 2.5);
      expect(t.bin(1), 0);
      expect(t.counts[0], {'use': 1, 'trap': 1, 'trigger': 1});
      expect(t.at(1)?['mana'], 100);
      expect(t.resources[CombatResource.shield]?.last.value, 0);
      expect(t.resources[CombatResource.frenzy]?.map((p) => p.value), [
        0,
        1,
        1,
        0,
      ]);
      expect(t.resources.containsKey(CombatResource.power), isFalse);
      expect(t.active(CombatCondition.freeze, .5), hasLength(1));
      expect(t.active(CombatCondition.freeze, 1.5), isEmpty);
      expect(t.active(CombatCondition.ignite, 2).single.chance, .25);
      expect(t.effects.containsKey(CombatCondition.shock), isFalse);
    },
  );

  testWidgets(
    'Наведение показывает снимок, увеличение и смена сборки не сохраняют выделение старого боя',
    (tester) async {
      await tester.pumpWidget(_host(_log));
      await tester.tap(find.byType(ExpansionTile));
      await tester.pumpAndSettle();
      expect(find.text('110'), findsOneWidget);
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);
      final first = find.byKey(const ValueKey('combat-bin-0'));
      await mouse.moveTo(tester.getCenter(first) + const Offset(5, 0));
      await tester.pumpAndSettle();
      expect(find.text('150'), findsOneWidget);
      expect(find.text('• Заморозка'), findsOneWidget);
      await tester.tap(find.byTooltip('Увеличить'));
      await tester.pumpAndSettle();
      expect(find.text('×2'), findsOneWidget);
      await tester.tap(first);
      await tester.pumpAndSettle();
      await tester.pumpWidget(
        _host({
          'events': [
            {'at': 0, 'kind': 'use'},
          ],
          'damage': [0],
        }),
      );
      await tester.pumpAndSettle();
      expect(find.text('×1'), findsOneWidget);
      expect(find.textContaining('Пик за интервал'), findsOneWidget);
      expect(find.text('Энергощит'), findsNothing);
    },
  );

  testWidgets('120 секунд на узком экране и отдельный бой из серии', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(340, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      _host({
        ..._log,
        'damage': List.filled(120, 0),
        'seconds': 120,
        'trial': true,
      }),
    );
    await tester.tap(find.byType(ExpansionTile));
    await tester.pumpAndSettle();
    expect(find.textContaining('Один бой из серии'), findsOneWidget);
    expect(find.byKey(const ValueKey('combat-bin-119')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
