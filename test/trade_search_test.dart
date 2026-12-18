import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pob2_ui/data/trade_leagues.dart';
import 'package:pob2_ui/data/trade_search_repository.dart';
import 'package:pob2_ui/domain/build_report.dart';
import 'package:pob2_ui/domain/game_version.dart';
import 'package:pob2_ui/domain/library_entry.dart';
import 'package:pob2_ui/ui/item_comparison_panel.dart';
import 'package:pob2_ui/ui/core/spark_theme.dart';
import 'package:pob2_ui/ui/trade_search_cubit.dart';
import 'package:pob2_ui/ui/trade_search_dialog.dart';

import 'editor_widget_test.dart' show application;
import 'equipment_editor_test.dart' show EquipmentEngine, EquipmentWorkshop;

class _LeagueWorkshop extends EquipmentWorkshop {
  _LeagueWorkshop(super.engine, String? league) {
    emit(
      state.copyWith(
        library: LibraryState(
          activeId: 'Тестовая сборка',
          entries: [
            LibraryEntry(
              id: 'Тестовая сборка',
              title: 'Тестовая сборка',
              characterClass: 'Witch',
              level: 90,
              updated: DateTime(2026, 12, 19),
              league: league,
            ),
          ],
        ),
      ),
    );
  }
}

class TradeEngine extends EquipmentEngine {
  TradeEngine() {
    tools = {
      ...tools,
      'pob_trade_catalog',
      'pob_trade_search',
      'pob_compare_item',
    };
  }
  final searches = <JsonMap>[];
  bool stopped = false;
  String? invalidUrl;
  @override
  bool get connected => !stopped;
  @override
  Future<void> close() async => stopped = true;

  @override
  Future<JsonMap> call(String name, [JsonMap arguments = const {}]) async {
    if (name == 'pob_trade_catalog')
      return {
        'source': 'ggg-native',
        'bases': ['Lazuli Ring'],
        if (arguments['itemText'] == '+86 to maximum Life')
          'itemFilters': [
            {'id': 'explicit.life', 'text': '+86 to maximum Life', 'min': 86},
          ],
        'currencies': [
          {'id': 'divine', 'label': 'Divine Orb'},
        ],
        'stats': [
          {
            'id': 'explicit.life',
            'label': '# to maximum Life',
            'type': 'explicit',
            'numeric': true,
          },
        ],
      };
    if (name == 'pob_trade_search') {
      searches.add(arguments);
      return {
        'source': 'ggg-native',
        'url':
            invalidUrl ??
            Uri.https(
              'www.pathofexile.com',
              '/trade2/search/poe2/${arguments['league']}',
              {'q': jsonEncode(arguments)},
            ).toString(),
      };
    }
    if (name == 'pob_compare_item')
      return {
        ...await super.call('pob_inspect_item', arguments),
        'comparison': {
          'revision': 7,
          'rows': [
            {
              'id': 'Life',
              'label': 'Life',
              'beforeText': '100',
              'afterText': '150',
              'changeText': '^x33FF77+50',
            },
          ],
        },
      };
    return super.call(name, arguments);
  }
}

class PagedTradeEngine extends TradeEngine {
  final requests = <JsonMap>[];
  bool failSecondPage = false;

  @override
  Future<JsonMap> call(String name, [JsonMap arguments = const {}]) async {
    requests.add(arguments);
    if (arguments['offset'] == 1) {
      if (failSecondPage) throw StateError('Движок недоступен');
      return {
        'offset': 1,
        'total': 2,
        'stats': [
          {'id': 'implicit.life', 'label': 'Здоровье', 'type': 'implicit'},
        ],
      };
    }
    return {...await super.call(name, arguments), 'total': 2};
  }
}

