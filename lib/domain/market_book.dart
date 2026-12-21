import 'dart:convert';

import 'build_report.dart';

const marketGoals = {
  'balanced': 'Баланс',
  'damage': 'Урон',
  'defense': 'Защита',
  'cost': 'Минимальная цена',
  'issues': 'Меньше предупреждений',
};
const marketStats = {
  'Life': 'Здоровье',
  'Mana': 'Мана',
  'Spirit': 'Дух',
  'Str': 'Сила',
  'Dex': 'Ловкость',
  'Int': 'Интеллект',
  'Armour': 'Броня',
  'Evasion': 'Уклонение',
  'EnergyShield': 'Энергетический щит',
  'FireResist': 'Огонь, %',
  'ColdResist': 'Холод, %',
  'LightningResist': 'Молния, %',
  'ChaosResist': 'Хаос, %',
  'FullDPS': 'DPS',
  'EffectiveHitPool': 'EHP',
};
const marketCurrencies = {'divine': 'div', 'exalted': 'ex'};
const marketReads = {
  'read',
  'rates',
  'prices',
  'analyze',
  'compare',
  'optimize',
};

num marketNumber(Object? value, {num minimum = 0}) {
  final n = num.tryParse('$value'.trim().replaceAll(',', '.'));
  if (n == null || !n.isFinite || n < minimum || n > 1e12) {
    throw const FormatException('Проверьте числовые значения.');
  }
  return n;
}

String _choice(Object? value, Iterable<String> choices) {
  if (value is String && choices.contains(value)) return value;
  throw const FormatException('Неизвестный вариант.');
}

Map<String, num> _targets(dynamic value) {
  if (value is! JsonMap)
    throw const FormatException('Нужны минимумы характеристик.');
  return Map.unmodifiable({
    for (final e in value.entries)
      _choice(e.key, marketStats.keys): marketNumber(e.value, minimum: -1e12),
  });
}

String _text(dynamic value, int limit) {
  if (value is! String ||
      value.trim().isEmpty ||
      utf8.encode(value).length > limit) {
    throw const FormatException(
      'Проверьте длину текста предмета или название слота.',
    );
  }
  return value.trim();
}

class MarketOffer {
  MarketOffer.fromJson(JsonMap data)
    : id = _text(data['id'], 100),
      slot = _text(data['slot'], 100),
      raw = _text(data['raw'], 65536),
      price = marketNumber(data['price']),
      currency = _choice(data['currency'], marketCurrencies.keys),
      status = _choice(data['status'], const ['offer', 'plan', 'bought']),
      added = DateTime.parse(data['added'] as String).toUtc(),
      bought = data['bought'] == null
          ? null
          : DateTime.parse(data['bought'] as String).toUtc();
  final String id, slot, raw, currency, status;
  final num price;
  final DateTime added;
  final DateTime? bought;

  String get title {
    final lines = const LineSplitter().convert(raw);
    final index = lines.indexWhere(
      (l) => RegExp(r'^(Редкость|Rarity):', caseSensitive: false).hasMatch(l),
    );
    return lines.elementAtOrNull(index + 1) ?? lines.first;
  }

  JsonMap toJson() => {
    'id': id,
    'slot': slot,
    'raw': raw,
    'price': price,
    'currency': currency,
    'status': status,
    'added': added.toIso8601String(),
    if (bought != null) 'bought': bought!.toIso8601String(),
  };
}

class MarketBook {
  MarketBook.fromJson(JsonMap data)
    : version = data['bookVersion'] as int,
      league = _text(data['league'], 256),
      currency = _choice(data['currency'], marketCurrencies.keys),
      goal = _choice(data['goal'], marketGoals.keys),
      budget = marketNumber(data['budget']),
      rate = marketNumber(data['rate']),
      targets = _targets(data['targets']),
      offers = List.unmodifiable(
        (data['items'] as List).map((e) => MarketOffer.fromJson(e as JsonMap)),
      ) {
    if (data['schema'] != 1 ||
        version < 0 ||
        offers.any((e) => (e.status == 'bought') != (e.bought != null)) ||
        pending.length > 50 ||
        offers.map((e) => e.id).toSet().length != offers.length) {
      throw const FormatException('Повреждён список покупок.');
    }
  }
  factory MarketBook.empty(String league) => MarketBook.fromJson({
    'schema': 1,
    'bookVersion': 0,
    'league': league,
    'budget': 0,
    'rate': 0,
    'currency': 'divine',
    'goal': 'balanced',
    'targets': <String, dynamic>{},
    'items': [],
  });
  final int version;
  final String league, currency, goal;
  final num budget, rate;
  final Map<String, num> targets;
  final List<MarketOffer> offers;
  String get unit => marketCurrencies[currency]!;
  Iterable<MarketOffer> get pending =>
      offers.where((o) => o.status != 'bought');
  num? amount(MarketOffer item) {
    if (item.currency == currency || item.price == 0) return item.price;
    if (rate == 0) return null;
    final converted = currency == 'divine'
        ? item.price / rate
        : item.price * rate;
    return converted.isFinite ? converted : null;
  }

