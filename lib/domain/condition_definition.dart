import 'build_report.dart';

class ConditionDefinition {
  ConditionDefinition({
    required this.id,
    required this.name,
    required this.type,
    List<JsonMap> choices = const [],
  }) : choices = List.unmodifiable(_uniqueChoices(choices));
  factory ConditionDefinition.fromJson(JsonMap json) => switch (json) {
    {
      'id': final String id,
      'name': final String name,
      'type': final String type,
    } =>
      ConditionDefinition(
        id: id,
        name: name,
        type: type,
        choices: jsonRows(json['choices']),
      ),
    _ => throw const FormatException('Движок не вернул описание условия'),
  };
  final String id, name, type;
  final List<JsonMap> choices;

  bool get editable => const {
    'check',
    'list',
    'text',
    'count',
    'countAllowZero',
    'integer',
    'float',
  }.contains(type);

  String get label =>
      const {
        'thresholdMode': 'Способ расчёта порогов',
        'enemyIsBoss': 'Тип противника',
        'resistancePenalty': 'Штраф сопротивлений',
        'enemySizePreset': 'Размер противника',
        'enemyLevel': 'Уровень противника',
        'customMods': 'Пользовательские модификаторы',
      }[id] ??
      (name.isEmpty ? id : cleanPoB(name));

  Object? selection(Object? current) {
    if (type == 'check') return current is bool ? current : null;
    return choices.any((choice) => choice['value'] == current) ? current : null;
  }

  Object parse(String text, Object? selection) => switch (type) {
    'text' => text,
    'check' => switch (selection) {
      final bool value => value,
      _ => throw const FormatException('Выберите значение'),
    },
    'list' => _listValue(selection),
    _ => _number(text),
  };

  num _number(String text) {
    if (!editable)
      throw const FormatException('Тип условия пока не поддерживается');
    final value = type == 'float'
        ? double.tryParse(text.trim().replaceAll(',', '.'))
        : int.tryParse(text.trim());
    if (value == null || !value.isFinite) {
      throw FormatException(
        type == 'float' ? 'Введите число' : 'Введите целое число',
      );
    }
    _validateEncounter(value);
    _validateDamage(value);
    return value;
  }

  void _validateDamage(num value) {
    final range = switch (id) {
      'enemyFireResist' ||
      'enemyColdResist' ||
      'enemyLightningResist' ||
      'enemyChaosResist' => (-100, 100),
      'enemyResistanceVariant' => (1, 4),
      'incomingInterval' => (0.1, 120),
      'pickupDelay' => (0, 120),
      'enemyLifeMore' => (-99, 10000),
      'enemyLife' => (1, 1000000000000),
      'enemyIgniteDPS' || 'enemyEnergyShield' => (0, 1000000000000),
      'initialShield' => (0, 1000000000),
      'rotationSeconds' => (1, 120),
      'reloadRollSeconds' => (0, 60),
      'crossbowKills' => (0, 1000),
      'enemyArmourBreakRemaining' => (0.01, 120),
      'enemyArmour' ||
      'enemyArmourBreak' ||
      'initialMana' ||
      'minionBaseHit' => (0, 1000000000),
      'initialLife' => (1, 1000000000),
      'minionCount' || 'minionLevel' => (1, 100),
      'empoweredZombies' => (0, 10),
      'enemyPower' => (0, 1000),
      'triggerEnergyRate' => (0, 1000000),
      'powerCharges' ||
      'frenzyCharges' ||
      'enduranceCharges' ||
      'powerChargeRate' ||
      'frenzyChargeRate' ||
      'enduranceChargeRate' ||
      'enduranceSpendRate' ||
      'lifeLeechPct' ||
      'manaLeechPct' ||
      'enemyLeechResistance' ||
      'freezeRate' ||
      'blockRate' ||
      'channelUptime' ||
      'minionCritChance' ||
      'critChance' ||
      'igniteChance' ||
      'poisonChance' ||
      'bleedChance' ||
      'rainCoverage' ||
      'shockChance' ||
      'enemyPhysicalReduction' => (0, 100),
      'critBonus' => (0, 100000),
      'wallBreakDelay' ||
      'iceCrystalDelay' ||
      'minionTravelSeconds' => (0, 120),
      'minionLifetime' => (0.1, 120),
      'wallSegments' => (1, 100),
      'nearbyEnemies' ||
      'spikeDetonateEvery' ||
      'meleeHitsPerSecond' ||
      'arcticInitialStages' ||
      'contagionSpreads' => (0, 100),
      'presenceDistance' => (0, 1000),
      'incomingDot' => (0, 1000000000000),
      'selfWitheredStacks' || 'trapAilmentsPerKill' => (0, 10),
      'enemyBaseCrit' ||
      'enemyLifePct' ||
      'electrocuteConsumeRate' ||
      'trapKillsPerSecond' ||
      'trapSecondaryHits' => (0, 100),
      'detonateDistance' => (0, 120),
      'trapsOnTarget' => (1, 100),
      'trapDelay' => (0, 120),
      'trapLifetime' => (0.01, 120),
      'trapRearms' => (0, 10),
      'hitsPerUse' => (1, 100),
      'witheredStacks' => (0, 10),
      'electrocutionThreshold' ||
      'freezeThreshold' ||
      'enemyHeavyStunThreshold' ||
      'enemyAilmentThreshold' => (1, 1000000000),
      _ => null,
    };
    if (range != null && (value < range.$1 || value > range.$2)) {
      throw FormatException('Укажите число от ${range.$1} до ${range.$2}');
    }
  }

  void _validateEncounter(num value) {
    if (const {'areaLevel', 'enemyLevel'}.contains(id) &&
        (value < 1 || value > 100)) {
      throw const FormatException('Укажите уровень от 1 до 100');
    }
    if (const {'hitChance', 'evadeChance'}.contains(id) &&
        (value < 0 || value > 100)) {
      throw const FormatException('Укажите вероятность от 0 до 100%');
    }
    if (const {
          'physicalHit',
          'fireHit',
          'coldHit',
          'lightningHit',
          'chaosHit',
          'enemyDistance',
          'enemyAccuracy',
          'enemyEvasion',
        }.contains(id) &&
        (value < 0 || value > 1e9)) {
      throw const FormatException('Укажите число от 0 до миллиарда');
    }
  }

  Object _listValue(Object? value) {
    if (value == null || !choices.any((choice) => choice['value'] == value)) {
      throw const FormatException('Выберите значение из каталога');
    }
    return value;
  }
}

Iterable<JsonMap> _uniqueChoices(List<JsonMap> choices) {
  final values = <Object>{};
  return choices.where((choice) {
    final Object? value = choice['value'] as Object?;
    return value != null && values.add(value);
  });
}
