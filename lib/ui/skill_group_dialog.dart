import 'dart:ui' show AppExitResponse;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/skill_gem.dart';
import '../domain/build_report.dart';
import 'core/app_text.dart';
import 'core/language_scope.dart';
import 'core/motion.dart';
import 'core/spark_theme.dart';
import 'skill_group_cubit.dart';
import 'skill_socket_summary.dart';
import 'skill_gem_catalog_tile.dart';
import 'skill_group_composer.dart';
import 'skill_support_preview.dart';
import 'skill_support_comparison_dialog.dart';
import 'skill_support_target_picker.dart';
import 'gem_drag.dart';
import 'workshop_cubit.dart';

Future<void> showSkillGroupEditor(
  BuildContext context,
  WorkshopCubit model, {
  JsonMap? group,
}) async {
  try {
    final initial = group == null ? const <GemDraft>[] : groupGemDrafts(group);
    await sparkDialog<void>(
      context,
      _SkillGroupDialog(model, group, initial),
      barrierDismissible: false,
    );
  } on FormatException catch (error) {
    if (context.mounted)
      await sparkDialog<void>(
        context,
        AlertDialog(
          title: const AppText('Группа недоступна для редактирования'),
          content: AppText(error.message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const AppText('Закрыть'),
            ),
          ],
        ),
      );
  }
}

class _SkillGroupDialog extends StatefulWidget {
  const _SkillGroupDialog(this.model, this.group, this.initial);
  final WorkshopCubit model;
  final JsonMap? group;
  final List<GemDraft> initial;
  @override
  State<_SkillGroupDialog> createState() => _SkillGroupDialogState();
}

class _SkillGroupDialogState extends State<_SkillGroupDialog> {
  late final AppLifecycleListener exitListener;
  late final WorkshopSkillSource? draftSource;
  late final editor = SkillGroupCubit(
    widget.model.catalogs,
    widget.model.skillGroupEditor(widget.group?['id'] as int?),
    maxSupportGems: widget.model.state.report?.maxSupportGems,
    groupId: widget.group?['id'] as int?,
    group: widget.group,
    initial: widget.initial,
    label: widget.group?['customLabel'] as String? ?? '',
    readSkillSupports: widget.model.supportsForSkillEditor,
  );
  @override
  void initState() {
    super.initState();
    draftSource = widget.model.skillSupportSource;
    exitListener = AppLifecycleListener(
      onExitRequested: () async =>
          editor.mayExit() ? AppExitResponse.exit : AppExitResponse.cancel,
    );
    editor.load();
  }

  @override
  void dispose() {
    exitListener.dispose();
    editor.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<SkillGroupCubit, SkillGroupState>(
        bloc: editor,
        builder: (context, state) => PopScope(
          canPop: !state.saving,
          child: AlertDialog(
            insetPadding: const EdgeInsets.all(18),
            title: _heading(context, state),
            content: SizedBox(
              width: 1100,
              height: (MediaQuery.sizeOf(context).height * .65).clamp(250, 570),
              child: Column(
                children: [
                  if (!editor.locksPrimary && !_inlineLabel(context)) ...[
                    _groupLabel(state),
                    const SizedBox(height: 16),
                  ],
                  Expanded(
                    child: _GemPanes(
                      editor,
                      state,
                      compare: widget.model.skillSupportSource == null
                          ? null
                          : _compare,
                    ),
                  ),
                  if (state.error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: AppText(
                        state.error!,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: Spark.of(context).danger),
                      ),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                key: const Key('skill-group-cancel'),
                onPressed: state.saving ? null : () => Navigator.pop(context),
                child: const AppText('Отмена'),
              ),
              FilledButton(
                key: const Key('skill-group-save'),
                onPressed:
                    state.canSave && (!editor.locksPrimary || editor.dirty)
                    ? _save
                    : null,
                child: AppText(_saveLabel(state)),
              ),
            ],
          ),
        ),
      );

  bool _inlineLabel(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return !editor.locksPrimary && size.width >= 700 && size.height < 600;
  }

  Widget _heading(BuildContext context, SkillGroupState state) {
    if (!_inlineLabel(context)) return AppText(_title);
    return Row(
      children: [
        Flexible(child: AppText(_title)),
        const SizedBox(width: 20),
        Expanded(child: _groupLabel(state)),
      ],
    );
  }

  Widget _groupLabel(SkillGroupState state) => TextFormField(
    key: const Key('skill-group-label'),
    initialValue: state.label,
    enabled: !state.saving,
    onChanged: editor.label,
    decoration: const InputDecoration(
      label: AppText('Название группы'),
      hint: AppText('Необязательно'),
    ),
  );

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (await editor.save() && mounted) Navigator.pop(context);
  }

  Future<void> _compare() async {
    if (await showSkillSupportComparison(
          context,
          widget.model,
          editor,
          draftSource: draftSource,
        ) &&
        mounted) {
      Navigator.pop(context);
    }
  }

  String get _title =>
      widget.group == null ? 'Новая группа умений' : 'Редактор группы умений';
  String _saveLabel(SkillGroupState state) {
    if (state.saving) return 'Расчёт…';
    return widget.group == null
        ? 'Добавить и рассчитать'
        : 'Сохранить и рассчитать';
  }
}

class _GemPanes extends StatelessWidget {
  const _GemPanes(this.editor, this.state, {this.compare});
  final SkillGroupCubit editor;
  final SkillGroupState state;
  final VoidCallback? compare;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final catalog = SkillGemCatalog(editor, state, compare: compare);
      final chosen = SkillGroupComposer(editor: editor, state: state);
      if (constraints.maxWidth >= 620) {
        return Row(
          children: [
            Expanded(child: catalog),
            const SizedBox(width: 20),
            Expanded(flex: 2, child: chosen),
          ],
        );
      }
      return DefaultTabController(
        length: 2,
        animationDuration: motionDuration(context, milliseconds: 200),
        child: Column(
          children: [
            const TabBar(
              tabs: [
                Tab(child: AppText('Каталог')),
                Tab(child: AppText('Выбрано')),
              ],
            ),
            const SizedBox(height: 8),
            Expanded(child: TabBarView(children: [catalog, chosen])),
          ],
        ),
      );
    },
  );
}

