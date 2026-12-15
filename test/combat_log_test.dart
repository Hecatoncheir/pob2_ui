import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pob2_ui/domain/build_report.dart';
import 'package:pob2_ui/ui/combat_log.dart';
import 'package:pob2_ui/ui/core/spark_theme.dart';

void main() {
  testWidgets('Пограничный удар принадлежит предыдущей секунде', (
    tester,
  ) async {
    final r = BuildReport.fromJson({
      'source': 'ggg-native',
      'combatLog': {
        'damage': [5, 8],
        'events': [
          {'at': 1, 'kind': 'hit', 'damage': 5, 'group': 1},
          {'at': 1.01, 'kind': 'hit', 'damage': 8, 'group': 2},
        ],
      },
    });
    await tester.pumpWidget(
      MaterialApp(
        theme: Spark.theme(),
        home: Scaffold(body: ListView(children: [CombatLog(r)])),
      ),
    );
    await tester.tap(find.byType(ExpansionTile));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('combat-bin-0')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Урон · 5.00'), findsOneWidget);
    expect(find.textContaining('Урон · 8.00'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('combat-bin-1')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Урон · 8.00'), findsOneWidget);
  });
}
