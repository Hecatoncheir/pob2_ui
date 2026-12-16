import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pob2_ui/domain/build_charts.dart';
import 'package:pob2_ui/domain/build_report.dart';
import 'package:pob2_ui/domain/item_comparison.dart';
import 'package:pob2_ui/domain/tree_progression.dart';
import 'package:pob2_ui/ui/build_charts.dart';
import 'package:pob2_ui/ui/core/spark_theme.dart';
import 'package:pob2_ui/ui/library_chart.dart';
import 'package:pob2_ui/ui/progression_charts.dart';
import 'package:pob2_ui/ui/progression_timeline_reports.dart';

BuildReport _report(num? dps, {int group = 1, num? share, num? other}) =>
    BuildReport.fromJson({
      'source': 'ggg-native',
      'stats': <String, dynamic>{
        'FullDPS': ?dps,
        'Group${group}DPS': ?share,
        'Group9DPS': ?other,
        'Group1ImpactDPS': 999,
        'EffectiveHitPool': 500,
        'EvadeChance': 40,
        'FireResist': 78,
        'FireResistMax': 78,
        'FireResistUncapped': 97,
        'ColdResist': -32,
        'ColdResistMax': 75,
        'ColdResistUncapped': -32,
        'PhysicalAverage': 30,
        'ColdAverage': 70,
      },
      'groups': [
        for (final id in [group, 9])
          {
            'id': id,
            'label': 'Вариант $id',
            'gems': [
              {'id': 'gem', 'name': 'Ловушка', 'support': false},
            ],
          },
      ],
    });

void main() {
  test(
    'Доля определяется по камню, повторные источники не добавляются к DPS',
    () {
      final a = BuildCharts(_report(100, share: 70, other: 15));
      final b = BuildCharts(_report(200, group: 7, share: 200));
      expect(a.skills.first.id, b.skills.first.id);
      expect(a.skills.first.fraction, .85);
      expect(a.skills.last.damage, 15);
      expect(a.hit.last.fraction, .7);
      expect(a.resistances.first.margin, 19);
      expect(a.resistances[1].margin, -107);
      expect(a.resistances.last.margin, isNull);
      expect(BuildCharts(_report(5, share: 10)).skills, isEmpty);
      expect(BuildCharts(_report(null, share: 10)).skills, isEmpty);
    },
  );

  test('Логарифмическая шкала различает ноль, пропуск и дробный урон', () {
    final levels = [5, 15, 20, 90];
    final reports = [
      for (final dps in [0, null, .3, 90000]) BuildCharts(_report(dps)),
    ];
    final series = PlanSeries(levels, reports, PlanMetric.dps);
    expect(series.logarithmic, isTrue);
    expect(series.y(0), 0);
    expect(series.y(.3), greaterThan(0));
    expect(series.y(90000), lessThanOrEqualTo(1));
    expect(series.values[1], isNull);
    expect(series.x(1), closeTo(10 / 85, .0001));
    expect(PlanSeries([5, 90, 90, 90], reports, PlanMetric.health).labels, [
      1,
      2,
      3,
      4,
    ]);
    expect(PlanMetric.evade.change(45, 37), '+8 п. п.');
    expect(PlanMetric.dps.change(50, 0), '+50');
    expect(PlanMetric.dps.change(null, 10), isEmpty);
  });

  test('Примерка не извлекает значения из форматированных подписей', () {
    final row = ItemComparisonRow.fromJson({
      'id': 'Life',
      'label': 'Здоровье',
      'beforeText': '1 200',
      'afterText': '900',
      'beforeValue': 1200,
      'afterValue': 900,
    });
    expect(row.relativeChange, -.25);
    expect(
      const ItemComparisonRow(
        id: 'Life',
        label: '',
        beforeValue: 0,
        afterValue: 50,
      ).relativeChange,
      isNull,
    );
  });

  testWidgets('План повторно использует отчёты, выбранный этап и стрелки', (
    tester,
  ) async {
    final steps = [
      TreeProgressionStep(5, [], title: 'Старт'),
      TreeProgressionStep(10, [], title: 'Продолжение'),
    ];
    final source = _report(10);
    final reports = [_report(10, share: 10), _report(10000, share: 10000)];
    var loads = 0;
    Widget host() => MaterialApp(
      theme: Spark.theme(brightness: Brightness.dark),
      home: Scaffold(
        body: ProgressionTimelineReports(
          title: 'Моя сборка',
          selected: 1,
          steps: steps,
          source: source,
          enabled: true,
          load: (_) async {
            loads++;
            return (current: source, stages: reports);
          },
          builder: (_, button) => button ?? const SizedBox.shrink(),
        ),
      ),
    );
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Графики'));
    await tester.pumpAndSettle();
    expect(find.text('Продолжение'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('stage-point-0')));
    await tester.pumpAndSettle();
    expect(find.text('Старт'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(find.text('Продолжение'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('chart-EvadeChance')));
    await tester.pumpAndSettle();
    expect(find.textContaining('лог. шкале'), findsNothing);
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();
    expect(loads, 1);
  });

  testWidgets('Неполный ответ не оставляет график от старого плана', (
    tester,
  ) async {
    final source = _report(null);
    final steps = [TreeProgressionStep(5, []), TreeProgressionStep(10, [])];
    var calls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProgressionTimelineReports(
            title: 'План',
            steps: steps,
            source: source,
            enabled: true,
            load: (_) async => (
              current: source,
              stages: ++calls == 1 ? [source] : [source, source],
            ),
            builder: (_, button) => button ?? const SizedBox.shrink(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Повторить расчёт этапов'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Графики'));
    await tester.pumpAndSettle();
    expect(find.text('Нет данных по этому показателю'), findsOneWidget);
    expect(calls, 2);
  });

  testWidgets('Узкое окно, совпадающие уровни, отрицательное сопротивление', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(336, 670));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final reports = [
      BuildCharts(_report(10, share: 10)),
      BuildCharts(_report(0)),
    ];
    await tester.pumpWidget(
      MaterialApp(
        theme: Spark.theme(),
        home: Scaffold(
          body: ProgressionCharts(
            title: 'Название очень длинной сборки из нескольких слов',
            steps: [TreeProgressionStep(90, []), TreeProgressionStep(90, [])],
            reports: reports,
            initial: 1,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Этап'), findsOneWidget);
    expect(find.text('-32 %'), findsOneWidget);
    expect(find.text('Урон за ротацию равен нулю'), findsOneWidget);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            children: [ChartBreakdown(reports.first, detailed: true)],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Физический'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Библиотека различает нулевой DPS и отсутствие показателя', (
    tester,
  ) async {
    final rows = <LibraryPoint>[
      (name: 'Первая', dps: null, health: 900, note: 'Неполный расчёт'),
      (name: 'Вторая', dps: 0, health: 400, note: null),
      (name: 'Третья', dps: 500, health: 700, note: null),
    ];
    var selected = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            children: [LibraryScatter(rows, selected, (i) => selected = i)],
          ),
        ),
      ),
    );
    expect(find.text('1'), findsOneWidget);
    expect(find.text('2'), findsNWidgets(2));
    await tester.tap(find.text('3').first);
    expect(selected, 2);
  });
}
