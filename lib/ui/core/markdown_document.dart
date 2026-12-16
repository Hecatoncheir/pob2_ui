import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/web_link.dart';
import 'app_text.dart';
import 'motion.dart';
import 'spark_theme.dart';

// Старые заметки без разметки по-прежнему открываются сразу для ввода.
bool hasMarkdown(String text) => RegExp(
  r'[*_~`\[<>|\\]|^ {0,3}(?:#{1,6}|[-+]|\d+[.)])\s|^(?: {4}|---|===|\t)|https?://',
  multiLine: true,
).hasMatch(text);

class MarkdownDocument extends StatelessWidget {
  const MarkdownDocument(
    this.source, {
    super.key,
    this.compact = false,
    this.onOpenLink,
  });

  final String source;
  final bool compact;
  final ValueChanged<Uri>? onOpenLink;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SelectionArea(
      child: MarkdownBody(
        data: source,
        softLineBreak: true,
        styleSheet: _style(theme),
        checkboxBuilder: (checked) => Icon(
          checked ? Icons.check_box : Icons.check_box_outline_blank,
          color: checked
              ? theme.colorScheme.primary
              : theme.colorScheme.onSurfaceVariant,
          size: compact ? 14 : 16,
        ),
        onTapLink: (_, href, _) => _follow(context, href),
        // Просмотр чужой сборки не должен запрашивать картинки или читать файлы.
        imageBuilder: (_, _, alt) => Text(alt ?? ''),
      ),
    );
  }

  void _follow(BuildContext context, String? href) {
    final uri = Uri.tryParse(href ?? '');
    if (uri == null || !isWebLink(uri)) return;
    if (onOpenLink case final open?) {
      open(uri);
    } else {
      _confirmLink(context, uri);
    }
  }

  MarkdownStyleSheet _style(ThemeData theme) {
    final colors = theme.colorScheme;
    final text = theme.textTheme;
    final body = compact ? text.bodySmall : text.bodyMedium;
    return MarkdownStyleSheet(
      p: body,
      h1: compact ? text.titleMedium : text.titleLarge,
      h2: compact ? text.titleSmall : text.titleMedium,
      h3: (compact ? text.bodyMedium : text.titleMedium)?.copyWith(
        fontWeight: FontWeight.bold,
      ),
      h3Padding: const EdgeInsets.only(top: 6),
      listBullet: body,
      blockSpacing: compact ? 6 : 10,
      listIndent: compact ? 20 : 26,
      a: TextStyle(color: colors.primary, decoration: TextDecoration.underline),
      code: Spark.mono.copyWith(
        fontSize: compact ? 12 : 13,
        color: colors.onSurface,
        backgroundColor: colors.surfaceContainerHighest,
      ),
      codeblockDecoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      blockquoteDecoration: BoxDecoration(
        color: colors.surfaceContainerHighest.withValues(alpha: .5),
        border: BorderDirectional(
          start: BorderSide(color: colors.primary, width: 2),
        ),
      ),
      tableColumnWidth: const IntrinsicColumnWidth(),
      tableBody: body,
      tableHead: body?.copyWith(fontWeight: FontWeight.bold),
      tableBorder: TableBorder.all(color: colors.outlineVariant),
    );
  }
}

Future<void> _confirmLink(BuildContext context, Uri uri) async {
  final open = await sparkDialog<bool>(
    context,
    AlertDialog(
      title: Text(uri.host),
      scrollable: true,
      content: SelectableText(uri.toString()),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const AppText('Отмена'),
        ),
        TextButton(
          onPressed: () =>
              Clipboard.setData(ClipboardData(text: uri.toString())),
          child: const AppText('Скопировать'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const AppText('Открыть'),
        ),
      ],
    ),
  );
  if (open != true) return;
  try {
    await openWebLink(uri);
  } on Exception {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: AppText(
          'Не удалось открыть браузер. Откройте ссылку вручную.',
        ),
      ),
    );
  }
}
