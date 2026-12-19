import 'package:material_ui/material_ui.dart';

import '../domain/build_card_appearance.dart';
import 'core/app_text.dart';
import 'core/ui_translation.dart';

extension BuildCardAccent on BuildCardColor {
  Color? get accent => switch (argb) {
    final value? => Color(value),
    null => null,
  };
}

class BuildCardPalette extends StatelessWidget {
  const BuildCardPalette({
    super.key,
    required this.selected,
    required this.onSelected,
    required this.keyPrefix,
    this.showLegacy = false,
    this.onClear,
  });

  final BuildCardColor? selected;
  final ValueChanged<BuildCardColor> onSelected;
  final String keyPrefix;
  final bool showLegacy;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    const gap = 4.0;
    const columns = 9;
    const size = 32.0;
    return Wrap(
      spacing: 12,
      runSpacing: 6,
      children: [
        SizedBox(
          width: columns * size + (columns - 1) * gap,
          child: Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              for (final color in BuildCardColor.palette)
                _swatch(context, color, size),
            ],
          ),
        ),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (onClear case final clear?)
              ChoiceChip(
                key: ValueKey('$keyPrefix-all'),
                label: const AppText('Все'),
                showCheckmark: false,
                selected: selected == null,
                onSelected: (_) => clear(),
              ),
            ChoiceChip(
              key: ValueKey('$keyPrefix-none'),
              label: const AppText('Без подсветки'),
              selected: selected == BuildCardColor.none,
              onSelected: (_) => onSelected(BuildCardColor.none),
            ),
            if (showLegacy || selected == BuildCardColor.teal)
              _swatch(context, BuildCardColor.teal, size),
          ],
        ),
      ],
    );
  }

  Widget _swatch(BuildContext context, BuildCardColor color, double size) {
    final theme = Theme.of(context).colorScheme;
    final fill = color.accent!;
    final active = selected == color;
    final label = translateUi(context, color.label);
    final foreground =
        ThemeData.estimateBrightnessForColor(fill) == Brightness.dark
        ? Colors.white
        : Colors.black;
    return Tooltip(
      key: ValueKey('$keyPrefix-${color.name}'),
      message: label,
      excludeFromSemantics: true,
      child: Semantics(
        label: label,
        button: true,
        selected: active,
        child: Material(
          color: fill,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(3),
            side: BorderSide(
              color: active ? theme.onSurface : theme.outlineVariant,
              width: active ? 2 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => onSelected(color),
            child: SizedBox.square(
              dimension: size,
              child: active
                  ? Icon(Icons.check_rounded, color: foreground, size: 18)
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}
