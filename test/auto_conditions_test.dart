import 'package:flutter_test/flutter_test.dart';
import 'package:pob2_ui/domain/build_report.dart';
import 'package:pob2_ui/domain/encounter_settings.dart';

void main() {
  test('Базовый сценарий и нули видны без записи условий в сборку', () {
    final report = BuildReport.fromJson({
      'source': 'ggg-native',
      'configPlaceholders': {
        'battleScenario': 'basic',
        'enemyDistance': 2,
        'reloadRollSeconds': 0.75,
        'supportChannelSeconds': 0,
        'critWaitSeconds': 0,
        'currentRage': 0,
      },
    });
    expect(report.modeSelection('battleScenario'), 'basic');
    expect(report.baselineLabel('enemyDistance'), 'Авто · 2 м');
    expect(
      report.baselineLabel('reloadRollSeconds'),
      'Авто · ${formatStat(0.75)} с',
    );
    expect(report.baselineLabel('currentRage'), 'Авто · 0');
    expect(report.baselineLabel('critWaitSeconds'), 'Авто · 0 с');
    expect(report.baselineLabel('supportChannelSeconds'), 'Авто · 0 с');
    expect(report.config, isEmpty);
  });

  test('Ручное значение важнее оценки, в том числе нулевое', () {
    final report = BuildReport.fromJson({
      'source': 'ggg-native',
      'config': {'enemyDistance': 0, 'freezeThreshold': 123},
      'configPlaceholders': {'enemyDistance': 2},
      'stats': {
        'EstimatedHeavyStunThreshold': 321,
        'EstimatedFreezeThreshold': 432,
      },
    });
    expect(report.baselineLabel('enemyDistance'), isNull);
    expect(report.thresholdLabel('freezeThreshold'), 'Вручную · 123');
    expect(report.thresholdLabel('enemyHeavyStunThreshold'), 'Оценка ≈ 321');
    expect(report.thresholdLabel('electrocutionThreshold'), isNull);
  });
}
