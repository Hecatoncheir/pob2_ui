import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pob2_ui/ui/resource_table.dart';

void main() {
  testWidgets('Максимум, резерв, доступный остаток и нехватка в узкой панели', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 210,
            child: ResourceTable({
              'Life': 407,
              'LifeReserved': 10,
              'LifeUnreserved': 397,
              'Mana': 182,
              'ManaReserved': 12,
              'ManaUnreserved': 170,
              'Spirit': 30,
              'SpiritReserved': 42,
              'SpiritUnreserved': 0,
              'SpiritReservationDeficit': 12,
            }),
          ),
        ),
      ),
    );
    for (final value in [
      'Макс.',
      'Резерв',
      'Доступно',
      '407',
      '397',
      '182',
      '170',
      '30',
      '42',
      '0',
      '−12',
    ]) {
      expect(find.text(value), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'В автономном плане ноль и отсутствующий показатель различаются',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ResourceTable.fromPlan({
              'totals': {'life': 78, 'mana': 48, 'spirit': 0},
              'reserved': {'life': 0, 'mana': 12, 'spirit': 0},
              'available': {'life': 78, 'mana': 36},
            }),
          ),
        ),
      );
      expect(find.text('—'), findsOneWidget);
      expect(find.text('0'), findsNWidgets(3));
      expect(find.text('36'), findsOneWidget);
    },
  );
}
