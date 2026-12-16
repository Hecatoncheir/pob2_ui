import 'dart:math' as math;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../data/mcp_error_message.dart';
import '../domain/build_report.dart';
import '../domain/library_entry.dart';
import 'build_charts.dart';
import 'core/app_text.dart';
import 'core/markdown_label.dart';
import 'core/motion.dart';
import 'core/spark_theme.dart';
import 'workshop_cubit.dart';

class LibraryChartButton extends StatelessWidget {
  const LibraryChartButton(this.model, this.entries, {super.key});
  final WorkshopCubit model;
  final List<LibraryEntry> entries;

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    onPressed: entries.length < 2 || model.state.busy
        ? null
        : () => sparkDialog<void>(
            context,
            BlocProvider(
              create: (_) => _ChartCubit(model, entries),
              child: const _LibraryChartDialog(),
            ),
          ),
    icon: const Icon(Icons.scatter_plot_outlined, size: 17),
    label: const AppText('Урон и защита'),
  );
}

typedef LibraryPoint = ({String name, num? dps, num? health, String? note});
typedef _ChartState = ({
  String base,
  List<LibraryPoint> rows,
  bool busy,
  int selected,
});

class _ChartCubit extends Cubit<_ChartState> {
  _ChartCubit(this.model, this.entries)
    : super((
        base:
            entries
                .where((e) => e.id == model.state.library.activeId)
                .firstOrNull
                ?.id ??
            entries.first.id,
        rows: const [],
        busy: false,
        selected: 0,
      ));
  final WorkshopCubit model;
  final List<LibraryEntry> entries;

  void changeBase(String? id) {
    if (id == null || state.busy) return;
    emit((base: id, rows: const [], busy: false, selected: 0));
  }

  void select(int i) =>
      emit((base: state.base, rows: state.rows, busy: state.busy, selected: i));

  Future<void> calculate() async {
    if (state.busy) return;
    final base = entries.firstWhere((e) => e.id == state.base);
    final session = model.libraryChartSession();
    emit((base: base.id, rows: const [], busy: true, selected: 0));
    try {
      final first = await _read(base, session.start);
      if (!first) return;
      for (final entry in entries.where((e) => e.id != base.id)) {
        if (isClosed) return;
        await _read(entry, session.calculate);
      }
    } finally {
      await session.close();
      if (!isClosed)
        emit((
          base: base.id,
          rows: state.rows,
          busy: false,
          selected: state.selected,
        ));
    }
  }

  Future<bool> _read(
    LibraryEntry entry,
    Future<BuildReport> Function(String) calculate,
  ) async {
    try {
      final report = await calculate(await model.library.read(entry.id));
      final stats = report.auditStats;
      final dps = stats['FullDPS'];
      final hp = stats['EffectiveHitPool'];
      final note = dps == null || hp == null
          ? 'Неполный расчёт'
          : report.warnings.isNotEmpty
          ? 'Есть предупреждения'
          : null;
      _append((name: entry.title, dps: dps, health: hp, note: note));
      return true;
    } catch (e) {
      _append((
        name: entry.title,
        dps: null,
        health: null,
        note: mcpErrorMessage(e),
      ));
      return false;
    }
  }

  void _append(LibraryPoint row) {
    if (isClosed) return;
    emit((
      base: state.base,
      rows: [...state.rows, row],
      busy: true,
      selected: state.selected,
    ));
  }
}

class _LibraryChartDialog extends StatelessWidget {
  const _LibraryChartDialog();

