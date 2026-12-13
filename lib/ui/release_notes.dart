import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/app_release.dart';
import 'core/app_text.dart';
import 'core/spark_theme.dart';

class ReleaseNotes extends StatelessWidget {
  const ReleaseNotes({
    required this.notes,
    required this.onOpenLink,
    super.key,
  });

  final String notes;
  final ValueChanged<Uri> onOpenLink;

  @override
  Widget build(BuildContext context) {
    if (notes.trim().isEmpty) {
      return const AppText('Описание выпуска отсутствует');
    }
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final text = theme.textTheme;
    return SelectionArea(
      child: MarkdownBody(
        data: notes,
        styleSheet: MarkdownStyleSheet(
          p: text.bodyMedium,
          h1: text.titleLarge,
          h2: text.titleMedium,
          h3: text.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          h3Padding: const EdgeInsets.only(top: 6),
          listBullet: text.bodyMedium,
          a: TextStyle(
            color: colors.primary,
            decoration: TextDecoration.underline,
          ),
          code: Spark.mono.copyWith(
            fontSize: 13,
            color: colors.onSurface,
            backgroundColor: colors.surfaceContainerHighest,
          ),
          codeblockDecoration: BoxDecoration(
            color: colors.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        onTapLink: (_, href, _) {
          final uri = Uri.tryParse(href ?? '');
          if (uri != null && isReleaseLink(uri)) onOpenLink(uri);
        },
        // Просмотр описания не должен загружать внешние ресурсы.
        imageBuilder: (_, _, alt) => Text(alt ?? ''),
      ),
    );
  }
}
