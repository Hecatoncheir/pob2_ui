import 'dart:ui' show AppExitResponse;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/condition_definition.dart';
import '../domain/encounter_settings.dart';
import 'condition_editor_cubit.dart';
import 'core/app_text.dart';
import 'core/motion.dart';
import 'core/spark_theme.dart';
import 'opponent_picker.dart';
import 'workshop_cubit.dart';

Future<void> showConditionEditor(
  BuildContext context,
  WorkshopCubit model,
  ConditionDefinition definition,
) => sparkDialog<void>(
  context,
  _ConditionDialog(model, definition),
  barrierDismissible: false,
);

class _ConditionDialog extends StatefulWidget {
  const _ConditionDialog(this.model, this.definition);
  final WorkshopCubit model;
  final ConditionDefinition definition;
  @override
  State<_ConditionDialog> createState() => _ConditionDialogState();
}

class _ConditionDialogState extends State<_ConditionDialog> {
  late final AppLifecycleListener exitListener;
  late final editor = ConditionEditorCubit(
    widget.definition,
    widget.model.state.report!.config[widget.definition.id] ??
        widget.model.state.report!.modeSelection(widget.definition.id),
    widget.model.conditionEditorCommit(),
  );
  late final text = TextEditingController(text: editor.state.text);
  @override
  void initState() {
    super.initState();
    exitListener = AppLifecycleListener(
      onExitRequested: () async =>
          editor.mayExit() ? AppExitResponse.exit : AppExitResponse.cancel,
    );
  }

  @override
  void dispose() {
    exitListener.dispose();
    text.dispose();
    editor.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<ConditionEditorCubit, ConditionEditorState>(
        bloc: editor,
        builder: (context, state) => PopScope(
          canPop: !state.saving,
          child: AlertDialog(
            title: AppText(widget.definition.label, game: true),
            content: SizedBox(
              width: 460,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_help(widget.definition.id) case final help?)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: AppText(help),
                      ),
                    _field(state),
                    if (state.error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 14),
                        child: AppText(
                          state.error!,
                          style: TextStyle(color: Spark.of(context).danger),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            actions: [
              if (widget.model.state.report!.config.containsKey(
                widget.definition.id,
              ))
                TextButton(
                  key: const Key('condition-reset'),
                  onPressed: state.saving ? null : () => _save(reset: true),
                  child: const AppText('Сбросить'),
                ),
              TextButton(
                onPressed: state.saving ? null : () => Navigator.pop(context),
                child: const AppText('Отмена'),
              ),
              FilledButton(
                key: const Key('condition-save'),
                onPressed: state.saving || !widget.definition.editable
                    ? null
                    : _save,
                child: AppText(
                  state.saving ? 'Расчёт…' : 'Применить и рассчитать',
                ),
              ),
            ],
          ),
        ),
      );
  String? _help(String id) => switch (id) {
    'iceCrystalDelay' || 'iceCrystalSelf' => 'Отсчёт начинается после сотворения Стены льда. Пустое поле исключает взрывы. Ноль означает мгновенное разрушение. В первые 0,5 с действует штраф 80%, если кристаллы разрушил противник.',
    'combatMode' => 'В начале боя имеющийся щит полон, недавних ударов нет. В процессе боя укажите начальный щит, интервал и урон входящих попаданий. Динамика щита доступна для ротации чар молнии. В ручном режиме состояние задаётся отдельно. Смена режима сохраняет введённые значения.',
    'useEnemyArmour' || 'enemyArmour' => 'По умолчанию броня зависит от уровня цели. Автоматический уровень ограничен 85-м. Введённое количество брони имеет приоритет, в том числе ноль. Броня снижает физический урон каждого попадания максимум на 75%.',
    'enemyArmourBreak' => 'Укажите, сколько брони разрушено к началу боя. При достижении исходной брони выше нуля включается полное разрушение.',
    'enemyArmourBreakRemaining' => 'Оставшееся время уже наложенного эффекта. Без этого значения начальное разрушение сохраняется весь бой, а при наличии умений разрушения действует их обычный срок.',
    'enemyBrokenArmour' || 'enemySunderedArmour' => 'Полное разрушение брони увеличивает физический урон от попаданий на 25%. Расколотая броня добавляет ещё 25% и требует полного разрушения.',
    'enemyPhysicalReduction' => 'Заданный процент, включая ноль, заменяет оценку снижения урона по броне. Бонус за полное разрушение учитывается отдельно.',
    'battleScenario'
        when widget.model.state.report!.raw.containsKey('configPlaceholders') =>
      'Базовые условия задают дистанцию 2 м и кувырок 0,75 с. В начале боя ярость, ожидание критического удара и время поддержания равны нулю. Введённые значения имеют приоритет. Чтобы отключить подстановку, выберите «Пользовательский». Пороги цели настраиваются отдельно.',
    'thresholdMode' => 'Движок оценивает только незаданные пороги. Каждый порог можно задать вручную. Сброс значения возвращает оценку, а режим «Только ручные значения» отключает её.',
    'freezeThreshold' ||
    'enemyHeavyStunThreshold' ||
    'enemyAilmentThreshold' ||
    'electrocutionThreshold' => widget.model.state.report!.thresholdLabel(id),
    _ => widget.model.state.report!.baselineLabel(id),
  };

  Widget _field(ConditionEditorState state) => switch (widget.definition.type) {
    'check'
        when const {
          'useEnemyArmour',
          'hitRecently',
          'fullEnergyShield',
          'hasEnergyShield',
        }.contains(widget.definition.id) =>
      SegmentedButton<bool>(
        segments: const [
          ButtonSegment(value: true, label: AppText('Да')),
          ButtonSegment(value: false, label: AppText('Нет')),
        ],
        emptySelectionAllowed: true,
        selected: {if (state.selection case final bool v) v},
        onSelectionChanged: state.saving
            ? null
            : (values) => editor.select(values.firstOrNull),
      ),
    'check' => SwitchListTile(
      key: const Key('condition-toggle'),
      title: const AppText('Включено'),
      contentPadding: EdgeInsets.zero,
      value: state.selection == true,
      onChanged: state.saving ? null : editor.select,
    ),
    'list' when widget.definition.id == 'enemyProfile' => OpponentPicker(
      choices: widget.definition.choices,
      value: state.selection,
      onSelect: state.saving ? null : editor.select,
    ),
    'list' => DropdownButtonFormField<Object>(
      key: const Key('condition-choice'),
      initialValue: state.selection,
      isExpanded: true,
      hint: const AppText('Выберите значение'),
      items: widget.definition.choices
          .map(
            (choice) => DropdownMenuItem<Object>(
              value: choice['value'],
              child: AppText(
                '${choice['label']}',
                game: true,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          )
          .toList(),
      onChanged: state.saving ? null : editor.select,
    ),
    _ => _textField(state),
  };

  Widget _textField(ConditionEditorState state) => TextField(
    key: const Key('condition-value'),
    controller: text,
    enabled: !state.saving && widget.definition.editable,
    minLines: widget.definition.type == 'text' ? 4 : 1,
    maxLines: widget.definition.type == 'text' ? 8 : 1,
    onChanged: editor.text,
    keyboardType: widget.definition.type == 'text'
        ? TextInputType.multiline
        : const TextInputType.numberWithOptions(decimal: true, signed: true),
    decoration: const InputDecoration(label: AppText('Значение')),
  );
  Future<void> _save({bool reset = false}) async {
    FocusScope.of(context).unfocus();
    if (await editor.save(reset: reset) && mounted) Navigator.pop(context);
  }
}