class SkillGemCatalog extends StatelessWidget {
  const SkillGemCatalog(
    this.editor,
    this.state, {
    super.key,
    this.supportsOnly = false,
    this.onAdd,
    this.onReturn,
    this.compare,
    this.searchKey = const Key('gem-search'),
  });
  final SkillGroupCubit editor;
  final SkillGroupState state;
  final bool supportsOnly;
  final Key searchKey;
  final void Function(SkillGem gem)? onAdd;
  final void Function(GemDrag data)? onReturn;
  final VoidCallback? compare;
  bool get supportMode => supportsOnly || state.showSupports;
  @override
  Widget build(BuildContext context) => DragTarget<GemDrag>(
    key: const Key('gem-return-target'),
    onWillAcceptWithDetails: (details) => _canReturn(details.data),
    onAcceptWithDetails: (details) => _returnGem(details.data),
    builder: (context, candidates, _) => DecoratedBox(
      decoration: BoxDecoration(
        color: candidates.isEmpty
            ? null
            : Spark.of(context).danger.withValues(alpha: .08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: _catalog(context),
    ),
  );

  bool _canReturn(GemDrag data) {
    if (state.saving || !data.gem.support) return false;
    if (onReturn != null) return data.groupId != null;
    return data.draftKey != null && data.groupId == editor.groupId;
  }

  void _returnGem(GemDrag data) {
    if (onReturn case final action?) {
      action(data);
    } else {
      editor.remove(data.draftKey!);
    }
  }

  Widget _catalog(BuildContext context) {
    if (editor.supportScope == 'none') {
      return const Center(
        child: AppText('Для этого умения нельзя добавить поддержки'),
      );
    }
    final matches = _matches(context);
    final entries = matches.where(_visible).toList();
    final unavailable = _unavailable(matches);
    return CustomScrollView(
      key: const Key('gem-catalog'),
      slivers: [
        SliverToBoxAdapter(
          child: Column(
            children: [
              if (supportsOnly && state.activeGems.length > 1)
                SkillSupportTargetPicker(
                  editor,
                  state,
                  key: const Key('workspace-support-target'),
                ),
              if (editor.supportScope == 'slot')
                const AppText(
                  'Поддержки общие для умений этого слота',
                  style: TextStyle(fontSize: 11),
                ),
              if (!supportsOnly && !editor.locksPrimary)
                Wrap(
                  spacing: 6,
                  children: [
                    ChoiceChip(
                      label: const AppText('Умения'),
                      selected: !state.showSupports,
                      onSelected: state.saving
                          ? null
                          : (_) => editor.chooseSupports(false),
                    ),
                    ChoiceChip(
                      label: const AppText('Поддержки по типу умения'),
                      selected: state.showSupports,
                      onSelected: state.saving || state.supportTarget == null
                          ? null
                          : (_) => editor.chooseSupports(true),
                    ),
                  ],
                ),
              const SizedBox(height: 10),
              if (supportMode && state.supportTarget != null) ...[
                SkillSocketSummary(state),
                const SizedBox(height: 8),
              ],
              KeyedSubtree(
                key: ValueKey(state.showSupports),
                child: TextFormField(
                  key: searchKey,
                  initialValue: state.query,
                  enabled: !state.saving,
                  onChanged: editor.search,
                  decoration: const InputDecoration(
                    hint: AppText('Найти камень'),
                    prefixIcon: Icon(Icons.search, size: 19),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              if (supportMode && compare != null) ...[
                OutlinedButton.icon(
                  key: const Key('compare-supports'),
                  onPressed: _canCompare ? compare : null,
                  icon: const Icon(Icons.bar_chart, size: 18),
                  label: const AppText('Сравнить поддержки'),
                ),
                const SizedBox(height: 8),
              ],
            ],
          ),
        ),
        if (entries.isNotEmpty || unavailable.isEmpty) _results(entries),
        if (unavailable.isNotEmpty)
          SliverList.builder(
            itemCount: unavailable.length,
            itemBuilder: (context, index) {
              final gem = unavailable[index];
              return ListTile(
                enabled: false,
                title: AppText(gem.name, game: true),
                subtitle: AppText(state.supportRestriction(gem)!),
              );
            },
          ),
      ],
    );
  }

  List<SkillGem> _matches(BuildContext context) {
    final query = state.query.trim().toLowerCase();
    return state.catalog.where((gem) {
      final names = '${gem.id} ${gem.name} ${translateGame(context, gem.name)}';
      return names.toLowerCase().contains(query);
    }).toList();
  }

  List<SkillGem> _unavailable(List<SkillGem> matches) {
    if (!supportMode || state.query.trim().isEmpty) return const [];
    return matches
        .where((gem) => state.supportRestriction(gem) != null)
        .toList();
  }

  bool get _canCompare =>
      !state.saving &&
      !state.loading &&
      !state.support.loading &&
      state.support.error == null &&
      state.hasRoomForGem &&
      state.freeSocket &&
      state.supportTarget?.enabled == true;

  bool _visible(SkillGem gem) =>
      supportMode ? state.isAvailableSupport(gem) : !gem.support;

  Widget _results(List<SkillGem> entries) {
    final status = _catalogStatus(entries.isEmpty);
    if (status != null) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: Center(child: status),
      );
    }
    if (!supportMode)
      return SliverList.separated(
        itemCount: entries.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, index) =>
            _tile(context, entries[index], compact: true),
      );
    return SliverGrid.builder(
      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 170,
        mainAxisExtent: editor.repository.hasSupportPreview ? 158 : 132,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
      ),
      itemCount: entries.length,
      itemBuilder: (context, index) => _tile(context, entries[index]),
    );
  }

  Widget? _catalogStatus(bool empty) {
    if (state.loading || (supportMode && state.support.loading)) {
      return const CircularProgressIndicator(key: Key('gem-catalog-loading'));
    }
    final supportError = state.support.error;
    if (supportMode && supportError != null) {
      return _loadError(supportError, 'Повторить', editor.refreshSupports);
    }
    final catalogError = state.error;
    if (state.catalog.isEmpty && catalogError != null) {
      return _loadError(catalogError, 'Повторить загрузку', editor.load);
    }
    return empty ? const AppText('Камни не найдены') : null;
  }

  Widget _loadError(String error, String label, VoidCallback retry) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      AppText(error),
      TextButton(onPressed: retry, child: AppText(label)),
    ],
  );

  Widget _tile(BuildContext context, SkillGem gem, {bool compact = false}) =>
      SkillGemCatalogTile(
        key: ValueKey('catalog-gem-${gem.id}'),
        gem: gem,
        saving: state.saving,
        repository: editor.repository,
        compact: compact,
        preview: compare == null && editor.canPreviewSupport(gem)
            ? () => showSkillSupportPreview(
                context,
                gem,
                state.supportTarget!.gem,
                () => editor.previewSupport(gem),
              )
            : null,
        add: () {
          if (onAdd case final action?)
            action(gem);
          else {
            editor.add(gem);
            DefaultTabController.maybeOf(context)?.animateTo(1);
          }
        },
      );
}