  @override
  Widget build(BuildContext context) => BlocBuilder<_ChartCubit, _ChartState>(
    builder: (context, state) {
      final model = context.read<_ChartCubit>();
      final total = model.entries.length;
      return Dialog(
        insetPadding: const EdgeInsets.all(14),
        child: SizedBox(
          width: 720,
          height: 670,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: AppText(
                        'Урон и защита',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Закрыть',
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const AppText(
                  'Сохранённые сборки из результатов поиска. Условия боя берутся из выбранной сборки.',
                ),
                DropdownButton<String>(
                  isExpanded: true,
                  value: state.base,
                  onChanged: state.busy ? null : model.changeBase,
                  items: [
                    for (final e in model.entries)
                      DropdownMenuItem(
                        value: e.id,
                        child: MarkdownLabel(
                          e.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                ),
                FilledButton(
                  onPressed: state.busy ? null : model.calculate,
                  child: AppText(
                    state.busy
                        ? 'Рассчитано ${state.rows.length} из $total'
                        : 'Рассчитать сборки · $total',
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    child: LibraryScatter(
                      state.rows,
                      state.selected,
                      model.select,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class LibraryScatter extends StatelessWidget {
  const LibraryScatter(this.rows, this.selected, this.select, {super.key});
  final List<LibraryPoint> rows;
  final int selected;
  final ValueChanged<int> select;

  @override
  Widget build(BuildContext context) {
    final valid = rows.where((r) => r.dps != null && r.health != null);
    final high = valid.fold<num>(1, (a, r) => math.max(a, r.health!));
    final peak = valid.fold<num>(1, (a, r) => math.max(a, r.dps!));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        if (valid.isNotEmpty) ...[
          AppText(
            'Эффективное здоровье · ${formatStat(high)}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          LayoutBuilder(
            builder: (context, box) => SizedBox(
              height: 208,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(painter: _Grid(Spark.of(context).line)),
                  ),
                  for (final (i, row) in rows.indexed)
                    if (row.health != null && row.dps != null && i != selected)
                      _point(context, box.maxWidth, high, peak, i),
                  if (rows[selected].health != null &&
                      rows[selected].dps != null)
                    _point(context, box.maxWidth, high, peak, selected),
                ],
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const AppText('0'),
              AppText(
                'DPS ротации · ${formatStat(peak)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ],
        for (final (i, row) in rows.indexed)
          ListTile(
            selected: selected == i,
            selectedTileColor: chartColor(context, i).withValues(alpha: .09),
            onTap: () => select(i),
            leading: _badge(context, i),
            title: MarkdownLabel(row.name),
            subtitle: AppText(_detail(row)),
          ),
      ],
    );
  }

  String _detail(LibraryPoint row) => [
    'DPS ${formatStat(row.dps)}',
    'Эфф. здоровье ${formatStat(row.health)}',
    ?row.note,
  ].join(' · ');

  Widget _point(
    BuildContext context,
    double width,
    num high,
    num peak,
    int i,
  ) => Positioned(
    left: (width - 26) * rows[i].dps! / peak,
    bottom: 182 * rows[i].health! / high,
    child: Tooltip(
      message: '${plainMarkdownLabel(rows[i].name)}\n${_detail(rows[i])}',
      child: InkWell(onTap: () => select(i), child: _badge(context, i)),
    ),
  );

  Widget _badge(BuildContext context, int i) => Container(
    width: 26,
    height: 26,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: chartColor(context, i),
      border: i == selected
          ? Border.all(color: Spark.of(context).ink, width: 2)
          : null,
    ),
    alignment: Alignment.center,
    child: FittedBox(
      child: AppText(
        '${i + 1}',
        style: TextStyle(
          color: Spark.of(context).surface,
          fontWeight: FontWeight.w800,
        ),
      ),
    ),
  );
}

class _Grid extends CustomPainter {
  _Grid(this.line);
  final Color line;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = line;
    final rect = (Offset.zero & size).deflate(13);
    for (var i = 0; i <= 4; i++) {
      final x = rect.left + rect.width * i / 4;
      final y = rect.top + rect.height * i / 4;
      canvas.drawLine(Offset(x, rect.top), Offset(x, rect.bottom), paint);
      canvas.drawLine(Offset(rect.left, y), Offset(rect.right, y), paint);
    }
  }

  @override
  bool shouldRepaint(_Grid old) => old.line != line;
}
