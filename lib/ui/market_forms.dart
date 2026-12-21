import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../domain/build_report.dart';
import '../domain/market_book.dart';
import 'core/app_text.dart';
import 'core/motion.dart';
import 'equipment_presentation.dart';

Future<JsonMap?> marketForm(
  BuildContext context,
  MarketBook book, {
  String? slot,
  String? initial,
}) => sparkDialog<JsonMap>(
  context,
  _Form(book, slot, initial),
  barrierDismissible: false,
);

class _Form extends StatefulWidget {
  const _Form(this.book, this.slot, this.initial);
  final String? initial;
  final MarketBook book;
  final String? slot;
  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  MarketBook get book => widget.book;
  bool get importing => widget.slot != null;
  late String currency = book.currency, goal = book.goal;
  late final inputs = <String, String>{
    if (widget.initial != null) 'raw': widget.initial!,
    'budget': '${book.budget}',
    'rate': '${book.rate}',
    for (final e in book.targets.entries) e.key: '${e.value}',
  };
  String? error;

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: AppText(
      importing
          ? 'Добавить предложения · ${equipmentLabel(widget.slot!)}'
          : 'Бюджет и цели',
    ),
    content: SizedBox(
      width: 610,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (importing) ..._import() else ..._settings(),
            if (error != null)
              AppText(
                error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const AppText('Отмена'),
      ),
      FilledButton(
        key: const Key('market-submit'),
        onPressed: _save,
        child: AppText(importing ? 'Добавить' : 'Сохранить'),
      ),
    ],
  );
  Widget _field(
    String key,
    String label, {
    int lines = 1,
    double width = 180,
  }) => SizedBox(
    width: width,
    child: TextFormField(
      key: ValueKey('market-$key'),
      initialValue: inputs[key],
      minLines: lines,
      maxLines: lines == 1 ? 1 : 14,
      decoration: InputDecoration(label: AppText(label)),
      onChanged: (v) => inputs[key] = v,
    ),
  );
  Widget _currency() => DropdownButton<String>(
    value: currency,
    items: [
      for (final e in marketCurrencies.entries)
        DropdownMenuItem(value: e.key, child: Text(e.value)),
    ],
    onChanged: (v) => setState(() => currency = v!),
  );
  List<Widget> _import() => [
    const AppText(
      'Вставьте текст предмета из игры или Trade2. Для нескольких предложений разделите их строкой ===. Можно вставить массив JSON с полями slot, raw, price и currency.',
    ),
    const SizedBox(height: 14),
    _field('raw', 'Текст предмета', lines: 6, width: double.infinity),
    const SizedBox(height: 14),
    Wrap(
      spacing: 16,
      children: [_field('price', 'Цена за предмет'), _currency()],
    ),
    const AppText(
      'Если в тексте есть ~price или ~b/o с ценой в div или ex, будет использована эта цена.',
    ),
  ];
  List<Widget> _settings() => [
    Wrap(
      spacing: 16,
      runSpacing: 12,
      children: [
        _field('budget', 'Общий бюджет'),
        _currency(),
        _field('rate', 'Сфер ex за 1 div'),
      ],
    ),
    const AppText(
      'Бюджет 0 снимает ограничение. Для разных валют задайте курс или примените его на вкладке «Валюты». При смене валюты введите новый бюджет.',
    ),
    const SizedBox(height: 12),
    DropdownButton<String>(
      value: goal,
      items: [
        for (final e in marketGoals.entries)
          DropdownMenuItem(value: e.key, child: AppText(e.value)),
      ],
      onChanged: (v) => setState(() => goal = v!),
    ),
    const SizedBox(height: 12),
    const AppText(
      'Минимальные значения после замены. Оставьте ненужные поля пустыми.',
    ),
    const SizedBox(height: 12),
    Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [for (final e in marketStats.entries) _field(e.key, e.value)],
    ),
  ];
  void _save() {
    try {
      final args = importing
          ? {
              'items': parseOffers(
                inputs['raw'] ?? '',
                widget.slot!,
                inputs['price'],
                currency,
              ),
            }
          : _config();
      book.change({
        ...args,
        'action': importing ? 'add' : 'configure',
        'bookVersion': book.version,
      }, DateTime.now());
      Navigator.pop(context, args);
    } catch (e) {
      setState(
        () => error = e is FormatException
            ? e.message
            : 'Проверьте формат предложений.',
      );
    }
  }

  JsonMap _config() {
    final targets = {
      for (final key in marketStats.keys)
        if ((inputs[key] ?? '').trim().isNotEmpty)
          key: marketNumber(inputs[key], minimum: -1e12),
    };
    if (goal == 'cost' && targets.isEmpty)
      throw const FormatException(
        'Для минимальной цены укажите хотя бы одну цель.',
      );
    return {
      'budget': marketNumber(inputs['budget']),
      'currency': currency,
      'goal': goal,
      'rate': marketNumber(inputs['rate']),
      'targets': targets,
    };
  }
}

final _price = RegExp(
  r'^.*?~(?:price|b/o)\s+([\d.,]+)\s+(div(?:ine)?|ex(?:alted)?)\s*$',
  caseSensitive: false,
  multiLine: true,
);
List<JsonMap> parseOffers(
  String input,
  String slot,
  String? price,
  String currency,
) {
  final text = input.replaceAll('\r', '').trim();
  if (text.isEmpty) throw const FormatException('Вставьте предмет.');
  if (text.startsWith('[')) {
    final items = jsonRows(jsonDecode(text));
    if (items.isEmpty) throw const FormatException('Пустой список.');
    return items;
  }
  return [
    for (final part in text.split(RegExp(r'^===+$', multiLine: true)))
      _offer(part.trim(), slot, price, currency),
  ];
}

JsonMap _offer(String text, String slot, String? price, String currency) {
  final match = _price.firstMatch(text);
  final raw = text.replaceAll(_price, '').trim();
  if (!raw.contains('\n'))
    throw const FormatException('Нужен полный текст предмета.');
  if (match == null &&
      text.contains(RegExp(r'~(?:price|b/o)', caseSensitive: false))) {
    throw const FormatException(
      'Уточните цену в div или ex и удалите исходную строку цены.',
    );
  }
  if (match != null)
    currency = match[2]!.toLowerCase().startsWith('d') ? 'divine' : 'exalted';
  return {
    'slot': slot,
    'raw': raw,
    'price': marketNumber(match?[1] ?? price),
    'currency': currency,
  };
}
