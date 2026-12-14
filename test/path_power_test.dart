import 'package:flutter_test/flutter_test.dart';
import 'package:pob2_ui/domain/node_power.dart';

void main() {
  test('Карта учитывает знак, стоимость и общую пользу, исходный порядок не меняется', () {
    final report = NodePowerReport(
      entries: [
        {'id': 4, 'pathDist': 2, 'pathPower': -2},
        {'id': 1, 'pathDist': 3, 'pathPower': 3},
        {'id': 2, 'pathDist': 1, 'pathPower': 4},
        {'id': 3, 'pathDist': 0, 'pathPower': 4},
        {'id': 5, 'pathDist': 0, 'pathPower': 0},
      ],
      scene: null,
      images: {},
    );
    expect(report.entries.first['id'], 4);
    expect(report.byTotal.first['id'], 1);
    expect(report.perPoint.first['id'], 3);
    expect(report.heat, {4: -0.5, 1: 0.75, 2: 1, 3: 1});
    expect(pathTotal(report.byTotal.first), 9);
    expect(report.filtered({1}, 'allocated').heat, {1: 1});
  });
}
