import '../domain/game_version.dart';

class TradeLeagues {
  TradeLeagues({Future<Object?> Function()? fetch}) : _fetch = fetch ?? _load;

  static const standard = 'Standard';
  static const permanent = [standard, 'Hardcore'];
  static const _timeout = Duration(seconds: 5);

  final Future<Object?> Function() _fetch;
  List<String> _options = permanent;
  DateTime? _expires;
  Future<List<String>>? _pending;

  Future<List<String>> get options {
    if (_expires?.isAfter(DateTime.now()) == true)
      return Future.value(_options);
    return _pending ??= _refresh();
  }

  Future<({List<String> options, String selected})> selection(
    String? preferred,
  ) async {
    final choices = await options;
    final name = preferred?.trim();
    return (
      options: choices,
      selected: choices.firstWhere(
        (league) => league == name,
        orElse: () => choices.first,
      ),
    );
  }

  Future<List<String>> _refresh() async {
    try {
      _options = _current(await Future.sync(_fetch).timeout(_timeout));
      _expires = DateTime.now().add(const Duration(minutes: 15));
    } on Exception {
      _expires = DateTime.now().add(const Duration(minutes: 1));
    } finally {
      _pending = null;
    }
    return _options;
  }

  static List<String> _current(Object? json) {
    if (json is! List || json.isEmpty) throw const FormatException();
    final current = <String>{};
    for (final row in json) {
      if (row case {'Value': final String name, 'IsCurrent': true}) {
        if (name.trim().isNotEmpty && !permanent.contains(name))
          current.add(name);
      }
    }
    return List.unmodifiable([
      ...current.where((name) => !name.startsWith('HC ')),
      ...current.where((name) => name.startsWith('HC ')),
      ...permanent,
    ]);
  }

  static Future<Object?> _load() async => const [
    {'Value': GameVersion.league, 'IsCurrent': true},
    {'Value': 'HC ${GameVersion.league}', 'IsCurrent': true},
  ];
}
