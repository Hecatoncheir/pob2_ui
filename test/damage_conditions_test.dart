import 'package:flutter_test/flutter_test.dart';
import 'package:pob2_ui/domain/condition_definition.dart';
import 'package:pob2_ui/domain/build_report.dart';

void main() {
  test('В сводке нет свойств неактивного оружия и запасных предметов', () {
    final report = BuildReport.fromJson({
      'source': 'ggg-native',
      'items': [
        for (final active in [true, false])
          {
            'active': active,
            'name': active ? 'Ловушка' : 'Жезл',
            'unsupported': [
              {'line': 'Эффект', 'source': 'line.2'},
            ],
          },
      ],
    });
    expect(report.warnings, ['Ловушка: Эффект']);
  });

  test('Для DPS различаем шанс 0%, уязвимость и неверные условия', () {
    Object read(String id, String text, {String type = 'float'}) =>
        ConditionDefinition(id: id, name: id, type: type).parse(text, null);
    expect(read('enemyArmourBreakRemaining', '0,01'), 0.01);
    expect(read('enemyArmourBreakRemaining', '120'), 120);
    expect(statLabel('FirstArmourBreakSeconds'), 'До полного разрушения, с');
    expect(read('enemyArmour', '0'), 0);
    expect(read('enemyArmourBreak', '1,5'), 1.5);
    expect(
      statLabel('FullPhysicalBonusDPS'),
      'Дополнительный DPS от разрушения брони',
    );
    expect(read('minionLifetime', '0,1'), 0.1);
    expect(read('wallBreakDelay', '0,25'), 0.25);
    expect(read('meleeHitsPerSecond', '0'), 0);
    expect(read('arcticInitialStages', '5', type: 'integer'), 5);
    expect(statLabel('ManaWaitSeconds'), 'Ожидание восстановления маны, с');
    expect(statLabel('ArcticExplosions'), 'Ответных взрывов ледяной брони');
    expect(read('presenceDistance', '4,5'), 4.5);
    expect(read('trapAilmentsPerKill', '10', type: 'integer'), 10);
    expect(read('enemyLifePct', '12'), 12);
    expect(read('selfWitheredStacks', '0', type: 'integer'), 0);
    expect(statLabel('DartTriggers'), 'Запусков дротиков');
    expect(statLabel('ImpalesExtracted'), 'Извлечено проколов');
    expect(read('trapSecondaryHits', '0', type: 'integer'), 0);
    expect(read('trapRearms', '1,5'), 1.5);
    expect(statLabel('FrozenExplosions'), 'Взрывов по замороженной цели');
    expect(read('initialMana', '0'), 0);
    expect(read('lifeLeechPct', '0,5'), 0.5);
    expect(read('frenzyChargeRate', '1,5'), 1.5);
    expect(read('powerCharges', '0', type: 'integer'), 0);
    expect(read('triggerEnergyRate', '0'), 0);
    expect(read('rotationSeconds', '2,5'), 2.5);
    expect(read('minionCount', '3', type: 'integer'), 3);
    expect(statLabel('RotationManaSpent'), 'Потрачено маны');
    expect(statLabel('MinionLevel'), 'Уровень приспешников');
    expect(statLabel('TriggeredCasts'), 'Автоматически сотворено чар');
    expect(read('poisonChance', '0'), 0);
    expect(read('enemyLightningResist', '-10,5'), -10.5);
    expect(read('hitsPerUse', '1,25'), 1.25);
    expect(read('witheredStacks', '10', type: 'integer'), 10);
    for (final (id, value) in [
      ('enemyArmourBreakRemaining', '0'),
      ('enemyArmourBreakRemaining', '120,1'),
      ('enemyArmour', '-1'),
      ('enemyArmourBreak', '1000000001'),
      ('minionLifetime', '0'),
      ('wallSegments', '0'),
      ('wallBreakDelay', '-1'),
      ('spikeDetonateEvery', '101'),
      ('nearbyEnemies', '101'),
      ('presenceDistance', '-0,1'),
      ('trapAilmentsPerKill', '11'),
      ('enemyLifePct', '101'),
      ('enemyBaseCrit', '101'),
      ('electrocuteConsumeRate', '101'),
      ('incomingDot', '-1'),
      ('enemyAilmentThreshold', '0'),
      ('shockChance', '101'),
      ('channelUptime', '101'),
      ('empoweredZombies', '11'),
      ('rotationSeconds', '121'),
      ('powerCharges', '-1'),
      ('enduranceSpendRate', '101'),
      ('enemyLeechResistance', '-1'),
      ('manaLeechPct', '101'),
      ('freezeThreshold', '0'),
      ('trapSecondaryHits', '101'),
      ('trapRearms', '-1'),
      ('minionCount', '0'),
      ('initialLife', '0'),
      ('blockRate', '-1'),
      ('witheredStacks', '11'),
      ('enemyColdResist', '-101'),
      ('hitsPerUse', '0'),
    ]) {
      expect(() => read(id, value), throwsFormatException);
    }
    expect(statLabel('FullDPS'), 'DPS ротации');
    expect(statLabel('TotalDPS'), 'DPS основного умения');
    expect(statLabel('BleedDPS'), 'Кровотечение, урон/с');
  });
}
