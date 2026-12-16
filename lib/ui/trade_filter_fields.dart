import 'package:material_ui/material_ui.dart';

import '../domain/trade_search.dart';
import 'core/app_text.dart';
import 'core/panels.dart';
import 'trade_search_cubit.dart';

class TradeFilterFields extends StatelessWidget {
  const TradeFilterFields({
    super.key,
    required this.filter,
    required this.editor,
    required this.busy,
  });
  final TradeFilterDraft filter;
  final TradeSearchCubit editor;
  final bool busy;

  @override
  Widget build(BuildContext context) => SurfacePanel(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    child: LayoutBuilder(
      builder: (context, box) {
        if (filter.stat.options.isNotEmpty)
          return Column(children: [_title(), _options()]);
        if (!filter.stat.numeric) return _title();
        if (box.maxWidth < 540)
          return Column(
            children: [_title(), const SizedBox(height: 8), _bounds()],
          );
        return Row(
          children: [
            Expanded(child: _title()),
            const SizedBox(width: 8),
            SizedBox(width: 274, child: _bounds()),
          ],
        );
      },
    ),
  );

  Widget _title() => Row(
    children: [
      Checkbox(
        key: ValueKey('trade-${filter.stat.id}-enabled'),
        value: filter.enabled,
        semanticLabel: filter.stat.label,
        onChanged: busy
            ? null
            : (value) => editor.edit(filter.stat.id, enabled: value),
      ),
      Expanded(
        child: AppText(
          filter.original ?? filter.stat.label,
          game: true,
          style: const TextStyle(fontSize: 13),
        ),
      ),
      IconButton(
        tooltip: 'Убрать',
        onPressed: busy ? null : () => editor.remove(filter.stat.id),
        icon: const Icon(Icons.close, size: 17),
      ),
    ],
  );

  Widget _bounds() => Row(
    children: [
      Expanded(child: _number('min', 'Минимум', filter.min)),
      const SizedBox(width: 10),
      Expanded(child: _number('max', 'Максимум', filter.max)),
    ],
  );

  Widget _options() => DropdownButtonFormField<String>(
    initialValue: filter.option,
    isExpanded: true,
    decoration: const InputDecoration(label: AppText('Вариант')),
    items: filter.stat.options
        .map(
          (entry) => DropdownMenuItem(
            value: entry.id,
            child: AppText(entry.label, game: true),
          ),
        )
        .toList(),
    onChanged: busy || !filter.enabled
        ? null
        : (value) => editor.edit(filter.stat.id, option: value),
  );

  Widget _number(String kind, String label, String value) => TextFormField(
    key: ValueKey('trade-${filter.stat.id}-$kind'),
    initialValue: value,
    enabled: !busy && filter.enabled,
    keyboardType: const TextInputType.numberWithOptions(
      decimal: true,
      signed: true,
    ),
    decoration: InputDecoration(
      label: AppText(label, maxLines: 1, overflow: TextOverflow.ellipsis),
    ),
    onChanged: (text) => kind == 'min'
        ? editor.edit(filter.stat.id, min: text)
        : editor.edit(filter.stat.id, max: text),
  );
}
