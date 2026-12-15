import 'package:flutter_test/flutter_test.dart';
import 'package:pob2_ui/domain/upgrade_plan.dart';
import 'package:pob2_ui/domain/build_report.dart';
import 'package:pob2_ui/domain/node_power.dart';
import 'package:pob2_ui/domain/trade_search.dart';

void main() {
  test('Назначение фильтра учитывает собственный предел сопротивления', () {
    final r = BuildReport.fromJson({
      'source': 'ggg-native',
      'stats': {
        'FireResist': 60,
        'FireResistMax': 80,
        'ColdResist': 75,
        'ColdResistMax': 75,
        'ChaosResist': -5,
        'SpiritReservationDeficit': 12,
      },
    });
    final need = resistanceNeeds(r).single;
    expect(need.amount, 20);
    expect(need.stat, 'pseudo.pseudo_total_fire_resistance');
    final catalog = TradeCatalog.fromJson({
      'source': 'ggg-native',
      'stats': [
        {'id': need.stat, 'label': 'Огонь', 'numeric': true, 'type': 'pseudo'},
      ],
    });
    expect(
      suggestedFilters(catalog, {need.stat: need.amount}).single.min,
      '20',
    );
    expect(resourceNeeds(r).single, contains('12'));
  });
  test('В подсказках только доступные улучшения по приросту за очко', () {
    final paths = NodePowerReport(
      scene: null,
      images: {},
      entries: [
        {'id': 1, 'pathPower': 20, 'pathDist': 2},
        {'id': 2, 'pathPower': 15, 'pathDist': 3},
        {'id': 3, 'pathPower': 16, 'pathDist': 1},
        {'id': 4, 'pathPower': -20, 'pathDist': 1},
      ],
    );
    expect(bestPaths(paths, {1}).map((v) => v['id']), [3, 2]);
  });
}
