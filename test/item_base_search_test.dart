import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pob2_ui/domain/build_report.dart';
import 'package:pob2_ui/domain/equipment_item.dart';
import 'package:pob2_ui/ui/item_base_search.dart';

void main() {
  const wand = <String, dynamic>{
    'name': 'Twig Wand',
    'ru': 'Жезл из ветки',
    'id': 'Metadata/Wand1',
    'slots': ['Weapon 1'],
  };
  test('Замена сохраняет редкое имя и модификаторы, удаляет старый код', () {
    final item = EquipmentItem.fromJson({
      'name': 'Метель',
      'raw': 'Редкость: Редкая\nМетель\nНеизвестная база\nКод базы: old\n+10 к силе',
      'baseLine': 3,
    });
    expect(
      item.selectBase(wand),
      'Редкость: Редкая\nМетель\nTwig Wand\n+10 к силе\nBase ID: Metadata/Wand1',
    );
    final empty = EquipmentItem.fromJson({
      'name': 'Cold',
      'raw': 'Rarity: Rare\nCold\n+15 to Strength',
      'baseLine': 2,
      'insertBase': true,
    });
    expect(
      empty.selectBase(wand),
      'Rarity: Rare\nCold\nTwig Wand\n+15 to Strength\nBase ID: Metadata/Wand1',
    );
  });
  testWidgets('Поиск базы учитывает второй набор и оба языка', (tester) async {
    JsonMap? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 270,
            child: ItemBaseSearch(
              slot: 'Weapon 1 Swap',
              bases: Future.value([
                wand,
                {
                  'name': 'Ring',
                  'slots': ['Ring 1'],
                },
                {
                  'name': 'Bow',
                  'slots': ['Weapon 1'],
                  'id': 'Bow1',
                },
              ]),
              onSelect: (base) => selected = base,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Ring'), findsNothing);
    expect(find.text('Bow'), findsOneWidget);
    for (final name in ['жезл', 'twig', 'wand1']) {
      await tester.enterText(find.byKey(const Key('search-item-base')), name);
      await tester.pumpAndSettle();
      expect(find.text('Bow'), findsNothing);
      expect(find.text('Жезл из ветки'), findsOneWidget);
    }
    await tester.tap(find.text('Жезл из ветки'));
    expect(selected, wand);
    expect(tester.takeException(), isNull);
  });
}
