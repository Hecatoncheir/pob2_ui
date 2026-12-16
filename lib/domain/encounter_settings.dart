import 'build_report.dart';

extension EncounterSettings on BuildReport {
  JsonMap get opponentSources => jsonMap(jsonMap(raw['opponent'])['sources']);

  String targetSource(String key) => switch (opponentSources[key]) {
    'template' => ' · шаблон GGG',
    'manual' => ' · вручную',
    'manualFinal' => ' · итог задан вручную',
    'manualScaled' => ' · с поправками карты',
    'default' => ' · по умолчанию',
    _ => '',
  };

  String? get combatMode => jsonMap(raw['opponent'])['combatMode'] as String?;

  String? get combatLabel => switch (combatMode) {
    'opening' => 'Начало боя',
    'combat' => 'В процессе боя',
    'manual' => 'Ручная настройка',
    _ => null,
  };

  Object? modeSelection(String id) => switch (id) {
    'battleScenario' => configPlaceholders[id],
    'combatMode' => combatMode,
    'thresholdMode' =>
      jsonMap(raw['opponent'])['estimateThresholds'] == false
          ? 'manual'
          : 'estimate',
    _ => null,
  };

  String? inactiveCondition(String id) {
    final mode = config['combatMode'];
    if (mode == 'opening' && id == 'hitRecently')
      return 'В начале боя недавних попаданий нет';
    if ((mode == 'opening' || mode == 'combat') &&
        const {'hasEnergyShield', 'fullEnergyShield'}.contains(id)) {
      return mode == 'opening'
          ? 'В начале боя щит полон, если он есть'
          : 'Определяется по ходу боя';
    }
    if ((mode == 'opening' || mode == 'manual') &&
        const {'initialShield', 'incomingInterval'}.contains(id)) {
      return 'Доступно в режиме «В процессе боя»';
    }
    return null;
  }

  String? get armourLabel {
    if (stats['EnemyPhysicalReduction'] is num) {
      return 'Снижение физического урона задано вручную. Броня не применяется повторно.';
    }
    if (stats['FinalEnemyArmour'] is num) {
      return 'В ротации броня меняется после попаданий. Отдельное умение показано для начала боя.';
    }
    if (stats['EnemyPhysicalHitTakenPct'] is num) {
      return 'Броня полностью разрушена. Бонус действует на попадания и не усиливает постепенный урон.';
    }
    if (stats['EnemyArmour'] is! num) {
      return stats.containsKey('EnemyBaseArmour')
          ? 'Базовая броня показана для справки. Для её учёта выберите противника или включите расчёт брони в условиях.'
          : null;
    }
    return config['enemyArmour'] == null
        ? 'Оценка по базовой броне для уровня противника'
        : 'Оценка по заданной броне противника';
  }

  String? baselineLabel(String id) {
    if (config.containsKey(id)) return null;
    final value = configPlaceholders[id];
    if (value is! num) return null;
    final unit = switch (id) {
      'enemyDistance' => ' м',
      'reloadRollSeconds' ||
      'critWaitSeconds' ||
      'supportChannelSeconds' => ' с',
      'currentRage' => '',
      _ => null,
    };
    return unit == null ? null : 'Авто · ${formatStat(value)}$unit';
  }

  String? thresholdLabel(String id) {
    final key = switch (id) {
      'enemyAilmentThreshold' => 'AilmentThreshold',
      'electrocutionThreshold' => 'ElectrocutionThreshold',
      'freezeThreshold' => 'FreezeThreshold',
      'enemyHeavyStunThreshold' => 'HeavyStunThreshold',
      _ => null,
    };
    if (key == null) return null;
    final manual = config[id];
    if (manual is num) return 'Вручную · ${formatStat(manual)}';
    final value = stats['Estimated$key'];
    return value is num ? 'Оценка ≈ ${formatStat(value)}' : null;
  }
}
