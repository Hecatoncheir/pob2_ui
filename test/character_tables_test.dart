import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pob2_ui/data/workbench_client.dart';
import 'package:pob2_ui/domain/build_report.dart';
import 'package:pob2_ui/ui/character_tables.dart';
import 'package:pob2_ui/ui/modifier_sources.dart';

void main() {
  testWidgets(
    'Показатели защиты, перерасход и источник умещаются в узкой панели',
    (tester) async {
      final report = BuildReport.fromJson({
        'source': 'ggg-native',
        'modifiers': [
          {
            'source': 'party.aura.1',
            'kind': 'BASE',
            'stat': 'LifeBonus',
            'value': 40,
          },
        ],
        'issues': [
          {'path': 'tree.46325', 'message': 'Узел отсоединён'},
        ],
      });
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 240,
              child: ListView(
                children: [
                  DefenceTable.fromPlan({
                    'defenceBase': {'Armour': 101, 'Evasion': 7},
                    'totals': {'armour': 121, 'evasion': 8},
                  }),
                  PointTable.fromPlan({
                    'used': [21, 0, 0, 2],
                    'limits': [16, 0, 0, 4],
                    'remaining': [0, 0, 0, 2],
                    'excess': [5, 0, 0, 0],
                  }),
                  ModifierSources(report),
                ],
              ),
            ),
          ),
        ),
      );
      for (final text in [
        'Броня',
        '101',
        '121',
        'Уклонение',
        'Набор I',
        'Набор II',
        'Восхождение',
        'Сверх',
        '5',
      ]) {
        expect(find.text(text), findsOneWidget);
      }
      await tester.tap(find.text('Источники показателей'));
      await tester.pumpAndSettle();
      expect(find.text('Союзники · 1'), findsOneWidget);
      await tester.tap(find.text('Предупреждения и пропуски'));
      await tester.pumpAndSettle();
      expect(find.text('Узел отсоединён'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  final executable = Platform.environment['POB2_NATIVE_TEST_EXECUTABLE'];
  test(
    'Мастерская передаёт награды, защиту и ограничения слота через gRPC',
    () async {
      final client = WorkbenchClient(executable);
      addTearDown(client.close);
      await client.connect(const {});
      await client.call('pob_create_build', {'classId': 6, 'level': 22});
      final report = parseBuildReport(
        await client.call('pob_set_config', {
          'values': {
            'weaponPassives': 12,
            'questPassives': 2,
            'ascendancyTrials': 3,
          },
        }),
      );
      expect(report.stats['CommonPointsLimit'], 35);
      expect(report.stats['Weapon2PointsLimit'], 12);
      expect(report.stats['AscendancyPointsLimit'], 6);
      expect(report.stats['EvasionBase'], 7);
      expect(report.stats['Evasion'], 7);
      final before = await client.exportBuildXml();
      await expectLater(
        client.call('pob_equip_item', {
          'slot': 'Helmet',
          'raw': 'Item Class: Rings\nRarity: Magic\nIron Ring of the Bear\n--------\n+21 to Strength',
        }),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'слот',
            contains('Helmet'),
          ),
        ),
      );
      expect(await client.exportBuildXml(), before);
    },
    skip: executable == null ? 'Укажите POB2_NATIVE_TEST_EXECUTABLE' : false,
  );
}
