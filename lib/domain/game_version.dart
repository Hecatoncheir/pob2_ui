/// Закреплённый комплект приложения. Его сверяет сборка с отчётом движка.
abstract final class GameVersion {
  static const tree = '1.0.1';
  static const classes = 10;
  static const league = 'Conquerors of Wraeclast';
  static const client = '27615557';
  static const previousTree = '1.0.0';

  // План хранится под исходным ключом лиги. Смена данных внутри неё
  // не создаёт вторую пустую историю для той же сборки.
  static String progressionVersion(String version) => switch (version) {
    '1.0.1' || '1_0_1' || '1_0' => '1.0.0',
    _ => version,
  };
}
