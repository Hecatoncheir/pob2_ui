import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pob2_ui/data/game_catalog_repository.dart';
import 'package:pob2_ui/ui/gem_medallion.dart';
import 'package:pob2_ui/ui/skill_group_list_row.dart';

import 'editor_widget_test.dart' show application;
import 'support/editor_fakes.dart';

void main() {
  testWidgets('Верх камней совпадает в каждом ряду при разной длине названий', (
    tester,
  ) async {
    const names = [
      'Огненная ловушка',
      'Ускорение перезарядки II',
      'Увеличенная область II',
      'Поджог III',
      'Восприимчивость к огню',
      'Власть огня',
    ];
    final gems = [
      for (final (i, name) in names.indexed)
        {
          'id': 'gem-$i',
          'name': name,
          'sourceIndex': i + 1,
          'level': i == 0 ? 20 : 1,
          'quality': i == 0 ? 20 : 0,
          'support': i != 0,
          'enabled': true,
        },
    ];
    final row = SkillGroupListRow(
      group: {'id': 1, 'label': names.first, 'gems': gems},
      repository: GameCatalogRepository(EditorCatalogEngine(gemEntries: gems)),
      selected: false,
      main: true,
      busy: false,
      select: () {},
      edit: () {},
      chooseMain: () {},
      add: (_) {},
      remove: () {},
    );
    final icons = find.byType(GemMedallion);
    double top(int i) => tester.getTopLeft(icons.at(i)).dy;
    for (final columns in [6, 3]) {
      await tester.pumpWidget(
        application(
          SingleChildScrollView(
            child: SizedBox(width: 110.0 * columns + 26, child: row),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(icons, findsNWidgets(names.length));
      for (var i = 1; i < names.length; i++) {
        if (i % columns == 0) {
          expect(top(i), greaterThan(top(i - 1)));
        } else {
          expect(top(i), top(i - 1));
        }
      }
    }
  });
}
