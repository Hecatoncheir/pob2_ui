import 'package:material_ui/material_ui.dart';

import 'app_text.dart';

// Контроллеры полей принадлежат диалогу. Смена режима не записывает
// документ и не сбрасывает выделение или незавершённое редактирование.
class MarkdownEditor extends StatefulWidget {
  const MarkdownEditor({
    required this.editor,
    required this.preview,
    this.initialPreview = false,
    super.key,
  });

  final Widget editor;
  final WidgetBuilder preview;
  final bool initialPreview;

  @override
  State<MarkdownEditor> createState() => _MarkdownEditorState();
}

class _MarkdownEditorState extends State<MarkdownEditor> {
  late bool _preview = widget.initialPreview;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SegmentedButton<bool>(
        showSelectedIcon: false,
        style: SegmentedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 6),
        ),
        segments: const [
          ButtonSegment(
            value: false,
            icon: Icon(Icons.edit_outlined, size: 16),
            label: Text('Markdown'),
          ),
          ButtonSegment(
            value: true,
            icon: Icon(Icons.visibility_outlined, size: 16),
            label: AppText('Предпросмотр'),
          ),
        ],
        selected: {_preview},
        onSelectionChanged: (selected) {
          FocusScope.of(context).unfocus();
          setState(() => _preview = selected.single);
        },
      ),
      const SizedBox(height: 12),
      Expanded(
        child: _preview
            ? SingleChildScrollView(
                key: const Key('markdown-preview'),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: widget.preview(context),
              )
            : widget.editor,
      ),
    ],
  );
}
