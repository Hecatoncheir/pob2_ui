import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/library_entry.dart';
import 'build_card_appearance_dialog.dart';
import 'build_card_palette.dart';
import 'build_notes_dialog.dart';
import 'core/app_text.dart';
import 'core/language_scope.dart';
import 'core/markdown_label.dart';
import 'core/motion.dart';
import 'core/panels.dart';
import 'core/spark_art.dart';
import 'core/spark_theme.dart';
import 'core/ui_translation.dart';
import 'shell_bloc.dart';
import 'workshop_cubit.dart';

class LibraryBuildTile extends StatelessWidget {
  const LibraryBuildTile(
    this.entry,
    this.model,
    this.shell, {
    super.key,
    this.table = false,
    this.detailed = false,
  });

  final LibraryEntry entry;
  final WorkshopCubit model;
  final ShellBloc shell;
  final bool table, detailed;
  static final _updatedFormat = DateFormat('dd.MM.yyyy HH:mm:ss');

  bool get _canOpen => !model.state.busy && model.workspaceConnected;

  void _open() {
    model.openBuild(entry.id);
    shell.add(const PageSelected(AppPage.workspace));
  }

  @override
  Widget build(BuildContext context) =>
      table ? _table(context) : _card(context);

  Widget _card(BuildContext context) => SurfacePanel(
    key: ValueKey('build-card-${entry.id}'),
    padding: const EdgeInsets.all(12),
    accent: entry.appearance.color.accent,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _appearanceButton(context),
            const SizedBox(width: 8),
            Expanded(child: _nameAndClass(context)),
            const SizedBox(width: 6),
            _level(context, short: true),
          ],
        ),
        const Spacer(),
        LayoutBuilder(
          builder: (context, box) => _cardFooter(context, box.maxWidth < 185),
        ),
      ],
    ),
  );

  Widget _cardFooter(BuildContext context, bool compact) => Row(
    children: [
      Expanded(child: _updated(context)),
      if (compact)
        _menu(context)
      else ...[
        _actionIcon(
          context,
          'Заметки к сборке',
          const Icon(Icons.notes_rounded, size: 18),
          () => showBuildNotes(context, model, entry.id),
        ),
        _actionIcon(
          context,
          'Удалить сборку',
          const SparkArt('icons/trash', width: 16),
          model.state.busy ? null : () => _confirmDelete(context),
          key: ValueKey('delete-build-${entry.id}'),
        ),
        TextButton(
          style: TextButton.styleFrom(
            minimumSize: const Size(0, 36),
            padding: const EdgeInsets.symmetric(horizontal: 6),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          onPressed: _canOpen ? _open : null,
          child: const AppText('Открыть'),
        ),
      ],
    ],
  );

  Widget _table(BuildContext context) => Material(
    key: ValueKey('build-table-row-${entry.id}'),
    color: Color.alphaBlend(
      (entry.appearance.color.accent ?? Colors.transparent).withValues(
        alpha: .10,
      ),
      Spark.of(context).surface,
    ),
    child: DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Spark.of(context).line)),
      ),
      child: _TableCells(
        detailed: detailed,
        name: Row(
          children: [
            _appearanceButton(context),
            const SizedBox(width: 8),
            Expanded(
              child: InkWell(
                onTap: _canOpen ? _open : null,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: detailed ? _title(context) : _nameAndClass(context),
                ),
              ),
            ),
          ],
        ),
        character: _character(context),
        league: _line(entry.league ?? '—'),
        level: _level(context),
        updated: _updated(context),
        actions: _menu(context),
      ),
    ),
  );

  Widget _nameAndClass(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _title(context),
      const SizedBox(height: 4),
      _character(context),
      if (table) _updated(context),
    ],
  );

  Widget _title(BuildContext context) => Tooltip(
    message: plainMarkdownLabel(entry.title),
    child: MarkdownLabel(
      entry.title,
      maxLines: table ? 1 : 2,
      overflow: TextOverflow.ellipsis,
      style: Theme.of(context).textTheme.titleSmall,
    ),
  );

  Widget _character(BuildContext context) {
    final label = [
      translateGame(context, entry.characterClass),
      if (entry.ascendancy case final name?) translateGame(context, name),
    ].where((part) => part.isNotEmpty).join(' · ');
    return _line(label, style: TextStyle(color: Spark.of(context).muted));
  }

  Widget _level(BuildContext context, {bool short = false}) => AppText(
    short ? 'ур. ${entry.level}' : '${entry.level}',
    style: Spark.mono.copyWith(fontSize: 11, color: Spark.of(context).muted),
  );

  Widget _updated(BuildContext context) => _line(
    _updatedFormat.format(entry.updated.toLocal()),
    style: TextStyle(color: Spark.of(context).muted, fontSize: 11),
  );

  Widget _line(String text, {TextStyle? style}) => Tooltip(
    message: text,
    child: Text(
      text,
      style: style,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    ),
  );

  Widget _actionIcon(
    BuildContext context,
    String label,
    Widget icon,
    VoidCallback? onPressed, {
    Key? key,
  }) => SizedBox.square(
    dimension: 36,
    child: IconButton(
      key: key,
      padding: EdgeInsets.zero,
      tooltip: translateUi(context, label),
      onPressed: onPressed,
      icon: icon,
    ),
  );

  Widget _appearanceButton(BuildContext context) => _actionIcon(
    context,
    'Оформление карточки',
    BuildCardIconArt(entry.appearance, size: table ? 25 : 31),
    model.state.busy ? null : () => _editAppearance(context),
    key: ValueKey('build-appearance-${entry.id}'),
  );

  Widget _menu(BuildContext context) => PopupMenuButton<_BuildAction>(
    key: ValueKey('build-${table ? 'table' : 'card'}-menu-${entry.id}'),
    tooltip: translateUi(context, 'Действия со сборкой'),
    onSelected: (action) => _selectAction(context, action),
    itemBuilder: (context) => [
      PopupMenuItem(
        value: _BuildAction.open,
        enabled: _canOpen,
        child: const AppText('Открыть'),
      ),
      const PopupMenuItem(
        value: _BuildAction.notes,
        child: AppText('Заметки к сборке'),
      ),
      PopupMenuItem(
        value: _BuildAction.delete,
        enabled: !model.state.busy,
        child: const AppText('Удалить сборку'),
      ),
    ],
  );

  void _selectAction(BuildContext context, _BuildAction action) {
    switch (action) {
      case _BuildAction.open:
        if (_canOpen) _open();
      case _BuildAction.notes:
        showBuildNotes(context, model, entry.id);
      case _BuildAction.delete:
        if (!model.state.busy) _confirmDelete(context);
    }
  }

  Future<void> _editAppearance(BuildContext context) async {
    final folder = model.sharedLibrary?.directory;
    final edit = await showBuildCardAppearance(context, model, entry);
    if (edit == null || !context.mounted) return;
    if (folder != model.sharedLibrary?.directory) return;
    await model.updateBuildCard(entry.id, edit.appearance, title: edit.title);
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final colors = Theme.of(context).colorScheme;
    final confirmed = await sparkDialog<bool>(
      context,
      AlertDialog(
        title: const AppText('Удалить сборку?'),
        content: MarkdownLabel(entry.title),
        actions: [
          TextButton(
            autofocus: true,
            onPressed: () => Navigator.of(context).pop(false),
            child: const AppText('Отмена'),
          ),
          FilledButton(
            key: const Key('confirm-delete-build'),
            style: FilledButton.styleFrom(
              backgroundColor: colors.error,
              foregroundColor: colors.onError,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const AppText('Удалить'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) await model.deleteBuild(entry.id);
  }
}

enum _BuildAction { open, notes, delete }

class LibraryTableHeader extends StatelessWidget {
  const LibraryTableHeader({
    super.key,
    required this.detailed,
    required this.oldestFirst,
    required this.onReverse,
  });

  final bool detailed;
  final bool oldestFirst;
  final VoidCallback onReverse;

  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.surfaceContainerHigh,
    borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
    child: DefaultTextStyle.merge(
      style: Theme.of(context).textTheme.labelMedium,
      child: _TableCells(
        detailed: detailed,
        name: detailed ? const AppText('Сборка') : _dateHeader(context),
        character: const AppText('Класс и восхождение'),
        league: const AppText('Лига'),
        level: const AppText(
          'Уровень',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        updated: detailed ? _dateHeader(context) : const SizedBox.shrink(),
        actions: const SizedBox.shrink(),
      ),
    ),
  );

  Widget _dateHeader(BuildContext context) => Tooltip(
    message: translateUi(
      context,
      oldestFirst ? 'Сначала новые' : 'Сначала старые',
    ),
    child: Semantics(
      button: true,
      child: InkWell(
        key: const Key('library-sort-updated'),
        borderRadius: BorderRadius.circular(4),
        onTap: onReverse,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(
            spacing: 4,
            children: [
              const Flexible(
                child: AppText(
                  'Изменено',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Icon(
                oldestFirst
                    ? Icons.arrow_upward_rounded
                    : Icons.arrow_downward_rounded,
                size: 14,
                color: Theme.of(context).colorScheme.primary,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _TableCells extends StatelessWidget {
  const _TableCells({
    required this.detailed,
    required this.name,
    required this.character,
    required this.league,
    required this.level,
    required this.updated,
    required this.actions,
  });

  final bool detailed;
  final Widget name, character, league, level, updated, actions;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    child: LayoutBuilder(
      builder: (context, box) => Row(
        spacing: 10,
        children: [
          Expanded(flex: 3, child: name),
          if (detailed) ...[
            Expanded(flex: 2, child: character),
            Expanded(flex: 2, child: league),
          ],
          if (box.maxWidth >= 230) SizedBox(width: 60, child: level),
          if (detailed) Expanded(flex: 2, child: updated),
          SizedBox(width: 40, child: actions),
        ],
      ),
    ),
  );
}
