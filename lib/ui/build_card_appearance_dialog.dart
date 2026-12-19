import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/build_card_appearance.dart';
import '../domain/library_entry.dart';
import 'build_card_palette.dart';
import 'core/app_text.dart';
import 'core/motion.dart';
import 'core/panels.dart';
import 'core/spark_art.dart';
import 'core/spark_theme.dart';
import 'workshop_cubit.dart';
import 'workshop_state.dart';

typedef BuildCardEdit = ({String? title, BuildCardAppearance appearance});

Future<BuildCardEdit?> showBuildCardAppearance(
  BuildContext context,
  WorkshopCubit model,
  LibraryEntry entry,
) => sparkDialog<BuildCardEdit>(
  context,
  _BuildCardAppearanceDialog(model: model, entry: entry),
);

class _BuildCardAppearanceDialog extends StatefulWidget {
  const _BuildCardAppearanceDialog({required this.model, required this.entry});

  final WorkshopCubit model;
  final LibraryEntry entry;

  @override
  State<_BuildCardAppearanceDialog> createState() =>
      _BuildCardAppearanceDialogState();
}

class _BuildCardAppearanceDialogState
    extends State<_BuildCardAppearanceDialog> {
  late BuildCardAppearance _appearance = widget.entry.appearance;
  late final _title = TextEditingController(text: widget.entry.title);

  String? get _newTitle {
    final title = _title.text.trim();
    return _title.text == widget.entry.title || title == widget.entry.title
        ? null
        : title;
  }

  bool get _changed =>
      _newTitle != '' &&
      (_newTitle != null || _appearance != widget.entry.appearance);

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  void _save() {
    if (!_changed || widget.model.state.busy) return;
    Navigator.of(context).pop((title: _newTitle, appearance: _appearance));
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const AppText('Оформление карточки'),
    scrollable: true,
    content: SizedBox(
      width: 420,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          _preview(),
          const SizedBox(height: 20),
          const AppText('Иконка'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: BuildCardIcon.values.map(_iconChoice).toList(),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              const AppText('Цвет подсветки'),
              AppText(
                _appearance.color.label,
                style: TextStyle(color: Spark.of(context).muted),
              ),
            ],
          ),
          const SizedBox(height: 8),
          BuildCardPalette(
            selected: _appearance.color,
            keyPrefix: 'build-color',
            showLegacy: widget.entry.appearance.color == BuildCardColor.teal,
            onSelected: (color) => setState(() {
              _appearance = BuildCardAppearance(
                icon: _appearance.icon,
                color: color,
              );
            }),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const AppText('Отмена'),
      ),
      BlocSelector<WorkshopCubit, WorkshopState, bool>(
        bloc: widget.model,
        selector: (state) => state.busy,
        builder: (context, busy) => FilledButton(
          onPressed: busy || !_changed ? null : _save,
          child: const AppText('Сохранить'),
        ),
      ),
    ],
  );

  Widget _preview() => SurfacePanel(
    accent: _appearance.color.accent,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    child: Row(
      children: [
        SizedBox(
          width: 40,
          height: 40,
          child: Center(child: BuildCardIconArt(_appearance, size: 36)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: TextField(
            key: const Key('card-build-title'),
            controller: _title,
            maxLength: 80,
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _save(),
            decoration: const InputDecoration(
              label: AppText('Название сборки'),
              counterText: '',
              isDense: true,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _iconChoice(BuildCardIcon icon) => ChoiceChip(
    key: ValueKey('build-icon-${icon.name}'),
    avatar: BuildCardIconArt(BuildCardAppearance(icon: icon), size: 18),
    label: AppText(icon.label),
    selected: _appearance.icon == icon,
    onSelected: (_) => setState(() {
      _appearance = BuildCardAppearance(icon: icon, color: _appearance.color);
    }),
  );
}

class BuildCardIconArt extends StatelessWidget {
  const BuildCardIconArt(this.appearance, {super.key, required this.size});

  final BuildCardAppearance appearance;
  final double size;

  @override
  Widget build(BuildContext context) {
    final ink = Spark.of(context).ink;
    final accent = appearance.color.accent;
    final color = accent == null
        ? ink
        : Color.alphaBlend(accent.withValues(alpha: .65), ink);
    return switch (appearance.icon) {
      BuildCardIcon.gem => SparkArt(
        size > 24 ? 'illustrations/gem' : 'icons/gem',
        width: size,
        color: color,
      ),
      BuildCardIcon.sword => SparkArt('icons/sword', width: size, color: color),
      BuildCardIcon.shield => SparkArt(
        'icons/shield',
        width: size,
        color: color,
      ),
      BuildCardIcon.bow => Icon(
        Icons.gps_fixed_rounded,
        size: size,
        color: color,
      ),
      BuildCardIcon.fire => Icon(
        Icons.local_fire_department_outlined,
        size: size,
        color: color,
      ),
      BuildCardIcon.frost => Icon(
        Icons.ac_unit_rounded,
        size: size,
        color: color,
      ),
      BuildCardIcon.lightning => Icon(
        Icons.bolt_rounded,
        size: size,
        color: color,
      ),
      BuildCardIcon.minion => Icon(
        Icons.pets_outlined,
        size: size,
        color: color,
      ),
    };
  }
}

extension BuildCardIconLabel on BuildCardIcon {
  String get label => switch (this) {
    BuildCardIcon.gem => 'Самоцвет',
    BuildCardIcon.sword => 'Меч',
    BuildCardIcon.shield => 'Щит',
    BuildCardIcon.bow => 'Стрельба',
    BuildCardIcon.fire => 'Огонь',
    BuildCardIcon.frost => 'Холод',
    BuildCardIcon.lightning => 'Молния',
    BuildCardIcon.minion => 'Приспешник',
  };
}
