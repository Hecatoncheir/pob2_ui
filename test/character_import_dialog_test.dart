import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pob2_ui/ui/character_import_dialog.dart';

void main() {
  testWidgets(
    'Проверка персонажа GGG не открывает копию без выбора пользователя',
    (tester) async {
      String? xml;
      var calls = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  xml = await showDialog<String>(
                    context: context,
                    builder: (_) => CharacterImportDialog((input) async {
                      calls++;
                      return {
                        'class': 'Warrior',
                        'ascendancy': 'Warbringer',
                        'level': 22,
                        'passives': 1,
                        'skills': 1,
                        'equipment': 0,
                        'skipped': ['Неизвестный самоцвет'],
                        'issues': [
                          {'message': 'Оценка'},
                        ],
                        'xml': '<copy/>',
                      };
                    }),
                  );
                },
                child: const Text('Импорт'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Импорт'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '[]');
      await tester.tap(find.text('Проверить'));
      await tester.pumpAndSettle();
      expect(calls, 0);
      await tester.enterText(
        find.byType(TextField),
        '{"class":"Warrior","level":22}',
      );
      await tester.tap(find.text('Проверить'));
      await tester.pumpAndSettle();
      expect(calls, 1);
      expect(find.textContaining('Неизвестный самоцвет'), findsOneWidget);
      expect(find.textContaining('Warbringer'), findsOneWidget);
      expect(xml, isNull);
      await tester.tap(find.text('Назад'));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsOneWidget);
      await tester.tap(find.text('Проверить'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Открыть копию'));
      await tester.pumpAndSettle();
      expect(xml, '<copy/>');
    },
  );
}