  num? total(String status) {
    num total = 0;
    for (final o in offers.where((e) => e.status == status)) {
      final value = amount(o);
      if (value == null) return null;
      total += value;
    }
    return total;
  }

  num? get remaining {
    final spent = total('bought');
    if (budget == 0 || spent == null) return null;
    return (budget - spent).clamp(0, budget);
  }

  JsonMap toJson() => {
    'schema': 1,
    'bookVersion': version,
    'league': league,
    'budget': budget,
    'rate': rate,
    'currency': currency,
    'goal': goal,
    'targets': targets,
    'items': offers.map((e) => e.toJson()).toList(),
  };
  JsonMap summary() => {
    ...toJson(),
    'planned': total('plan'),
    'spent': total('bought'),
    'remaining': remaining,
    'missingRate': offers.any((e) => amount(e) == null),
  };
  JsonMap calculation(bool optimize) {
    if (pending.isEmpty)
      throw const FormatException('Добавьте предложения для сравнения.');
    if (pending.any((e) => amount(e) == null) ||
        (budget > 0 && remaining == null))
      throw const FormatException('Для разных валют укажите курс в бюджете.');
    if (goal == 'cost' && targets.isEmpty)
      throw const FormatException(
        'Задайте хотя бы один минимум для поиска по цене.',
      );
    return {
      'items': [
        for (final o in pending)
          {'id': o.id, 'slot': o.slot, 'raw': o.raw, 'price': amount(o)},
      ],
      'goal': goal,
      'targets': targets,
      'optimize': optimize,
      if (remaining != null) 'budget': remaining,
    };
  }

  MarketBook change(JsonMap args, DateTime now) {
    if (args['bookVersion'] != version)
      throw const FormatException(
        'Список изменился. Откройте свежие данные рынка.',
      );
    final change = switch (args['action']) {
      'configure' => {
        for (final k in ['budget', 'currency', 'rate', 'targets', 'goal'])
          if (args.containsKey(k)) k: args[k],
      },
      'add' => {'items': _add(args, now.toUtc())},
      _ => {'items': _transition(args, now.toUtc())},
    };
    return MarketBook.fromJson({
      ...toJson(),
      ...change,
      'bookVersion': version + 1,
    });
  }

  List<JsonMap> _add(JsonMap args, DateTime now) {
    final items = jsonRows(args['items']);
    if (items.isEmpty || items.length + pending.length > 50) {
      throw const FormatException(
        'Нужно от 1 до 50 активных предложений с учётом уже добавленных.',
      );
    }
    return [
      for (final o in offers) o.toJson(),
      for (final (index, item) in items.indexed)
        {
          'slot': item['slot'],
          'raw': item['raw'],
          'currency': item['currency'],
          'price': item['price'],
          'id': '$version-$index',
          'status': 'offer',
          'added': now.toIso8601String(),
        },
    ];
  }

  List<JsonMap> _transition(JsonMap args, DateTime now) {
    final ids = jsonStrings(args['ids']).toSet();
    if (ids.isEmpty || !offers.map((o) => o.id).toSet().containsAll(ids)) {
      throw const FormatException('Предложение не найдено.');
    }
    final result = <JsonMap>[];
    for (final o in offers) {
      if (!ids.contains(o.id)) {
        result.add(o.toJson());
        continue;
      }
      final next = _status(o.status, args['action']);
      if (next == 'remove') continue;
      result.add({
        ...o.toJson(),
        'status': next,
        'bought': next == 'bought' ? now.toIso8601String() : null,
      });
    }
    if (result.where((e) => e['status'] != 'bought').length > 50)
      throw const FormatException(
        'Сначала освободите место в списке предложений.',
      );
    return result;
  }
}

String _status(String status, dynamic action) => switch ((status, action)) {
  ('offer', 'plan') || ('plan', 'plan') => 'plan',
  ('offer', 'purchase') || ('plan', 'purchase') => 'bought',
  ('plan', 'unplan') || ('bought', 'reopen') => 'offer',
  ('offer', 'remove') || ('plan', 'remove') => 'remove',
  _ => throw const FormatException('Такое изменение статуса недоступно.'),
};

Map<String, String> wornItems(BuildReport? report) {
  if (report == null) return {};
  final items = {for (final item in report.items) item['id']: item['raw']};
  return {
    for (final s in report.slots)
      if (s['visible'] != false && s['nodeId'] == null && s['itemId'] != null)
        if (items[s['itemId']] case final String text)
          s['name'] as String: text.replaceAll('\r', '').trim(),
  };
}

extension MarketEstimate on MarketBook {
  JsonMap estimate(BuildReport? report) {
    final worn = wornItems(report);
    final byItem = {
      for (final item in offers)
        (item.slot, item.raw.replaceAll('\r', '')): item,
    };
    final unknown = <String>[];
    num total = 0;
    for (final entry in worn.entries) {
      final match = byItem[(entry.key, entry.value)];
      final price = match == null ? null : amount(match);
      if (price == null) {
        unknown.add(entry.key);
      } else {
        total += price;
      }
    }
    return {
      'knownTotal': total,
      'knownCount': worn.length - unknown.length,
      'count': worn.length,
      'unknownSlots': unknown,
    };
  }
}
