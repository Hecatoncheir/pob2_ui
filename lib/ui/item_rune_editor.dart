import 'package:material_ui/material_ui.dart';

import '../domain/build_report.dart';
import '../domain/equipment_item.dart';
import 'core/app_text.dart';

class ItemRuneEditor extends StatelessWidget {
  const ItemRuneEditor(this.item, this.onChange, {super.key});
  final EquipmentItem item;
  final ValueChanged<String> onChange;

  @override
  Widget build(BuildContext context) {
    final runes = item.runes;
    final limit = runes['limit'] as int? ?? 0;
    final count = (runes['count'] as int? ?? 0).clamp(0, limit);
    final selected = jsonStrings(runes['selected']);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const AppText('Гнёзда для рун'),
              DropdownButton<int>(
                key: const Key('rune-count'),
                value: count,
                items: [
                  for (var n = 0; n <= limit; n++)
                    DropdownMenuItem(value: n, child: Text('$n')),
                ],
                onChanged: (n) {
                  if (n != null) onChange(item.withRunes(n, selected.take(n)));
                },
              ),
            ],
          ),
          for (var i = 0; i < count; i++) _slot(context, i, count, selected),
          if (runes['error'] case final String error when error.isNotEmpty)
            AppText(
              error,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
        ],
      ),
    );
  }

  Widget _slot(
    BuildContext context,
    int index,
    int count,
    List<String> selected,
  ) {
    final choices = jsonRows(item.runes['options']);
    final current = selected.elementAtOrNull(index);
    final choice = choices.where((v) => v['id'] == current).firstOrNull;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DropdownButton<String>(
            key: ValueKey('rune-slot-$index'),
            value: choice?['id'] as String? ?? '',
            isExpanded: true,
            menuMaxHeight: 360,
            items: [
              const DropdownMenuItem(
                value: '',
                child: AppText('Пустое гнездо'),
              ),
              for (final option in choices)
                DropdownMenuItem(
                  value: option['id'] as String,
                  child: Text(
                    '${option["ru"]} · ${option["level"]}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (id) {
              if (id == null) return;
              final updated = List.generate(
                count,
                (n) => selected.elementAtOrNull(n) ?? '',
              );
              updated[index] = id;
              onChange(item.withRunes(count, updated));
            },
          ),
          if (choice != null)
            AppText(
              '${choice["effect"]}',
              game: true,
              style: Theme.of(context).textTheme.bodySmall,
            ),
        ],
      ),
    );
  }
}
