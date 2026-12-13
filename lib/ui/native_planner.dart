import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../data/native_calculator.dart';
import '../domain/native_plan.dart';
import 'core/spark_theme.dart';
import 'native_plan_cubit.dart';
import 'resistance_table.dart';
import 'resource_table.dart';
import 'character_tables.dart';

part 'native_inputs.dart';
part 'native_results.dart';

class NativePlannerButton extends StatelessWidget {
  const NativePlannerButton({super.key});
  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    onPressed: () => Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const NativePlanner())),
    icon: const Icon(Icons.calculate_outlined, size: 18),
    label: const Text('Автономный расчёт'),
  );
}

class NativePlanner extends StatelessWidget {
  const NativePlanner({super.key, this.engine = const NativeEngine()});
  final NativeCalculator engine;
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => NativePlanCubit(engine)..calculate(examplePlan),
    child: BlocBuilder<NativePlanCubit, NativeState>(
      builder: (context, state) => Scaffold(
        appBar: AppBar(
          backgroundColor: Spark.of(context).paper,
          title: const Text('Автономный расчёт'),
          actions: [
            IconButton(
              tooltip: 'Новый план',
              icon: const Icon(Icons.note_add_outlined),
              onPressed: state.busy
                  ? null
                  : () => context.read<NativePlanCubit>().calculate({
                      'version': 1,
                      'class': state.plan['class'],
                      'targets': <int>[],
                    }, replace: true),
            ),
            IconButton(
              tooltip: 'Пример Воина',
              icon: const Icon(Icons.lightbulb_outline),
              onPressed: state.busy
                  ? null
                  : () => context.read<NativePlanCubit>().calculate(
                      examplePlan,
                      replace: true,
                    ),
            ),
            IconButton(
              tooltip: 'Открыть план JSON',
              onPressed: state.busy ? null : () => _open(context),
              icon: const Icon(Icons.folder_open_outlined),
            ),
            IconButton(
              tooltip: 'Сохранить план JSON',
              onPressed: state.ready ? () => _save(context, state.plan) : null,
              icon: const Icon(Icons.save_outlined),
            ),
            const SizedBox(width: 16),
          ],
        ),
        body: ListView(
          key: ValueKey(state.revision),
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
          children: [
            _Summary(state),
            const SizedBox(height: 14),
            if (state.error case final message?)
              _Problem(message, state)
            else
              const SizedBox.shrink(),
            LayoutBuilder(
              builder: (_, constraints) => _body(state, constraints.maxWidth),
            ),
            const SizedBox(height: 18),
            const Text(
              'Версия 2 использует официальное дерево GGG. Перенесите из клиента исходные значения до прибавок дерева. Расчёт учитывает одно попадание за применение без защиты цели, перезарядки и периодического урона.',
            ),
            const SizedBox(height: 6),
            const Text(
              'Данные дерева © Grinding Gear Games. GGG не связана с приложением и не выступает в его поддержку.',
            ),
          ],
        ),
      ),
    ),
  );

  Widget _body(NativeState state, double width) {
    final inputs = Column(
      children: [_Targets(state), const SizedBox(height: 14), _Inputs(state)],
    );
    final report = _Report(state);
    if (width < 900)
      return Column(children: [inputs, const SizedBox(height: 14), report]);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 11, child: inputs),
        const SizedBox(width: 16),
        Expanded(flex: 10, child: report),
      ],
    );
  }

  Future<void> _open(BuildContext context) async {
    final model = context.read<NativePlanCubit>();
    try {
      final plan = await NativePlanFiles().open();
      if (plan != null && !model.isClosed)
        await model.calculate(plan, replace: true);
    } on Exception catch (error) {
      if (context.mounted)
        _notify(context, 'Не удалось прочитать план. $error');
    }
  }

  Future<void> _save(BuildContext context, PlanJson plan) async {
    try {
      final path = await NativePlanFiles().save(plan);
      if (context.mounted && path != null)
        _notify(context, 'План сохранён в $path');
    } on Exception catch (error) {
      if (context.mounted)
        _notify(context, 'Не удалось сохранить план. $error');
    }
  }

  void _notify(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}

class _Problem extends StatelessWidget {
  const _Problem(this.message, this.state);
  final String message;
  final NativeState state;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      children: [
        Expanded(
          child: Text(
            message,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
        TextButton(
          onPressed: () =>
              context.read<NativePlanCubit>().calculate(state.plan),
          child: const Text('Повторить'),
        ),
      ],
    ),
  );
}

class _Section extends StatelessWidget {
  const _Section(this.title, this.children);
  final String title;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      border: Border.all(color: Spark.of(context).line),
      color: Spark.of(context).surface,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Material(
      type: MaterialType.transparency,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    ),
  );
}

String _number(Object? n) {
  if (n is! num) return '—';
  return n
      .toStringAsFixed(2)
      .replaceFirst(RegExp(r'\.?0+$'), '')
      .replaceFirst('.', ',');
}
