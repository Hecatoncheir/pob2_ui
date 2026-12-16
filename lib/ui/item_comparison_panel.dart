import 'package:material_ui/material_ui.dart';

import '../domain/build_report.dart';
import '../domain/equipment_item.dart';
import '../domain/item_comparison.dart';
import 'comparison_bar.dart';
import 'core/app_text.dart';
import 'core/panels.dart';
import 'core/pob_text.dart';

const _important = {
  'FullDPS',
  'EffectiveHitPool',
  'Spirit',
  'TotalDPS',
  'Life',
  'Mana',
  'EnergyShield',
  'Armour',
  'Evasion',
  'FireResist',
  'ColdResist',
  'LightningResist',
  'ChaosResist',
};

class ItemComparisonPanel extends StatelessWidget {
  const ItemComparisonPanel(this.comparison, {super.key});
  final ItemComparison comparison;

  @override
  Widget build(BuildContext context) => SurfacePanel(
    padding: const EdgeInsets.all(14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AppText(
          'Примерка',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
        const SizedBox(height: 12),
        if (comparison.reason case final reason?)
          AppText(reason)
        else ...[
          const Row(
            children: [
              Expanded(
                flex: 3,
                child: AppText('Показатель', style: TextStyle(fontSize: 12)),
              ),
              Expanded(
                flex: 2,
                child: AppText(
                  'Было',
                  textAlign: TextAlign.end,
                  style: TextStyle(fontSize: 12),
                ),
              ),
              Expanded(
                flex: 2,
                child: AppText(
                  'Стало',
                  textAlign: TextAlign.end,
                  style: TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),
          const Divider(height: 20),
          for (final row in comparison.rows.where(_visible)) _row(row),
          for (final warning in comparison.warnings)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: PoBText('^1$warning', size: 12),
            ),
          if (!comparison.rows.any(_changed))
            const Padding(
              padding: EdgeInsets.only(top: 10),
              child: AppText('Показатели не изменятся'),
            ),
          const SizedBox(height: 10),
          const AppText(
            'Сборка изменится после нажатия «Применить»',
            style: TextStyle(fontSize: 11),
          ),
        ],
      ],
    ),
  );

  bool _changed(ItemComparisonRow row) =>
      row.change != null || (row.before == null) != (row.after == null);

  bool _visible(ItemComparisonRow row) =>
      _changed(row) || (row.actor == 'player' && _important.contains(row.id));

  Widget _row(ItemComparisonRow row) => Padding(
    key: ValueKey('comparison-${row.actor}-${row.id}'),
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 3,
              child: AppText(
                row.actor == 'minion' ? 'Приспешник · ${row.label}' : row.label,
                game: true,
                style: const TextStyle(fontSize: 12),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: PoBText(
                row.before ?? '—',
                size: 12,
                textAlign: TextAlign.end,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: PoBText(
                row.after ?? '—',
                size: 12,
                textAlign: TextAlign.end,
              ),
            ),
          ],
        ),
        if (row.change case final change?)
          PoBText(change, size: 12, textAlign: TextAlign.end),
        if (row.change != null && _important.contains(row.id))
          if (row.relativeChange case final ratio?)
            Tooltip(
              message:
                  'Относительное изменение · ${formatStat(ratio * 100, fractionDigits: 1)} % · шкала до 100 %',
              child: ComparisonBar(ratio),
            ),
      ],
    ),
  );
}

class ItemHoverPreview extends StatelessWidget {
  const ItemHoverPreview({
    super.key,
    required this.inspect,
    required this.child,
  });
  final Future<ItemInspection> Function() inspect;
  final Widget child;

  @override
  Widget build(BuildContext context) => Tooltip(
    waitDuration: const Duration(milliseconds: 350),
    ignorePointer: true,
    excludeFromSemantics: true,
    triggerMode: TooltipTriggerMode.manual,
    padding: EdgeInsets.zero,
    decoration: const BoxDecoration(),
    richMessage: WidgetSpan(child: _HoverCard(inspect)),
    child: child,
  );
}

class _HoverCard extends StatefulWidget {
  const _HoverCard(this.inspect);
  final Future<ItemInspection> Function() inspect;

  @override
  State<_HoverCard> createState() => _HoverCardState();
}

class _HoverCardState extends State<_HoverCard> {
  late final result = widget.inspect();

  @override
  Widget build(BuildContext context) => Card(
    child: Container(
      padding: const EdgeInsets.all(14),
      constraints: const BoxConstraints(maxWidth: 340),
      child: FutureBuilder<ItemInspection>(
        future: result,
        builder: (_, snapshot) {
          if (snapshot.hasError) return const AppText('Примерка недоступна');
          final item = snapshot.data;
          if (item == null) return const LinearProgressIndicator();
          if (!item.compatible)
            return const AppText('Предмет не подходит для этой ячейки');
          return _summary(item.comparison);
        },
      ),
    ),
  );

  Widget _summary(ItemComparison? comparison) {
    if (comparison == null) return const AppText('Нет данных для сравнения');
    if (comparison.reason case final reason?) return AppText(reason);
    final rows = comparison.rows.where(
      (r) =>
          r.actor == 'player' &&
          _important.contains(r.id) &&
          r.before != r.after,
    );
    if (rows.isEmpty) return const AppText('Основные показатели без изменений');
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final r in rows.take(8))
          Row(
            children: [
              Expanded(
                child: AppText(
                  r.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Flexible(
                child: AppText(
                  '${cleanPoB(r.before ?? "—")} → ${cleanPoB(r.after ?? "—")}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        if (comparison.warnings.isNotEmpty)
          const AppText('Есть ограничения расчёта'),
      ],
    );
  }
}