void main() {
  test('Читает каталог и строит ссылки в одной рабочей копии, восстанавливает связь', () async {
    final engine = TradeEngine()..stopped = true;
    final workers = <PagedTradeEngine>[];
    final repository = TradeSearchRepository(
      engine,
      openWorker: () async {
        final worker = PagedTradeEngine();
        workers.add(worker);
        return worker;
      },
    );
    addTearDown(repository.close);

    const raw = '+86 to maximum Life';
    final plain = await repository.catalog('Ring 1');
    expect(plain.itemFilters, isEmpty);
    final worker = workers.single..failSecondPage = true;
    await expectLater(
      repository.catalog('Ring 1', itemText: raw),
      throwsStateError,
    );
    worker.failSecondPage = false;

    final catalog = await repository.catalog('Ring 1', itemText: raw);
    expect(catalog.stats.map((stat) => stat.id), [
      'explicit.life',
      'implicit.life',
    ]);
    expect(catalog.fromItem().single.min, '86');
    expect(worker.requests[4]['itemText'], raw);
    expect(worker.requests[5]['itemText'], isNull);
    expect(await repository.catalog('Ring 1', itemText: raw), same(catalog));
    expect(worker.requests, hasLength(6));

    const filter = {'slot': 'Ring 1', 'league': 'Standard'};
    expect(validTradeLink(await repository.prepare(filter)), isTrue);
    expect(workers.single.searches, [filter]);

    await worker.close();
    expect(validTradeLink(await repository.prepare(filter)), isTrue);
    expect(workers, hasLength(2));
    expect(workers.last.searches, [filter]);
    await repository.close();
    expect(workers.last.stopped, isTrue);
  });

  for (final theme in Brightness.values) {
    testWidgets(
      'Свойство предмета, необязательный фильтр и оформление окна $theme',
      (tester) async {
        final engine = TradeEngine();
        final style = Spark.theme(brightness: theme);
        await tester.binding.setSurfaceSize(const Size(1240, 880));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final shape = style.dialogTheme.shape! as RoundedRectangleBorder;
        expect(shape.side.color.a, inExclusiveRange(0.0, .3));
        expect(style.dialogTheme.elevation, greaterThan(0));
        await tester.pumpWidget(
          application(
            Theme(
              data: style,
              child: TradeSearchDialog(
                repository: TradeSearchRepository(engine),
                slot: 'Ring 1',
                initialBase: 'Lazuli Ring',
                itemText: '+86 to maximum Life',
                openBrowser: (_) async {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final toggle = find.byKey(
          const ValueKey('trade-explicit.life-enabled'),
        );
        final open = find.byKey(const Key('trade-open'));
        final min = find.byKey(const ValueKey('trade-explicit.life-min'));
        await tester.ensureVisible(toggle);
        expect(tester.widget<Checkbox>(toggle).value, isTrue);
        expect(find.text('+86 to maximum Life'), findsOneWidget);
        expect(tester.widget<Text>(find.text('Максимум')).maxLines, 1);
        expect(tester.getSize(min).width, greaterThan(120));
        await tester.tap(open);
        await tester.pumpAndSettle();
        expect(engine.searches.last['filters'], [
          {'id': 'explicit.life', 'min': 86},
        ]);
        await tester.ensureVisible(min);
        await tester.enterText(min, '82');
        await tester.tap(toggle);
        await tester.pumpAndSettle();
        await tester.tap(open);
        await tester.pumpAndSettle();
        expect(engine.searches.last['filters'], isEmpty);
        await tester.tap(toggle);
        await tester.pumpAndSettle();
        await tester.tap(open);
        await tester.pumpAndSettle();
        expect(engine.searches.last['filters'], [
          {'id': 'explicit.life', 'min': 82},
        ]);
        expect(engine.searches.last['base'], 'Lazuli Ring');
        expect(tester.takeException(), isNull);
      },
    );
  }

  test('Без сети доступны постоянные лиги', () async {
    final leagues = TradeLeagues(
      fetch: () => throw TimeoutException('offline'),
    );
    expect(await leagues.options, ['Standard', 'Hardcore']);
  });

  test('Для недоступной лиги сборки выбирает первую лигу рынка', () async {
    final editor = TradeSearchCubit(
      TradeSearchRepository(TradeEngine()),
      'Ring 1',
      (_) async {},
      initialLeague: 'Прошлая лига',
    );
    addTearDown(editor.close);
    await editor.load();
    expect(editor.state.form.league, GameVersion.league);
    expect(editor.state.leagues, isNot(contains('Прошлая лига')));
  });

  test('Бюджет, характеристики, новая ссылка после изменения и защита повторного открытия', () async {
    final engine = TradeEngine();
    var opened = 0;
    final pending = Completer<void>();
    final editor = TradeSearchCubit(TradeSearchRepository(engine), 'Ring 1', (
      _,
    ) {
      opened++;
      return pending.future;
    });
    addTearDown(editor.close);
    await editor.load();
    editor.update(league: 'Лига', price: '2,5');
    editor.add(editor.state.catalog!.stats.single);
    editor.edit('explicit.life', min: '80');
    final first = await editor.link();
    expect(engine.searches.single['maxPrice'], 2.5);
    expect(engine.searches.single['filters'], [
      {'id': 'explicit.life', 'min': 80},
    ]);
    editor.update(price: '3');
    expect(await editor.link(), isNot(first));
    final opening = editor.open();
    await Future<void>.delayed(Duration.zero);
    await editor.open();
    expect(opened, 1);
    pending.complete();
    await opening;
    editor.update(price: 'wrong');
    expect(await editor.link(), isNull);
    expect(editor.state.error, contains('бюджет'));
  });

  test('Ответ с посторонним адресом не открывается', () async {
    final engine = TradeEngine()..invalidUrl = 'https://example.com/?q=test';
    final editor = TradeSearchCubit(
      TradeSearchRepository(engine),
      'Ring 1',
      (_) async => fail('Посторонний адрес открыт'),
    );
    addTearDown(editor.close);
    await editor.load();
    await editor.open();
    expect(editor.state.error, contains('ссылку'));
  });

  for (final width in [360.0, 1280.0]) {
    testWidgets(
      'Каталог, ссылка и возврат скопированного предмета в примерку: $width',
      (tester) async {
        await tester.binding.setSurfaceSize(Size(width, 1000));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        String clipboard = '';
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          (call) async {
            if (call.method == 'Clipboard.setData')
              clipboard = (call.arguments as Map)['text'] as String;
            if (call.method == 'Clipboard.getData') return {'text': clipboard};
            return null;
          },
        );
        addTearDown(
          () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            SystemChannels.platform,
            null,
          ),
        );
        final engine = TradeEngine();
        final buildLeague = width == 360 ? 'HC ${GameVersion.league}' : null;
        final model = _LeagueWorkshop(engine, buildLeague);
        addTearDown(model.close);
        Uri? opened;
        await tester.pumpWidget(
          application(
            Builder(
              builder: (context) => TextButton(
                onPressed: () => showTradeSearch(
                  context,
                  model,
                  'Ring 1',
                  initialBase: 'Lazuli Ring',
                  openBrowser: (uri) async {
                    opened = uri;
                  },
                ),
                child: const Text('Торговля'),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Торговля'));
        await tester.pumpAndSettle();
        expect(find.text('Lazuli Ring'), findsOneWidget);
        final league = find.byKey(const Key('trade-league'));
        expect(
          tester.state<FormFieldState<String>>(league).value,
          buildLeague ?? GameVersion.league,
        );
        await tester.tap(league);
        await tester.pumpAndSettle();
        expect(find.text('HC ${GameVersion.league}'), findsWidgets);
        expect(find.text('Hardcore'), findsWidgets);
        await tester.tap(find.text('Standard').last);
        await tester.pumpAndSettle();
        await tester.enterText(find.byKey(const Key('trade-budget')), '5');
        await tester.pumpAndSettle();
        final scrollable = find
            .descendant(
              of: find.byType(TradeSearchDialog),
              matching: find.byType(Scrollable),
            )
            .first;
        await tester.scrollUntilVisible(
          find.byKey(const Key('trade-add-stat')),
          160,
          scrollable: scrollable,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('trade-add-stat')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('trade-choice-search')),
          'maximum Life',
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('trade-choice-explicit.life')),
        );
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('trade-explicit.life-min')),
          160,
          scrollable: scrollable,
        );
        await tester.enterText(
          find.byKey(const ValueKey('trade-explicit.life-min')),
          '80',
        );
        await tester.tap(find.byKey(const Key('trade-copy')));
        await tester.pumpAndSettle();
        final link = Uri.parse(clipboard);
        expect(link.host, 'www.pathofexile.com');
        expect(link.pathSegments.last, 'Standard');
        await tester.tap(find.byKey(const Key('trade-open')));
        await tester.pumpAndSettle();
        expect(opened, link);
        expect(model.state.library.active?.league, buildLeague);
        clipboard = 'Rarity: Rare\nTide Loop\nLazuli Ring';
        await tester.tap(find.byKey(const Key('trade-import')));
        await tester.pumpAndSettle();
        expect(find.byType(ItemComparisonPanel), findsOneWidget);
        expect(
          tester
              .widget<TextField>(find.byKey(const Key('item-raw')))
              .controller!
              .text,
          clipboard,
        );
        expect(model.equipped, isNull);
        await tester.tap(find.byKey(const Key('item-editor-cancel')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  }
}
