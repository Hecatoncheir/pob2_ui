import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pob2_ui/data/market_currency_repository.dart';
import 'package:pob2_ui/ui/market_currency_panel.dart';

const _hour = 1797807600;
const _div = 'Metadata/Items/Currency/CurrencyModValues';
const _ex = 'Metadata/Items/Currency/CurrencyAddModToRare';

DateTime _time(int hour) =>
    DateTime.fromMillisecondsSinceEpoch(hour * 1000, isUtc: true);

String _digest(int hour) => jsonEncode({
  'next_change_id': hour + 3600,
  'markets': [
    {
      'league': 'Standard',
      'volume_traded': {_div: 7, _ex: 54},
    },
    {
      'league': 'Лига',
      'volume_traded': {_ex: 4189885, _div: 12936},
    },
    {
      'league': 'Лига',
      'volume_traded': {'${_ex}3': 4213, _div: 8186},
    },
    {
      'league': 'Лига',
      'volume_traded': {_div: 0, _ex: 0},
    },
  ],
});

void main() {
  group('Почасовые сводки GGG', () {
    late Directory temporary;
    late DateTime clock;
    late MarketCurrencyRepository repository;
    late List<int> requests;
    late Future<String> Function(int) fetch;
    setUp(() {
      temporary = Directory.systemTemp.createTempSync('pob-rates-');
      requests = [];
      clock = _time(_hour + 3600 + 1310);
      fetch = (hour) async => _digest(hour);
      repository = MarketCurrencyRepository(
        temporary,
        clock: () => clock,
        fetch: (hour) {
          requests.add(hour);
          return fetch(hour);
        },
      );
    });
    tearDown(() => temporary.deleteSync(recursive: true));

    test(
      'Только завершённые часы, прямые обмены, разные лиги и офлайн',
      () async {
        expect(await repository.load('Лига'), isEmpty);
        expect(requests, isEmpty);
        final [league, standard] = await Future.wait([
          repository.refresh('Лига'),
          repository.refresh('Standard'),
        ]);
        expect(requests, [_hour, _hour - 3600, _hour - 7200]);
        expect(league.map((rate) => rate.hour), requests.reversed);
        final rate = league.last;
        expect(rate.exaltedPerDivine, closeTo(323.8933982684, 1e-10));
        expect(
          rate.convert(12936, 'divine', 'exalted'),
          closeTo(4189885, 1e-8),
        );
        expect(
          rate.convert(4189885, 'exalted', 'divine'),
          closeTo(12936, 1e-8),
        );
        expect(rate.convert(1, 'divine', 'divine'), 1);
        expect(
          () => rate.convert(1, 'exalted', 'chaos'),
          throwsFormatException,
        );
        expect(
          () => rate.convert(double.nan, 'divine', 'exalted'),
          throwsFormatException,
        );
        expect(standard.last.exaltedPerDivine, 54 / 7);
        expect(await repository.refresh('Нет обменов'), isEmpty);
        expect(requests, hasLength(3));
        final offline = MarketCurrencyRepository(
          temporary,
          clock: () => clock,
          fetch: (hour) => fail('Неожиданный сетевой запрос'),
        );
        expect((await offline.load('Лига')).last.toJson(), rate.toJson());
        expect((await offline.refresh('Лига')).last.toJson(), rate.toJson());
      },
    );

    test('Догрузка и ограничение истории одной неделей', () async {
      await repository.refresh('Лига');
      clock = clock.add(const Duration(hours: 1));
      expect(await repository.refresh('Лига'), hasLength(4));
      expect(requests, hasLength(4));
      clock = clock.add(const Duration(days: 8));
      expect(await repository.refresh('Лига'), hasLength(3));
      expect(requests, hasLength(7));
    });

    test('Сбой соединения и неполная сводка не портят прошлый курс', () async {
      final original = await repository.refresh('Лига');
      clock = clock.add(const Duration(hours: 1));
      fetch = (hour) async => throw const SocketException('Нет сети');
      await expectLater(
        repository.refresh('Лига'),
        throwsA(isA<SocketException>()),
      );
      fetch = (hour) async =>
          jsonEncode({'next_change_id': hour, 'markets': []});
      await expectLater(repository.refresh('Лига'), throwsFormatException);
      expect((await repository.load('Лига')).last.hour, original.last.hour);
      fetch = (hour) async => _digest(hour);
      final count = requests.length;
      await expectLater(repository.refresh('Лига'), throwsFormatException);
      expect(requests, hasLength(count));
      clock = clock.add(const Duration(hours: 1));
      expect((await repository.refresh('Лига')).last.hour, _hour + 7200);
    });

    test(
      'Испорченный кэш восстанавливается после успешного обновления',
      () async {
        final file = File.fromUri(
          temporary.uri.resolve('market-currency.json'),
        );
        await file.writeAsString('!');
        await expectLater(repository.load('Лига'), throwsFormatException);
        expect(requests, isEmpty);
        fetch = (hour) async => _digest(hour - 7200);
        await expectLater(repository.refresh('Лига'), throwsFormatException);
        expect(await file.readAsString(), '!');
        fetch = (hour) async => _digest(hour);
        expect(await repository.refresh('Лига'), hasLength(3));
        expect(await File('${file.path}.bak').readAsString(), '!');
        expect(await repository.load('Лига'), hasLength(3));
      },
    );
  });
  testWidgets(
    'Курсы меняются только вручную, конвертация работает в обе стороны',
    (tester) async {
      final repo = _TestRepository();
      MarketCurrencyRate? applied;
      Future<void> show(String league) => tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: SizedBox(
                width: 350,
                child: MarketCurrencyPanel(
                  repository: repo,
                  league: league,
                  onRate: (rate) => applied = rate,
                ),
              ),
            ),
          ),
        ),
      );
      await show('Лига');
      await tester.pumpAndSettle();
      expect(repo.updates, 0);
      expect(find.text('В этой лиге нет сохранённых курсов.'), findsOneWidget);
      await tester.ensureVisible(
        find.byKey(const Key('market-currency-refresh')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('market-currency-refresh')));
      await tester.pumpAndSettle();
      expect(repo.updates, 1);
      expect(find.text('1 div ≈ 300 ex'), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('market-currency-amount')),
        '1,5',
      );
      await tester.pump();
      expect(find.text('≈ 450 ex'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('market-currency-swap')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('market-currency-swap')));
      await tester.pumpAndSettle();
      expect(find.text('≈ 0,005 div'), findsOneWidget);
      await tester.ensureVisible(
        find.byKey(const Key('market-currency-apply')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('market-currency-apply')));
      expect(applied?.exaltedPerDivine, 300);
      await tester.ensureVisible(
        find.byKey(const Key('market-currency-refresh')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('market-currency-refresh')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Не удалось обновить'), findsOneWidget);
      expect(find.text('1 div ≈ 300 ex'), findsOneWidget);
      await show('Другая лига');
      await tester.pumpAndSettle();
      expect(find.text('1 div ≈ 300 ex'), findsNothing);
      expect(repo.updates, 2);
    },
  );
}

class _TestRepository implements MarketCurrencyRepository {
  int updates = 0;
  @override
  Future<List<MarketCurrencyRate>> load(String league) async => [
    if (updates != 0 && league == 'Лига')
      for (final hour in [_hour - 7200, _hour])
        MarketCurrencyRate.fromJson({
          'league': league,
          'hour': hour,
          'divine': 1,
          'exalted': hour == _hour ? 300 : 301,
        }),
  ];

  @override
  Future<List<MarketCurrencyRate>> refresh(String league) {
    if (++updates > 1) throw const SocketException('Нет сети');
    return load(league);
  }
}
