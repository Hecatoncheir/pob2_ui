import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pob2_ui/ui/core/spark_theme.dart';
import 'package:pob2_ui/ui/release_notes.dart';

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('Разметка описания выпуска и ссылка, тема ${brightness.name}', (
      tester,
    ) async {
      final links = <Uri>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: Spark.theme(brightness: brightness),
          home: Scaffold(
            body: AlertDialog(
              content: SizedBox(
                width: 360,
                child: SingleChildScrollView(
                  child: ReleaseNotes(
                    notes: '### Установка\n\n- **Linux**\n- `sh setup.run`\n\n[Руководство](https://github.com/Hecatoncheir/pob2_ui)',
                    onOpenLink: links.add,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Установка', findRichText: true), findsWidgets);
      expect(find.text('Linux', findRichText: true), findsWidgets);
      expect(find.text('sh setup.run', findRichText: true), findsWidgets);
      expect(find.byType(SelectionArea), findsOneWidget);
      final link = find.text('Руководство', findRichText: true).last;
      await tester.ensureVisible(link);
      await tester.tapAt(tester.getTopLeft(link) + const Offset(12, 8));
      await tester.pump();
      expect(links, [Uri.parse('https://github.com/Hecatoncheir/pob2_ui')]);
    });
  }

  testWidgets(
    'Внешние картинки не загружаются, локальные файлы не открываются',
    (tester) async {
      final links = <Uri>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ReleaseNotes(
              notes: '![Картинка](https://example.org/a.png)\n\n[Файл](file:///tmp/file)',
              onOpenLink: links.add,
            ),
          ),
        ),
      );
      expect(find.byType(Image), findsNothing);
      expect(find.text('Картинка', findRichText: true), findsWidgets);
      await tester.tapAt(
        tester.getTopLeft(find.text('Файл', findRichText: true).last) +
            const Offset(8, 8),
      );
      expect(links, isEmpty);
    },
  );

  testWidgets('Пустое описание сохраняет подпись', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ReleaseNotes(notes: '  \n', onOpenLink: (_) {}),
      ),
    );
    expect(find.text('Описание выпуска отсутствует'), findsOneWidget);
  });
}
