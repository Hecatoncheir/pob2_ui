import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pob2_ui/domain/build_report.dart';
import 'package:pob2_ui/ui/formula_details.dart';

void main() {
  testWidgets('Формулы показывают входы и зависимости в узкой панели', (
    tester,
  ) async {
    final report = BuildReport.fromJson({
      'source': 'ggg-native',
      'rulePackage': {'version': '3.0.0', 'builtin': true, 'sha256': 'a' * 64},
      'formulaDetails': [
        {
          'stat': 'FullDPS',
          'inputs': {'hits': 12, 'dot': 5, 'ailments': 2},
          'steps': [
            {
              'id': 'combined_dps',
              'formula': 'hits + dot + ailments',
              'value': 19,
            },
            {'id': 'FullDPS', 'formula': 'combined_dps', 'value': 19},
          ],
        },
      ],
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: SizedBox(width: 280, child: FormulaDetails(report)),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Формулы расчёта'));
    await tester.pumpAndSettle();
    expect(find.text('Встроенный пакет'), findsOneWidget);
    expect(find.text('DPS ротации'), findsOneWidget);
    expect(find.text('19,00'), findsOneWidget);
    expect(find.textContaining('hits + dot + ailments'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
