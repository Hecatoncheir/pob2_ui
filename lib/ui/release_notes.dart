import 'package:material_ui/material_ui.dart';

import '../domain/app_release.dart';
import 'core/app_text.dart';
import 'core/markdown_document.dart';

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
    return MarkdownDocument(
      notes,
      onOpenLink: (uri) {
        if (isReleaseLink(uri)) onOpenLink(uri);
      },
    );
  }
}
