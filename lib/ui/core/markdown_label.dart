import 'package:markdown/markdown.dart' as md;
import 'package:material_ui/material_ui.dart';

import 'language_scope.dart';
import 'spark_theme.dart';

// Подпись остаётся частью кнопки или флажка. Ссылка в ней не перехватывает
// нажатие, а заголовки и списки не меняют высоту строки.
class MarkdownLabel extends StatelessWidget {
  const MarkdownLabel(
    this.source, {
    super.key,
    this.style,
    this.game = false,
    this.maxLines,
    this.overflow,
  });

  final String source;
  final bool game;
  final TextStyle? style;
  final int? maxLines;
  final TextOverflow? overflow;

  @override
  Widget build(BuildContext context) {
    final label = game ? translateGame(context, source) : source;
    final nodes = _inline(label);
    if (nodes == null) {
      return Text(label, style: style, maxLines: maxLines, overflow: overflow);
    }
    return Text.rich(
      TextSpan(children: [for (final node in nodes) _span(context, node)]),
      style: style,
      maxLines: maxLines,
      overflow: overflow,
    );
  }

  TextSpan _span(BuildContext context, md.Node node) {
    if (node is! md.Element || node.children == null) {
      return TextSpan(text: _text(node));
    }
    return TextSpan(
      style: switch (node.tag) {
        'strong' => const TextStyle(fontWeight: FontWeight.w800),
        'em' => const TextStyle(fontStyle: FontStyle.italic),
        'del' => const TextStyle(decoration: TextDecoration.lineThrough),
        'code' => Spark.mono.copyWith(
          backgroundColor: Theme.of(context)
              .colorScheme
              .surfaceContainerHighest,
        ),
        _ => null,
      },
      children: [for (final child in node.children!) _span(context, child)],
    );
  }
}

String plainMarkdownLabel(String source) =>
    _inline(source)?.map(_text).join() ?? source;

String _text(md.Node node) => node is md.Element && node.tag == 'img'
    ? node.attributes['alt'] ?? ''
    : node.textContent;

final _markers = RegExp(r'[*_~`\[\\]');

List<md.Node>? _inline(String source) {
  if (!_markers.hasMatch(source)) return null;
  final document = md.Document(
    extensionSet: md.ExtensionSet.gitHubFlavored,
    encodeHtml: false,
  );
  return document.parseInline(source);
}
