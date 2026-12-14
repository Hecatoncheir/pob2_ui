import 'package:material_ui/material_ui.dart';

import '../domain/skill_gem.dart';
import 'core/app_text.dart';
import 'core/spark_theme.dart';
import 'gem_drag.dart';
import 'gem_medallion.dart';
import 'skill_group_cubit.dart';

class SkillGroupSockets extends StatelessWidget {
  const SkillGroupSockets({
    super.key,
    required this.editor,
    required this.state,
    this.compact = false,
    this.supportsOnly = false,
  });
  final SkillGroupCubit editor;
  final SkillGroupState state;
  final bool compact;
  final bool supportsOnly;

  @override
  Widget build(BuildContext context) {
    if (state.gems.isEmpty) {
      return _target(
        0,
        (hovered) => Container(
          key: const Key('empty-gem-socket'),
          height: 150,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: hovered
                ? Theme.of(context).colorScheme.primary.withValues(alpha: .1)
                : null,
            border: Border.all(color: Spark.of(context).line),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              GemMedallion(empty: true, highlighted: hovered),
              const SizedBox(height: 12),
              const AppText('Выберите камень умения'),
            ],
          ),
        ),
      );
    }
    final indices = [
      for (final (index, draft) in state.gems.indexed)
        if (!supportsOnly || draft.gem.support) index,
    ];
    return LayoutBuilder(
      builder: (_, constraints) {
        final width = _socketWidth(constraints.maxWidth, indices.length + 1);
        return Wrap(
          key: const Key('gem-socket-strip'),
          runSpacing: compact ? 6 : 12,
          children: [
            for (final index in indices) _socket(index, width),
            _target(
              state.gems.length,
              (hovered) => SizedBox(
                key: const Key('append-gem-socket'),
                width: width,
                child: Align(
                  alignment: Alignment.topCenter,
                  child: GemMedallion(
                    size: compact ? 40 : 50,
                    empty: true,
                    highlighted: hovered,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  double _socketWidth(double available, int count) {
    // Для пяти поддержек и места добавления формируем две равные строки.

    final capacity = (available / (compact ? 124 : 80)).floor().clamp(1, count);
    final rows = (count / capacity).ceil();
    final columns = (count / rows).ceil();
    return (available / columns).clamp(0.0, compact ? 190.0 : 112.0);
  }

  Widget _socket(int index, double width) {
    final draft = state.gems[index];
    return _target(
      index,
      (hovered) => DraggableGem(
        data: (
          gem: draft.gem,
          draftKey: draft.key,
          groupId: editor.groupId,
          sourceIndex: draft.sourceIndex,
        ),
        saving: state.saving || !draft.gem.support,
        repository: editor.repository,
        child: SizedBox(
          key: ValueKey('gem-socket-${draft.key}'),
          width: width,
          child: InkWell(
            onTap: () => editor.selectGem(draft.key),
            borderRadius: BorderRadius.circular(12),
            child: _content(index, draft, hovered),
          ),
        ),
      ),
    );
  }

  Widget _content(int index, GemDraft draft, bool hovered) {
    final icon = GemMedallion(
      size: compact ? 40 : (index == 0 ? 70 : 50),
      highlighted: hovered || state.selectedKey == draft.key,
      enabled: draft.enabled,
      id: draft.gem.id,
      repository: editor.repository,
      level: int.tryParse(draft.level) ?? 1,
      quality: int.tryParse(draft.quality) ?? 0,
    );
    final name = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: AppText(
        draft.gem.name,
        game: true,
        maxLines: compact ? 3 : 2,
        overflow: TextOverflow.ellipsis,
        textAlign: compact ? TextAlign.start : TextAlign.center,
        style: const TextStyle(fontSize: 11),
      ),
    );
    if (compact)
      return Row(
        children: [
          icon,
          Expanded(child: name),
        ],
      );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [icon, const SizedBox(height: 7), name],
    );
  }

  Widget _target(int index, Widget Function(bool hovered) child) =>
      GemSocketTarget(editor: editor, index: index, builder: child);
}

class GemSocketTarget extends StatelessWidget {
  const GemSocketTarget({
    super.key,
    required this.editor,
    required this.index,
    required this.builder,
  });
  final SkillGroupCubit editor;
  final int index;
  final Widget Function(bool hovered) builder;
  @override
  Widget build(BuildContext context) => DragTarget<GemDrag>(
    onWillAcceptWithDetails: (details) => switch (details.data.draftKey) {
      final int key => editor.canMoveSupport(key, index),
      null => editor.accepts(details.data.gem, index),
    },
    onAcceptWithDetails: (details) {
      final data = details.data;
      if (data.draftKey case final int key) {
        editor.move(key, index);
      } else {
        editor.insert(data.gem, index);
      }
    },
    builder: (_, candidates, _) => builder(candidates.isNotEmpty),
  );
}
