import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pob2_ui/domain/build_report.dart';
import 'package:pob2_ui/domain/condition_definition.dart';
import 'package:pob2_ui/domain/encounter_settings.dart';
import 'package:pob2_ui/ui/calculation_diagnostics.dart';
import 'package:pob2_ui/ui/core/spark_theme.dart';
import 'package:pob2_ui/ui/opponent_picker.dart';
import 'package:pob2_ui/ui/window_frame.dart';

void main() {
  test('Явный ноль сопротивления отличается от шаблона и допущения', () {
    final report = BuildReport.fromJson({
      'source': 'ggg-native',
      'stats': {'EnemyColdResist': 0, 'EnemyLightningResist': 45},
      'opponent': {
        'sources': {
          'enemyColdResist': 'manual',
          'enemyLightningResist': 'template',
          'enemyChaosResist': 'default',
          'enemyLife': 'manualFinal',
        },
      },
    });
    expect(report.targetSource('enemyColdResist'), contains('вручную'));
    expect(report.targetSource('enemyLightningResist'), contains('GGG'));
    expect(report.targetSource('enemyChaosResist'), contains('по умолчанию'));
    expect(report.targetSource('enemyLife'), contains('итог'));
    expect(report.targetSource('enemyFireResist'), isEmpty);
  });

  testWidgets('В отчёте различимы ручные значения и оценки порогов', (
    tester,
  ) async {
    final report = BuildReport.fromJson({
      'source': 'ggg-native',
      'stats': {
        'FullDPS': 70000,
        'EnemyLevel': 82,
        'EstimatedAilmentThreshold': 32956,
      },
      'config': {'electrocutionThreshold': 80000},
      'opponent': {'combatMode': 'opening', 'estimateThresholds': true},
    });
    await tester.pumpWidget(
      MaterialApp(
        theme: Spark.theme(),
        home: Scaffold(body: EncounterSummary(report)),
      ),
    );
    expect(find.textContaining('Начало боя'), findsOneWidget);
    expect(
      find.textContaining('Оценка ≈ ${formatStat(32956)}'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Вручную · ${formatStat(80000)}'),
      findsOneWidget,
    );
    expect(report.modeSelection('thresholdMode'), 'estimate');
    expect(report.modeSelection('combatMode'), 'opening');
  });

  testWidgets('Сводка различает броню в начале и конце ротации', (
    tester,
  ) async {
    final report = BuildReport.fromJson({
      'source': 'ggg-native',
      'stats': {
        'EnemyLevel': 82,
        'EnemyArmour': 500,
        'FinalEnemyArmour': 0,
        'ArmourBreakExpired': 0,
        'FirstArmourBreakSeconds': 3,
        'ArmourBreakUptimePct': 70,
        'SunderedUptimePct': 50,
      },
      'opponent': {'combatMode': 'opening'},
    });
    await tester.pumpWidget(
      MaterialApp(
        theme: Spark.theme(),
        home: Scaffold(body: EncounterSummary(report)),
      ),
    );
    expect(find.textContaining('Броня в начале боя  500'), findsOneWidget);
    expect(find.textContaining('Броня в конце боя  0'), findsOneWidget);
    expect(find.textContaining('До полного разрушения, с  3'), findsOneWidget);
    expect(find.text('Броня расколота'), findsOneWidget);
    final bars = tester.widgetList<LinearProgressIndicator>(
      find.byType(LinearProgressIndicator),
    );
    expect(bars.map((bar) => bar.value), [0.7, 0.5]);
    expect(find.textContaining('Заданная броня цели'), findsNothing);
    expect(find.textContaining('Истечений эффекта разрушения'), findsNothing);
    expect(find.textContaining('Оставшаяся броня цели'), findsNothing);
    expect(report.armourLabel, contains('после попаданий'));
  });

  testWidgets('В сводке видны остаток брони и ручное снижение даже при нуле', (
    tester,
  ) async {
    final report = BuildReport.fromJson({
      'source': 'ggg-native',
      'stats': {
        'EnemyLevel': 82,
        'EnemyBaseArmour': 5375,
        'EnemyArmour': 250,
        'EnemyArmourLost': 750,
        'EnemyPhysicalReduction': 0,
      },
      'config': {
        'enemyArmour': 1000,
        'enemyArmourBreak': 750,
        'enemyPhysicalReduction': 0,
      },
    });
    await tester.pumpWidget(
      MaterialApp(
        theme: Spark.theme(),
        home: Scaffold(body: EncounterSummary(report)),
      ),
    );
    expect(find.textContaining('Заданная броня цели'), findsOneWidget);
    expect(find.textContaining('Базовая броня'), findsNothing);
    expect(find.textContaining('Оставшаяся броня цели  250'), findsOneWidget);
    expect(find.textContaining('Разрушено брони цели  750'), findsOneWidget);
    expect(
      find.textContaining('Броня не применяется повторно'),
      findsOneWidget,
    );
  });

  test('Режим определяет, какие условия редактируются', () {
    for (final mode in ['opening', 'manual', 'combat']) {
      final report = BuildReport.fromJson({
        'source': 'ggg-native',
        'config': {'combatMode': mode},
        'opponent': {'combatMode': mode, 'estimateThresholds': false},
      });
      expect(report.modeSelection('thresholdMode'), 'manual');
      expect(
        report.inactiveCondition('initialShield') == null,
        mode == 'combat',
      );
      expect(
        report.inactiveCondition('hasEnergyShield') == null,
        mode == 'manual',
      );
      expect(
        report.inactiveCondition('hitRecently') == null,
        mode != 'opening',
      );
    }
  });

  testWidgets('Рамка получает цвет фона после смены темы', (tester) async {
    const channel = MethodChannel('pob2_ui/window');
    final calls = <int>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (message) async {
      expect(message.method, 'setFrame');
      calls.add(message.arguments as int);
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    for (final theme in [Brightness.light, Brightness.dark, Brightness.light]) {
      await tester.pumpWidget(
        Theme(
          data: Spark.theme(brightness: theme),
          child: const WindowFrame(child: SizedBox()),
        ),
      );
      await tester.pump();
    }
    expect(calls, [0xf2efe5, 0x1282828, 0xf2efe5]);
  });
  testWidgets('Поиск по русскому имени выбирает конкретную форму босса', (
    tester,
  ) async {
    Object? id;
    await tester.pumpWidget(
      MaterialApp(
        theme: Spark.theme(),
        home: Scaffold(
          body: OpponentPicker(
            choices: const [
              {'label': 'Обычный', 'value': 'normal', 'kind': 'normal'},
              {
                'label': 'Ксешт · Вершинный босс',
                'name': 'Xesht',
                'kind': 'pinnacle',
                'value': 'Metadata/Monsters/Test',
              },
            ],
            value: 'normal',
            onSelect: (value) => id = value,
          ),
        ),
      ),
    );
    await tester.tap(find.text('Вершинные'));
    await tester.pumpAndSettle();
    expect(find.text('Обычный'), findsNothing);
    await tester.enterText(find.byKey(const Key('opponent-query')), 'ксеШт');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ксешт · Вершинный босс'));
    expect(id, 'Metadata/Monsters/Test');
  });
  testWidgets('Пояснения и оценки не увеличивают число предупреждений', (
    tester,
  ) async {
    final report = BuildReport.fromJson({
      'source': 'ggg-native',
      'issues': [
        {
          'code': 'missing',
          'path': 'config.fullEnergyShield',
          'message': 'Полный щит',
        },
        {'code': 'estimate', 'path': 'hit', 'message': 'Имеется оценка'},
        {'code': 'info', 'path': 'rotation', 'message': 'Есть ротация'},
      ],
      'warnings': ['Полный щит'],
    });
    expect(report.missingConditions, {'fullEnergyShield'});
    expect(report.warnings, ['Полный щит']);
    await tester.pumpWidget(
      MaterialApp(
        theme: Spark.theme(),
        home: Scaffold(body: CalculationDiagnostics(report)),
      ),
    );
    expect(find.text('Полный щит'), findsOneWidget);
    expect(find.text('Имеется оценка'), findsOneWidget);
    expect(find.text('Пояснения · 1'), findsOneWidget);
  });
  test('Отсутствующее условие отличается от выключенного', () {
    final field = ConditionDefinition(
      id: 'hitRecently',
      name: 'Удар',
      type: 'check',
    );
    expect(field.selection(null), isNull);
    expect(field.parse('', false), isFalse);
    expect(() => field.parse('', null), throwsFormatException);
  });
}
