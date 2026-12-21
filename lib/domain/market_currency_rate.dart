/// Объёмы исполненных обменов за один завершённый час UTC.
class MarketCurrencyRate {
  const MarketCurrencyRate._(this.league, this.hour, this.divine, this.exalted);

  final String league;
  final int hour, divine, exalted;

  static const _div = 'Metadata/Items/Currency/CurrencyModValues';
  static const _ex = 'Metadata/Items/Currency/CurrencyAddModToRare';

  static MarketCurrencyRate? fromMarket(Object? row, int hour) {
    if (row
        case {
          'league': final String league,
          'volume_traded': {_div: final int divine, _ex: final int exalted},
        }
        when league.isNotEmpty && divine > 0 && exalted > 0) {
      return MarketCurrencyRate._(league, hour, divine, exalted);
    }
    return null;
  }

  factory MarketCurrencyRate.fromJson(Object? row) {
    if (row
        case {
          'league': final String league,
          'hour': final int hour,
          'divine': final int divine,
          'exalted': final int exalted,
        }
        when league.isNotEmpty &&
            _validHour(hour) &&
            divine > 0 &&
            exalted > 0) {
      return MarketCurrencyRate._(league, hour, divine, exalted);
    }
    throw const FormatException('Повреждена запись курса обмена');
  }

  static bool _validHour(int hour) =>
      hour > 0 && hour <= 8640000000000 && hour % 3600 == 0;

  double get exaltedPerDivine => exalted / divine;
  DateTime get start =>
      DateTime.fromMillisecondsSinceEpoch(hour * 1000, isUtc: true);

  double convert(num amount, String from, String to) {
    if (!amount.isFinite || amount < 0) {
      throw const FormatException('Укажите неотрицательную сумму');
    }
    return switch ((from, to)) {
      ('divine', 'exalted') => amount * exaltedPerDivine,
      ('exalted', 'divine') => amount / exaltedPerDivine,
      ('divine', 'divine') || ('exalted', 'exalted') => amount.toDouble(),
      _ => throw const FormatException('Неизвестная валюта'),
    };
  }

  Map<String, dynamic> toJson() => {
    'league': league,
    'hour': hour,
    'divine': divine,
    'exalted': exalted,
    'exaltedPerDivine': exaltedPerDivine,
  };
}
