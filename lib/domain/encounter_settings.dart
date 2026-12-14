import 'build_report.dart';

extension EncounterSettings on BuildReport {
  String? get combatMode => jsonMap(raw['opponent'])['combatMode'] as String?;

  String? get combatLabel => switch (combatMode) {
    'opening' => 'Начало боя',
    'combat' => 'В процессе боя',
    'manual' => 'Ручная настройка',
    _ => null,
  };

  Object? modeSelection(String id) => switch (id) {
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

  String? thresholdLabel(String id) {
    final key = switch (id) {
      'enemyAilmentThreshold' => 'AilmentThreshold',
      'electrocutionThreshold' => 'ElectrocutionThreshold',
      _ => null,
    };
    if (key == null) return null;
    final value = stats['Estimated$key'];
    if (value is num) return 'Оценка ≈ ${formatStat(value)}';
    final manual = config[id];
    return manual is num ? 'Вручную · ${formatStat(manual)}' : null;
  }
}
