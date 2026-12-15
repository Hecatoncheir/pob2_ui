import 'build_report.dart';
import 'node_power.dart';
import 'trade_search.dart';

typedef ResistanceNeed = ({String element, String stat, int amount});
const _resists = {
  'Fire': 'Огонь',
  'Cold': 'Холод',
  'Lightning': 'Молния',
  'Chaos': 'Хаос',
};

List<ResistanceNeed> resistanceNeeds(BuildReport report) {
  final out = <ResistanceNeed>[];
  for (final element in _resists.keys) {
    final key = '${element}Resist';
    final value = report.stats[key], cap = report.stats['${key}Max'];
    if (value is! num || cap is! num || value >= cap) continue;
    out.add((
      element: _resists[element]!,
      stat: 'pseudo.pseudo_total_${element.toLowerCase()}_resistance',
      amount: (cap - value).ceil(),
    ));
  }
  out.sort((a, b) => b.amount.compareTo(a.amount));
  return out;
}

List<TradeFilterDraft> suggestedFilters(
  TradeCatalog catalog,
  Map<String, int> minima,
) {
  return [
    for (final stat in catalog.stats)
      if (stat.numeric && minima.containsKey(stat.id) && minima[stat.id]! > 0)
        TradeFilterDraft(stat, min: minima[stat.id].toString()),
  ].take(12).toList(growable: false);
}

List<JsonMap> bestPaths(NodePowerReport report, Set<int> allocated) {
  return report.perPoint
      .where(
        (e) =>
            !allocated.contains(e['id']) &&
            (e['pathDist'] as int? ?? 0) > 0 &&
            pathTotal(e) > 0,
      )
      .take(5)
      .toList(growable: false);
}

List<String> resourceNeeds(BuildReport report) {
  final needs = <String>[];
  for (final pool in const {
    'Life': 'здоровья',
    'Spirit': 'духа',
    'Mana': 'маны',
  }.entries) {
    final amount = report.stats['${pool.key}ReservationDeficit'];
    if (amount is num && amount > 0)
      needs.add('Для резервирования не хватает ${pool.value} · $amount');
  }
  for (final issue in jsonRows(report.raw['issues'])) {
    if (issue['code'] == 'resource' || issue['code'] == 'invalid')
      needs.add('${issue['message']}');
  }
  return needs.toSet().toList();
}
