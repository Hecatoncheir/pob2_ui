import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pob2_ui/domain/equipment_item.dart';
import 'package:pob2_ui/ui/item_comparison_panel.dart';

void main() {
  testWidgets('Сравнение вызывается только после задержки при наведении', (
    tester,
  ) async {
    var calls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: ItemHoverPreview(
              inspect: () async {
                calls++;
                return ItemInspection.fromJson({
                  'source': 'ggg-native',
                  'item': {'name': 'Кольцо', 'raw': 'Кольцо'},
                  'compatible': true,
                  'comparison': {
                    'revision': 1,
                    'rows': [
                      {
                        'id': 'Spirit',
                        'label': 'Дух',
                        'beforeText': '5',
                        'afterText': '20',
                      },
                    ],
                  },
                });
              },
              child: const Text('Кольцо'),
            ),
          ),
        ),
      ),
    );
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer();
    addTearDown(mouse.removePointer);
    await mouse.moveTo(tester.getCenter(find.text('Кольцо')));
    await tester.pump(const Duration(milliseconds: 150));
    expect(calls, 0);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(calls, 1);
    expect(find.text('5 → 20'), findsOneWidget);
    await mouse.moveTo(Offset.zero);
    await tester.pumpAndSettle();
  });
}
