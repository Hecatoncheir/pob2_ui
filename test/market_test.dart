import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pob2_ui/data/market_repository.dart';
import 'package:pob2_ui/domain/market_book.dart';
import 'package:pob2_ui/domain/build_report.dart';
import 'package:pob2_ui/ui/market_forms.dart';
import 'package:pob2_ui/ui/shell_bloc.dart';
import 'package:pob2_ui/ui/market_dialog.dart';
import 'package:pob2_ui/ui/mcp_editor_commands.dart';

import 'equipment_editor_test.dart' show EquipmentEngine, EquipmentWorkshop;
import 'editor_widget_test.dart' show application;

const ring = 'Rarity: Normal\nIron Ring\n--------\n+21 to Strength';
const sample = {
  'slot': 'Ring 1',
  'raw': ring,
  'price': 2,
  'currency': 'divine',
};

class _Fake extends MarketRepository {
  _Fake() : super(Directory('unused'), 'test', 'Standard', (_, _) async => {});
  MarketBook book = MarketBook.empty('Standard');
  @override
  Future<JsonMap> execute(JsonMap args) async {
    if (args['action'] == 'prices') return {'quotes': <JsonMap>[]};
    if (args['action'] == 'analyze')
      return {
        'slots': [
          {'slot': 'Ring 1', 'name': 'Iron Ring', 'filters': <JsonMap>[]},
        ],
      };
    if (args['action'] == 'optimize')
      return {
        'bookVersion': book.version,
        'items': [
          {'id': '0-0', 'eligible': true, 'price': 2},
        ],
        'best': {
          'ids': ['0-0'],
          'price': 2,
        },
        'evaluated': 1,
        'truncated': true,
      };
    if (args['action'] != 'read') book = book.change(args, DateTime.utc(2026));
    return book.summary();
  }
}

void main() {
  test('Импорт нескольких цен и проверка валюты', () {
    final items = parseOffers(
      '$ring\nNote: ~price 1,5 div\n===\n$ring\n~b/o 30 exalted',
      'Ring 1',
      null,
      'divine',
    );
    expect(items.map((e) => e['price']), [1.5, 30]);
    expect(items.last['raw'], ring);
    expect(items.last['currency'], 'exalted');
    expect(
      () => parseOffers('$ring\n~price 20 chaos', 'Ring 1', '2', 'divine'),
      throwsFormatException,
    );
    expect(
      () => parseOffers(ring, 'Ring 1', 'NaN', 'divine'),
      throwsFormatException,
    );
  });
  test('Журнал хранится отдельно от сборки, лиги и других профилей', () async {
    final dir = await Directory.systemTemp.createTemp('market-');
    addTearDown(() => dir.delete(recursive: true));
    final calls = <JsonMap>[];
    MarketRepository repo(String name, String league) =>
        MarketRepository(dir, name, league, (tool, args) async {
          calls.add(args);
          return {
            'slots': [
              {
                'slot': 'Ring 1',
                'filters': [
                  {'id': 'a', 'min': 1},
                ],
              },
              {'slot': 'Ring 2', 'filters': []},
            ],
          };
        });
    final r = repo('A', 'Standard');
    await r.execute({
      'action': 'configure',
      'bookVersion': 0,
      'budget': 4,
      'goal': 'cost',
      'targets': {'Life': 900},
    });
    final add = {
      'action': 'add',
      'bookVersion': 1,
      'items': [
        sample,
        {...sample, 'slot': 'Ring 2', 'price': 60, 'currency': 'exalted'},
      ],
    };
    await r.execute(add);
    await expectLater(r.execute(add), throwsFormatException);
    await expectLater(r.execute({'action': 'optimize'}), throwsFormatException);
    await r.execute({'action': 'configure', 'bookVersion': 2, 'rate': 120});
    final saved = await repo('A', 'Standard').load();
    expect(saved.pending.length, 2);
    expect((await repo('B', 'Standard').load()).offers, isEmpty);
    expect((await repo('A', 'Hardcore').load()).offers, isEmpty);
    final spent = await r.execute({
      'action': 'purchase',
      'bookVersion': 3,
      'ids': ['1-0'],
    });
    expect(spent['spent'], 2);
    await r.execute({'action': 'optimize'});
    expect(calls.single['budget'], 2);
    expect(jsonRows(calls.single['items']).single['price'], .5);
    final result = await r.execute({'action': 'analyze'});
    expect(jsonRows(result['slots']).first['allocation'], 1.33);
    await r.execute({
      'action': 'plan',
      'bookVersion': 4,
      'ids': ['1-1'],
    });
    expect((await r.load()).total('plan'), .5);
    expect((await r.execute({'action': 'rates'}))['rates'], isEmpty);
    expect(mcpApplicationRead('pob_editor_market', {'action': 'read'}), isTrue);
    expect(mcpApplicationRead('pob_editor_market', add), isFalse);
  });
  test('Оценка учитывает только точные совпадения и не подменяет неизвестную цену нулём', () {
    final book = MarketBook.empty('Standard').change({
      'bookVersion': 0,
      'action': 'add',
      'items': [sample],
    }, DateTime.now());
    final result = book.estimate(
      BuildReport.fromJson({
        'source': 'ggg-native',
        'slots': [
          {'name': 'Ring 1', 'itemId': 1},
          {'name': 'Ring 2', 'itemId': 2},
        ],
        'items': [
          {'id': 1, 'raw': ring},
          {'id': 2, 'raw': ring},
        ],
      }),
    );
    expect(result['knownTotal'], 2);
    expect(result['unknownSlots'], ['Ring 2']);
    expect(
      () => book.change({
        'bookVersion': 1,
        'action': 'add',
        'items': List.filled(50, sample),
      }, DateTime.now()),
      throwsFormatException,
    );
  });
  testWidgets(
    'Страница рынка под мастерской открывается на ценах и использует тот же журнал',
    (tester) async {
      expect(AppPage.values[AppPage.workspace.index + 1], AppPage.market);
      final model = EquipmentWorkshop(EquipmentEngine());
      addTearDown(model.close);
      final repo = _Fake();
      await repo.execute({
        'action': 'add',
        'items': [sample],
        'bookVersion': 0,
      });
      await tester.pumpWidget(application(MarketWorkspace(model, repo)));
      await tester.pumpAndSettle();
      expect(find.text('Обновить цены'), findsOneWidget);
      expect(find.byType(Dialog), findsNothing);
      await tester.tap(find.byKey(const ValueKey('market-tab-1')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Iron Ring'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  for (final width in [420.0, 1100.0]) {
    testWidgets('Проверка, импорт, подбор и план при ширине $width', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(Size(width, 850));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final model = EquipmentWorkshop(EquipmentEngine());
      addTearDown(model.close);
      final repo = _Fake();
      await tester.pumpWidget(application(MarketDialog(model, repo)));
      await tester.pumpAndSettle();
      Future<void> tap(Finder f) async {
        await tester.ensureVisible(f);
        await tester.pumpAndSettle();
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      Finder key(String name) => find.byKey(ValueKey('market-$name'));
      await tap(key('analyze'));
      expect(find.textContaining('Iron Ring'), findsOneWidget);
      await tap(key('tab-1'));
      await tap(key('add'));
      await tester.enterText(key('raw'), '$ring\n~price 2 div');
      await tap(key('submit'));
      expect(repo.book.pending.length, 1);
      await tap(key('tab-2'));
      await tap(key('optimize'));
      expect(find.textContaining('Перебор ограничен'), findsOneWidget);
      await tap(find.text('Добавить комплект в план'));
      expect(repo.book.total('plan'), 2);
      expect(find.text('История покупок'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
