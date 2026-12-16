import 'dart:convert';

import '../domain/tree_progression.dart';

String formatProgressionTasks(Iterable<ProgressionTask> tasks) =>
    [for (final task in tasks) '- [${task.done ? 'x' : ' '}] ${task.text}']
        .join('\n');

final _marker = RegExp(r'^(?:[-*+]\s+)?\[([xX ])\](?:\s+|$)');
final _bullet = RegExp(r'^[-*]\s+');

// Поддерживаем и прежний ввод по строкам, и списки задач Markdown.
// У явно указанных флажков приоритет над сохранённым состоянием.
List<ProgressionTask> parseProgressionTasks(
  String source,
  Iterable<ProgressionTask> previous,
) {
  final saved = {for (final task in previous) task.text: task.done};
  final tasks = <String, bool>{};
  for (final line in const LineSplitter().convert(source)) {
    final trimmed = line.trim();
    final marker = _marker.firstMatch(trimmed);
    final text = marker == null
        ? trimmed.replaceFirst(_bullet, '')
        : trimmed.substring(marker.end);
    if (text.isEmpty) continue;
    tasks[text] = marker == null ? saved[text] ?? false : marker[1] != ' ';
  }
  return [for (final task in tasks.entries) (text: task.key, done: task.value)];
}
