import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../data/pob_build_document.dart';
import '../data/pob_share_code.dart';
import '../domain/party_effect.dart';
import 'core/app_text.dart';
import 'core/motion.dart';
import 'core/spark_theme.dart';
import 'workshop_cubit.dart';

Future<void> showPartyEffects(
  BuildContext context,
  WorkshopCubit workshop,
) async {
  final editor = workshop.openPartyEditor();
  if (editor == null) return;
  await sparkDialog<void>(context, _PartyEffectsDialog(editor));
}

class _PartyEffectsDialog extends StatefulWidget {
  const _PartyEffectsDialog(this.editor);
  final PartyEditor editor;

  @override
  State<_PartyEffectsDialog> createState() => _PartyEffectsDialogState();
}

class _PartyEffectsDialogState extends State<_PartyEffectsDialog> {
  final _code = TextEditingController();
  late final _aura = TextEditingController(
    text: widget.editor.effects[PartyEffect.aura],
  );
  late final _effects = {...widget.editor.effects};
  late final _selected = widget.editor.effects.keys.toSet();
  String? _error;
  bool _busy = false;

  Map<PartyEffect, String> get _draft => {
    for (final effect in _selected) effect: _effects[effect]!,
  };

  @override
  void dispose() {
    _aura.dispose();
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: AlertDialog(
      title: const AppText('Эффекты союзников'),
      scrollable: true,
      content: SizedBox(
        width: 510,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            const AppText(
              'Введите итоговые свойства ауры по одному на строку, например «+40 to maximum Life». Неучтённые строки появятся в отчёте.',
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('party-aura'),
              controller: _aura,
              enabled: !_busy,
              minLines: 2,
              maxLines: 6,
              decoration: const InputDecoration(
                label: AppText('Свойства ауры'),
              ),
              onChanged: (value) => setState(() {
                _effects[PartyEffect.aura] = value.trim();
                if (value.trim().isEmpty) {
                  _selected.remove(PartyEffect.aura);
                } else {
                  _selected.add(PartyEffect.aura);
                }
              }),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('party-share-code'),
              controller: _code,
              enabled: !_busy,
              onChanged: (_) => setState(() => _error = null),
              decoration: const InputDecoration(label: AppText('Код сборки')),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: OutlinedButton(
                key: const Key('party-read-code'),
                onPressed: _busy || _code.text.trim().isEmpty
                    ? null
                    : _readCode,
                child: const AppText('Прочитать эффекты'),
              ),
            ),
            for (final effect in PartyEffect.values)
              if (_effects.containsKey(effect)) _effectTile(effect),
            if (_error case final error?)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: AppText(
                  error,
                  style: TextStyle(color: Spark.of(context).danger),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: const AppText('Отмена'),
        ),
        FilledButton(
          key: const Key('party-apply'),
          onPressed: _busy || mapEquals(_draft, widget.editor.effects)
              ? null
              : _apply,
          child: const AppText('Применить'),
        ),
      ],
    ),
  );

  Widget _effectTile(PartyEffect effect) => CheckboxListTile(
    key: ValueKey('party-${effect.name}'),
    contentPadding: EdgeInsets.zero,
    value: _selected.contains(effect),
    title: AppText(switch (effect) {
      PartyEffect.memberStats => 'Показатели союзника',
      PartyEffect.aura => 'Ауры',
      PartyEffect.curse => 'Проклятия',
      PartyEffect.warcry => 'Боевые кличи',
      PartyEffect.link => 'Умения связи',
      PartyEffect.enemyConditions => 'Состояния противника',
      PartyEffect.enemyModifiers => 'Модификаторы противника',
    }),
    onChanged: _busy ? null : (enabled) => _toggle(effect, enabled!),
  );

  void _toggle(PartyEffect effect, bool enabled) => setState(() {
    if (enabled) {
      _selected.add(effect);
    } else {
      _selected.remove(effect);
    }
  });

  void _start() => setState(() {
    _busy = true;
    _error = null;
  });

  Future<void> _readCode() async {
    _start();
    try {
      final xml = await decodePobShareCode(_code.text);
      if (!mounted) return;
      final imported = PobBuildDocument(xml).partyEffects(exported: true);
      setState(() {
        _busy = false;
        if (!imported.containsKey(PartyEffect.aura)) {
          _error = 'В коде нет свойств ауры союзника.';
        } else {
          _aura.text = imported[PartyEffect.aura]!;
          _effects[PartyEffect.aura] = _aura.text;
          _selected.add(PartyEffect.aura);
          _code.clear();
        }
      });
    } on FormatException catch (error) {
      if (mounted) _showError(error.message);
    }
  }

  Future<void> _apply() async {
    _start();
    final result = await widget.editor.apply(_draft);
    if (!mounted) return;
    if (result.committed) {
      Navigator.pop(context);
    } else {
      _showError(result.error ?? 'Действие недоступно');
    }
  }

  void _showError(String error) => setState(() {
    _busy = false;
    _error = error;
  });
}
