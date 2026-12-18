import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/app_text.dart';
import 'core/motion.dart';
import 'core/ui_translation.dart';
import 'mcp_editor_cubit.dart';
import 'workshop_cubit.dart';

const _mcpTitle = 'Правки через pob2mcp';

class McpEditorButton extends StatelessWidget {
  const McpEditorButton(this.model, {this.outlined = false, super.key});
  final WorkshopCubit model;
  final bool outlined;

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<McpEditorCubit, McpEditorState>(
        bloc: model.mcpEditor,
        builder: _button,
      );

  Widget _button(BuildContext context, McpEditorState state) {
    const key = Key('mcp-editor-settings');
    final tooltip = translateUi(context, _mcpTitle);
    final selected = state.command != null;
    final onPressed = model.state.busy || !model.mcpEditor.canEnable
        ? null
        : () => _show(context);
    const inactive = Icon(Icons.hub_outlined, size: 20);
    const active = Icon(Icons.hub, size: 20);
    if (outlined) {
      return OutlinedButton.icon(
        key: key,
        onPressed: onPressed,
        icon: selected ? active : inactive,
        label: Text(tooltip),
      );
    }
    return IconButton(
      key: key,
      tooltip: tooltip,
      isSelected: selected,
      onPressed: onPressed,
      icon: inactive,
      selectedIcon: Icon(
        Icons.hub,
        size: 20,
        color: Theme.of(context).colorScheme.primary,
      ),
    );
  }

  Future<void> _show(BuildContext context) =>
      sparkDialog<void>(context, _McpEditorDialog(model.mcpEditor));
}

class _McpEditorDialog extends StatefulWidget {
  const _McpEditorDialog(this.editor);
  final McpEditorCubit editor;

  @override
  State<_McpEditorDialog> createState() => _McpEditorDialogState();
}

class _McpEditorDialogState extends State<_McpEditorDialog> {
  McpEditorCubit get editor => widget.editor;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    editor.closePermissionDialog = _close;
    editor.permissionDialogCurrent = () =>
        ModalRoute.of(context)?.isCurrent ?? false;
  }

  Future<void> _close() async {
    if (ModalRoute.of(context)?.isCurrent != true) return;
    Navigator.pop(context);
  }

  @override
  void dispose() {
    editor.closePermissionDialog = null;
    editor.permissionDialogCurrent = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<McpEditorCubit, McpEditorState>(
        bloc: editor,
        builder: (context, state) => AlertDialog(
          title: const AppText(_mcpTitle),
          scrollable: true,
          content: SizedBox(
            width: 430,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SwitchListTile(
                  key: const Key('mcp-editor-permission'),
                  contentPadding: EdgeInsets.zero,
                  title: const AppText('Разрешить правки через pob2mcp'),
                  subtitle: const AppText(
                    'pob2mcp может править сборки, управлять библиотекой, файлами, компонентами и приложением. Если вы смените сборку вручную, доступ отключится.',
                  ),
                  value: state.command != null,
                  onChanged: state.busy
                      ? null
                      : (value) => value ? editor.enable() : editor.disable(),
                ),
                if (state.busy) const LinearProgressIndicator(),
                if (state.error case final error?)
                  AppText(
                    error,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                if (state.command case final command?)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: OutlinedButton.icon(
                      onPressed: () =>
                          Clipboard.setData(ClipboardData(text: command)),
                      icon: const Icon(Icons.copy_rounded, size: 16),
                      label: const AppText(
                        'Скопировать параметры подключения к pob2mcp',
                      ),
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const AppText('Закрыть'),
            ),
          ],
        ),
      );
}
