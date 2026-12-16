import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/app_text.dart';
import 'core/markdown_document.dart';
import 'core/markdown_editor.dart';
import 'core/motion.dart';
import 'core/spark_theme.dart';
import 'notes_cubit.dart';
import 'workshop_cubit.dart';

Future<void> showBuildNotes(
  BuildContext context,
  WorkshopCubit model,
  String id,
) => sparkDialog<void>(context, _BuildNotesDialog(model, id));

class _BuildNotesDialog extends StatefulWidget {
  const _BuildNotesDialog(this.model, this.id);
  final WorkshopCubit model;
  final String id;
  @override
  State<_BuildNotesDialog> createState() => _BuildNotesDialogState();
}

class _BuildNotesDialogState extends State<_BuildNotesDialog> {
  late final notes = NotesCubit(
    widget.model.buildNotes,
    widget.id,
    write: widget.model.sharedNotesEditor(widget.id),
  );
  final controller = TextEditingController();
  bool _initialPreview = false;
  bool _allowClose = false;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await notes.load();
    if (!mounted) return;
    controller.text = notes.state.text;
    _initialPreview = hasMarkdown(controller.text);
  }

  @override
  void dispose() {
    controller.dispose();
    notes.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope<void>(
    canPop: _allowClose,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _finish();
    },
    child: BlocBuilder<NotesCubit, NotesState>(
      bloc: notes,
      builder: (context, state) => AlertDialog(
        title: const AppText('Заметки к сборке'),
        content: SizedBox(
          width: 580,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: SizedBox(
                  height: 356,
                  child: state.loading
                      ? const Center(child: CircularProgressIndicator())
                      : MarkdownEditor(
                          initialPreview: _initialPreview,
                          preview: (_) => MarkdownDocument(controller.text),
                          editor: TextField(
                            key: const Key('build-notes'),
                            controller: controller,
                            enabled: notes.canEdit,
                            onChanged: notes.edit,
                            expands: true,
                            minLines: null,
                            maxLines: null,
                            textAlignVertical: TextAlignVertical.top,
                            keyboardType: TextInputType.multiline,
                            decoration: const InputDecoration(
                              hint: AppText(
                                'Планы, предметы, варианты развития…',
                              ),
                            ),
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 10),
              _saveStatus(context, state),
            ],
          ),
        ),
        actions: [
          if (state.error != null && widget.model.sharedLibrary != null)
            TextButton(
              onPressed: _discardAndClose,
              child: const AppText('Отмена'),
            ),
          TextButton(
            onPressed: () =>
                Clipboard.setData(ClipboardData(text: controller.text)),
            child: const AppText('Скопировать'),
          ),
          FilledButton(
            onPressed: state.loading ? null : _retryOrFinish,
            child: AppText(
              state.error == null ? 'Готово' : 'Повторить сохранение',
            ),
          ),
        ],
      ),
    ),
  );

  Widget _saveStatus(BuildContext context, NotesState state) {
    if (state.error case final error?) {
      return AppText(
        'Не удалось открыть или сохранить заметки.\n$error',
        style: TextStyle(color: Spark.of(context).danger),
      );
    }
    return AppText(
      state.saving ? 'Сохранение…' : 'Заметки сохраняются автоматически',
    );
  }

  Future<void> _retryOrFinish() async {
    if (!notes.canEdit) {
      await _load();
      return;
    }
    await _finish();
  }

  Future<void> _finish() async {
    if (_closing) return;
    _closing = true;
    final saved = !notes.canEdit || await notes.flush();
    _closing = false;
    if (saved) _closeDialog();
  }

  Future<void> _discardAndClose() async {
    if (_closing) return;
    _closing = true;
    await widget.model.sharedLibrary!.discardNotes(widget.id);
    _closeDialog();
  }

  void _closeDialog() {
    if (!mounted) return;
    setState(() => _allowClose = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop();
    });
  }
}
