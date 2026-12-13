import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pob2_ui/data/workbench_client.dart';
import 'package:pob2_ui/domain/build_report.dart';
import 'package:pob2_ui/domain/condition_definition.dart';
import 'package:pob2_ui/domain/item_comparison.dart';
import 'package:pob2_ui/ui/resistance_table.dart';

void main() {
  final executable = Platform.environment['POB2_NATIVE_TEST_EXECUTABLE'];
  test('Мастерская получает штраф области и превышение через gRPC', () async {
    final client = WorkbenchClient(executable);
    addTearDown(client.close);
    await client.connect(const {});
    final build = parseBuildReport(
      await client.call('pob_create_build', {'classId': 6, 'level': 22}),
    );
    final area = jsonRows(build.raw['conditionDefinitions'])
        .map(ConditionDefinition.fromJson)
        .singleWhere((entry) => entry.id == 'areaLevel');
    expect(build.stats['AreaLevel'], 1);
    expect(build.stats['FireResistPenalty'], 0);
    await client.call('pob_set_config', {
      'values': {area.id: area.parse('65', null)},
    });
    final result = parseBuildReport(
      await client.call('pob_equip_item', {
        'slot': 'Ring 1',
        'raw': 'Item Class: Rings\nRarity: Normal\nIron Ring\n--------\n+150% to Fire Resistance',
      }),
    );
    expect(result.config['areaLevel'], 65);
    expect(result.stats['FireResist'], 75);
    expect(result.stats['FireResistUncapped'], 90);
    expect(result.stats['FireResistOverCap'], 15);
    expect(result.stats['ColdResist'], -60);
    expect(result.stats['ChaosResist'], 0);
  }, skip: executable == null ? 'Укажите POB2_NATIVE_TEST_EXECUTABLE' : false);

  testWidgets(
    'Сопротивления в узкой панели, отрицательные и пропущенные значения',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 210,
              child: ResistanceTable({
                'AreaLevel': 65,
                'FireResistTotal': 165,
                'FireResistPenalty': -60,
                'FireResistUncapped': 105,
                'FireResistMax': 90,
                'FireResist': 90,
                'FireResistOverCap': 15,
                'ColdResist': -24,
                'ChaosResistPenalty': 0,
              }),
            ),
          ),
        ),
      );
      for (final value in [
        'Уровень области · 65',
        'Огонь',
        'Холод',
        'Молния',
        'Хаос',
        'Сумма',
        'Штраф',
        'Без предела',
        'Предел',
        'Действует',
        'Превышение',
        '165%',
        '-60%',
        '105%',
        '15%',
        '-24%',
        '0%',
      ]) {
        expect(find.text(value), findsOneWidget);
      }
      expect(find.text('90%'), findsNWidgets(2));
      expect(find.text('—'), findsNWidgets(16));
      expect(tester.takeException(), isNull);
    },
  );

  test('Примерка показывает изменение запаса сверх предела', () {
    final row = ItemComparisonRow.fromJson({
      'id': 'FireResistOverCap',
      'label': 'FireResistOverCap',
      'beforeText': '0',
      'afterText': '12',
      'changeText': '+12',
    });
    expect(row.label, 'Огонь · превышение');
    expect(row.before, '0%');
    expect(row.after, '12%');
    expect(row.change, '+12%');
  });

  test('В условиях допустимы только уровни областей из таблицы клиента', () {
    final area = ConditionDefinition(
      id: 'areaLevel',
      name: 'Уровень области',
      type: 'integer',
    );
    for (final text in ['-5', '0', '101', '15.7']) {
      expect(() => area.parse(text, null), throwsFormatException);
    }
    expect(area.parse('1', null), 1);
    expect(area.parse('100', null), 100);
  });
}
