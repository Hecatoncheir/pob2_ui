import 'package:material_ui/material_ui.dart';

import '../domain/build_report.dart';
import 'core/app_text.dart';

class OpponentPicker extends StatefulWidget {
  const OpponentPicker({
    super.key,
    required this.choices,
    required this.value,
    required this.onSelect,
  });
  final List<JsonMap> choices;
  final Object? value;
  final ValueChanged<Object?>? onSelect;
  @override
  State<OpponentPicker> createState() => _OpponentPickerState();
}

class _OpponentPickerState extends State<OpponentPicker> {
  String query = '';
  String kind = '';
  bool _matches(JsonMap row) {
    if (kind.isNotEmpty && row['kind'] != kind) return false;
    return '${row["label"]} ${row["name"]} ${row["value"]}'
        .toLowerCase()
        .contains(query);
  }

  @override
  Widget build(BuildContext context) {
    final rows = widget.choices.where(_matches).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          key: const Key('opponent-query'),
          onChanged: (v) => setState(() => query = v.trim().toLowerCase()),
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search),
            hint: AppText('Имя противника или ID GGG'),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          children: [
            for (final e in const {
              '': 'Все',
              'mapBoss': 'Боссы карт',
              'pinnacle': 'Вершинные',
            }.entries)
              ChoiceChip(
                label: AppText(e.value),
                selected: kind == e.key,
                onSelected: (_) => setState(() => kind = e.key),
              ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: (MediaQuery.sizeOf(context).height * .34).clamp(128, 340),
          child: rows.isEmpty
              ? const Center(child: AppText('Противники не найдены'))
              : ListView.builder(
                  key: ValueKey((kind, query)),
                  itemCount: rows.length,
                  itemBuilder: (_, index) => _entry(rows[index]),
                ),
        ),
        const SizedBox(height: 10),
        const AppText(
          'Уровень, запас здоровья и пороги задаются отдельно. У разных форм босса могут быть разные идентификаторы.',
          style: TextStyle(fontSize: 12),
        ),
      ],
    );
  }

  Widget _entry(JsonMap row) {
    final id = row['value'] as String;
    final selected = widget.value == id;
    return ListTile(
      key: ValueKey('enemy-$id'),
      selected: selected,
      title: AppText('${row["label"]}'),
      contentPadding: const EdgeInsets.symmetric(horizontal: 6),
      subtitle: row['name'] == null
          ? null
          : Text(
              id.replaceFirst('Metadata/Monsters/', ''),
              style: const TextStyle(fontSize: 11),
            ),
      trailing: selected ? const Icon(Icons.check) : null,
      onTap: widget.onSelect == null ? null : () => widget.onSelect!(id),
    );
  }
}
