import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pob2_ui/data/pob_build_document.dart';
import 'package:pob2_ui/data/web_link.dart';
import 'package:pob2_ui/ui/core/markdown_document.dart';
import 'package:pob2_ui/ui/core/markdown_label.dart';
import 'package:pob2_ui/ui/core/spark_theme.dart';
import 'package:pob2_ui/ui/progression_tasks.dart';

void main() {
  test('XML сборки сохраняет отступы, ссылки и символы Markdown', () {
    const source =
        '    +3 к уровню\n\n> x < y & z\n[Описание](https://example.org/a?b=1&c=2)  \n';
    final document = PobBuildDocument(
      '<PathOfBuilding2><Build/></PathOfBuilding2>',
    );
    final before = document.revision;
    final restored = PobBuildDocument(document.withNotes(source));
    expect(restored.notes, source);
    expect(restored.revision, before);
  });

  test('Обычные строки и списки Markdown дают задачи без двойных флажков', () {
    const saved = [(text: 'Проверить кольцо', done: true)];
    const text =
        'Проверить кольцо\r\n\n- **Броня**\n- [X] +3 к уровню\n'
        '[ ] -10% сопротивления\n* **Броня**\n+ 20 к силе\n- [ ] ';
    final tasks = parseProgressionTasks(text, saved);
    expect(tasks, [
      ...saved,
      (text: '**Броня**', done: false),
      (text: '+3 к уровню', done: true),
      (text: '-10% сопротивления', done: false),
      (text: '+ 20 к силе', done: false),
    ]);
    expect(
      parseProgressionTasks(formatProgressionTasks(tasks), const []),
      tasks,
    );
    expect(
      parseProgressionTasks('- [ ] Проверить кольцо', saved).single.done,
      isFalse,
    );
  });

  test('Подписи и подсказки сохраняют спецсимволы и читаются без маркеров', () {
    expect(
      plainMarkdownLabel('**Акт 2** · _узел_ & ~~огонь~~'),
      'Акт 2 · узел & огонь',
    );
    expect(plainMarkdownLabel('build_01_test'), 'build_01_test');
    expect(plainMarkdownLabel('[Описание](https://example.org)'), 'Описание');
  });

  for (final theme in Brightness.values) {
    testWidgets('Таблица, цитата и список в узкой панели, тема ${theme.name}', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: Spark.theme(brightness: theme),
          home: const Scaffold(
            body: SizedBox(
              width: 210,
              child: SingleChildScrollView(
                child: MarkdownDocument(
                  '## Акт 2\n\n> **Защита**\n\n- [x] Сапоги\n\n'
                  '| Сопротивление | До | После |\n| --- | --- | --- |\n| Огонь | 30% | 75% |\n\n'
                  '![Кольцо](file:///tmp/test.png)\n\n![Броня](https://example.com/image.jpg)',
                  compact: true,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Акт 2', findRichText: true), findsWidgets);
      expect(find.text('Защита', findRichText: true), findsWidgets);
      expect(find.byType(Table), findsOneWidget);
      expect(find.text('75%', findRichText: true), findsWidgets);
      expect(find.text('Кольцо', findRichText: true), findsWidgets);
      expect(find.byType(Image), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Ссылка из заметки показывает адрес перед открытием', (
    tester,
  ) async {
    const url = 'https://example.org/path?a=2&b=3';
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: MarkdownDocument('[Справка]($url)\n\n[Файл](file:///tmp/item)'),
        ),
      ),
    );
    Future<void> tapLink(String label) async {
      final text = find.text(label, findRichText: true).last;
      await tester.tapAt(tester.getTopLeft(text) + const Offset(8, 8));
      await tester.pumpAndSettle();
    }

    await tapLink('Файл');
    expect(find.byType(AlertDialog), findsNothing);
    await tapLink('Справка');
    expect(find.text(url), findsOneWidget);
    await tester.tap(find.text('Отмена'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
  });
  test('Ссылки на файлы, команды, относительные адреса и логины запрещены', () {
    for (final href in [
      'file:///tmp/a',
      'javascript:alert(1)',
      'http:///a',
      '//host/path',
      'https://a@b.org',
    ]) {
      expect(isWebLink(Uri.parse(href)), isFalse, reason: href);
    }
  });
}
