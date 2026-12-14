import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pob2_ui/domain/build_report.dart';
import 'package:pob2_ui/domain/condition_definition.dart';
import 'package:pob2_ui/ui/storm_rotation.dart';

void main() {
  test('Источник свойства связывает предупреждение с предметом и строкой', () {
    final report = BuildReport.fromJson({
      'source': 'ggg-native',
      'warnings': ['Свойство жезла', 'Свойство жезла'],
      'issues': [
        {'path': 'item.1.Weapon 1.line.5', 'message': 'Свойство жезла'},
      ],
      'items': [
        {
          'id': 1,
          'name': 'Жезл',
          'unsupported': [
            {'line': 'Первое', 'source': 'line.5'},
            {'line': 'Второе', 'source': 'line.6'},
          ],
        },
        {
          'id': 2,
          'name': 'Амулет',
          'unsupported': [
            {'line': 'Первое', 'source': 'line.5'},
          ],
        },
      ],
    });
    expect(report.warnings, [
      'Свойство жезла',
      'Жезл: Второе',
      'Амулет: Первое',
    ]);
  });
  test('Пределы вероятности попадания Грозы и порога электризации', () {
    final chance = ConditionDefinition(
      id: 'rainCoverage',
      name: '',
      type: 'float',
    );
    final limit = ConditionDefinition(
      id: 'electrocutionThreshold',
      name: '',
      type: 'float',
    );
    expect(chance.parse('0', null), 0);
    expect(() => chance.parse('101', null), throwsFormatException);
    expect(() => limit.parse('0', null), throwsFormatException);
  });
  testWidgets('Вклад групп и автоматических срабатываний виден в расчётах', (
    tester,
  ) async {
    final report = BuildReport.fromJson({
      'source': 'ggg-native',
      'groups': [
        {'id': 2, 'label': 'Сфера бурь'},
        {'id': 4, 'label': 'Стихийная буря'},
      ],
      'stats': {
        'StormTrials': 128,
        'RotationSeconds': 10,
        'FullDPS': 1010,
        'Group2DPS': 500,
        'Group2Uses': 1,
        'Group2Level': 23,
        'Group2Hits': 18,
        'Group4DPS': 450,
        'Group4TriggeredCasts': 2.5,
        'Group4Uses': 2.5,
        'Group4Hits': 42.75,
        'ChoirBoltDPS': 60,
        'ChoirBoltTriggeredCasts': 10,
        'StaticShocksDPS': 0,
      },
    });
    for (final width in [760.0, 320.0]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: SizedBox(width: width, child: StormRotation(report)),
            ),
          ),
        ),
      );
      expect(find.text('Сфера бурь'), findsOneWidget);
      expect(find.text('Стихийная буря · авто'), findsOneWidget);
      expect(find.text('Хор бури · Разряд · авто'), findsOneWidget);
      expect(find.textContaining('порог состояний'), findsOneWidget);
      if (width > 520) expect(find.text('42,75'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
}
