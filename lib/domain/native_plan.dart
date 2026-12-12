typedef PlanJson = Map<String, Object?>;

const examplePlan = <String, Object?>{
  'version': 1,
  'class': 'Warrior',
  'targets': [5710, 1913],
  'base': {'armour': 100},
  'hit': {
    'kind': 'melee',
    'element': 'physical',
    'min': 80,
    'max': 120,
    'seconds': 1,
    'increasedDamage': 14,
    'increasedSpeed': 25,
    'moreDamage': [20, -10],
    'critChance': 10,
    'critBonus': 100,
  },
};

extension NativeFields on PlanJson {
  PlanJson fields(String name) => this[name] as PlanJson? ?? const {};
  List<int> get targets =>
      (this['targets'] as List<Object?>? ?? const []).cast<int>();
  List<PlanJson> rows(String name) =>
      (this[name] as List<Object?>? ?? const []).cast<PlanJson>();
  List<String> strings(String name) =>
      (this[name] as List<Object?>? ?? const []).cast<String>();
}

abstract interface class NativeCalculator {
  Future<PlanJson> calculate(PlanJson plan, String search);
}
