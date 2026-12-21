import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pob2_ui/data/market_repository.dart';
import 'package:pob2_ui/domain/market_book.dart';
import 'package:pob2_ui/domain/build_report.dart';
import 'package:pob2_ui/ui/market_price_panel.dart';

import 'editor_widget_test.dart' show application;

const raw = 'Rarity: Unique\r\nSacrosanctum\r\nCorvus Mantle';
const quote = <String, dynamic>{
  'source': 'scout',
  'name': 'Sacrosanctum',
  'base': 'Corvus Mantle',
  'price': 0.00850202,
  'currency': 'divine',
  'listings': 215,
};

void main() {
  test('Цена берётся для лиги сборки без отправки текста предмета', () async {
    final repo = MarketRepository(Directory('unused'), 'test', 'Standard', (
      tool,
      args,
    ) async {
      expect(tool, 'pob_trade_prices');
      expect(args, {
        'category': 'armour',
        'league': 'Standard',
        'refresh': true,
        'query': 'Sacrosanctum',
      });
      return {};
    });
    await repo.execute({
      'action': 'prices',
      'category': 'armour',
      'league': 'other',
      'raw': raw,
      'refresh': true,
      'query': 'Sacrosanctum',
    });
    expect(isUniqueText(raw), isTrue);
    expect(isUniqueText('Редкость: Уникальный\nКольцо'), isTrue);
    expect(isUniqueText('Rarity: Rare\nRing'), isFalse);
  });

  testWidgets(
    'Проверка предложения, загрузка по кнопке, фильтр и разные базы',
    (tester) async {
      final calls = <JsonMap>[];
      final repo = MarketRepository(Directory('unused'), 'test', 'Standard', (
        tool,
        args,
      ) async {
        calls.add(args);
        if (args['refresh'] != true)
          return {
            'feeds': [
              {'source': 'ninja', 'status': 'missing'},
            ],
          };
        return {
          'feeds': [
            {
              'source': 'ninja',
              'status': 'updated',
              'checkedAt': '2026-03-01T04:05:00Z',
            },
            {
              'source': 'scout',
              'status': 'stale',
              'warning': 'Сервис недоступен',
            },
          ],
          'quotes': [
            quote,
            {...quote, 'source': 'ninja', 'price': 0.0169, 'corrupted': false},
            {
              ...quote,
              'source': 'ninja',
              'base': 'Runemastered Corvus Mantle',
              'price': 1.55,
              'variant': 'Special',
              'corrupted': true,
            },
            {...quote, 'name': 'Other'},
          ],
        };
      });
      final offer = MarketOffer.fromJson({
        'id': '1',
        'slot': 'Body Armour',
        'raw': raw,
        'price': 2,
        'currency': 'divine',
        'status': 'offer',
        'added': '2026-02-01',
      });
      await tester.pumpWidget(
        application(
          SizedBox(
            width: 360,
            child: SingleChildScrollView(
              child: MarketPricePanel(
                repository: repo,
                book: MarketBook.empty('Standard'),
                slot: offer.slot,
                offer: offer,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(calls.single['refresh'], false);
      expect(calls.single['category'], 'armour');
      expect(find.textContaining('нет сохранённых цен'), findsOneWidget);
      await tester.tap(find.text('Обновить цены'));
      await tester.pumpAndSettle();
      expect(calls.last['refresh'], true);
      expect(find.textContaining('данные устарели'), findsOneWidget);
      expect(find.text('0,008502 div'), findsOneWidget);
      expect(find.text('0,0169 div'), findsOneWidget);
      expect(find.text('1,55 div'), findsOneWidget);
      expect(find.text('Other · Corvus Mantle'), findsNothing);
      expect(find.text('Осквернение неизвестно'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'special');
      await tester.pumpAndSettle();
      expect(find.text('0,0169 div'), findsNothing);
      expect(find.text('1,55 div'), findsOneWidget);
      expect(calls.length, 2);
      expect(tester.takeException(), isNull);
    },
  );
}
