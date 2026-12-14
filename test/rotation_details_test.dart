import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pob2_ui/domain/build_report.dart';
import 'package:pob2_ui/ui/rotation_details.dart';

void main() {
  testWidgets('События разделяют завершённые действия и удары в узком окне', (
    tester,
  ) async {
    final report = BuildReport.fromJson({
      'source': 'ggg-native',
      'groups': [
        {'id': 2, 'label': 'Стена льда'},
        {'id': 5, 'label': 'Огненный шторм'},
      ],
      'stats': {
        'RotationSeconds': 10,
        'Group2Uses': 4,
        'Group2Strikes': 0,
        'Group2CrystalExplosions': 0,
        'CrystalExplosions': 0,
        'Group2DPS': 0,
        'Group5Uses': 7,
        'Group5Unfinished': 1,
        'Group5FirstHitSeconds': 1.9,
        'Group5Strikes': 41,
        'Group5DPS': 175.91,
      },
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: SizedBox(width: 248, child: RotationDetails(report)),
          ),
        ),
      ),
    );
    await tester.tap(find.text('События ротации'));
    await tester.pumpAndSettle();
    expect(find.text('41'), findsOneWidget);
    expect(find.text('1,90'), findsOneWidget);
    expect(find.text('Начато без завершения'), findsOneWidget);
    expect(find.textContaining('задержку разрушения'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
