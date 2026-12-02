import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pob2_ui/domain/engine_session.dart';
import 'package:pob2_ui/domain/skill_gem.dart';
import 'package:pob2_ui/ui/skill_group_cubit.dart';
import 'package:pob2_ui/ui/skill_socket_summary.dart';

EngineSupportVariant _row(String id, double? delta, {String? error}) => (
  id: id,
  delta: delta,
  after: null,
  warnings: const [],
  error: error,
  errorCode: null,
);

void main() {
  test('Порядок DPS устойчив при равенстве, пропусках и ошибках', () {
    final rows = [
      _row('ошибка', null, error: 'Ошибка PoB'),
      _row('снижение', -2),
      _row('первый', 3),
      _row('нет DPS', null),
      _row('второй', 3),
      _row('без изменения', 0),
    ];
    final ordered = orderedSupportResults(rows, bestFirst: true);
    expect(ordered.map((row) => row.id), [
      'первый',
      'второй',
      'без изменения',
      'снижение',
      'нет DPS',
      'ошибка',
    ]);
    expect(orderedSupportResults(rows, bestFirst: false), same(rows));
    expect(rows.first.id, 'ошибка');
  });

  testWidgets(
    'Сводка учитывает выключенные поддержки предмета и показывает предупреждения',
    (tester) async {
      final gems = groupGemDrafts({
        'source': 'Item',
        'gems': [
          {'skillId': 'active', 'name': 'Chaos Bolt', 'enabled': true},
          {'id': 'on', 'name': 'A', 'support': true, 'enabled': true},
          {'id': 'off', 'name': 'B', 'support': true, 'enabled': false},
        ],
      });
      final state = SkillGroupState(
        gems: gems,
        support: (
          ids: const {},
          error: null,
          loading: false,
          warnings: const ['Сообщение PoB'],
        ),
      );
      await tester.pumpWidget(
        MaterialApp(home: Scaffold(body: SkillSocketSummary(state))),
      );
      expect(find.text('2'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      expect(find.text('Вместимость ячеек неизвестна'), findsOneWidget);
      await tester.tap(find.byKey(const Key('skill-support-warnings')));
      await tester.pumpAndSettle();
      expect(find.text('Сообщение PoB'), findsOneWidget);
    },
  );

  testWidgets('Свободные ячейки зависят от выбранного умения', (tester) async {
    final gems = groupGemDrafts({
      'gems': [
        {'id': 'fireball', 'name': 'Fireball', 'supportSocketCount': 4},
        {'id': 'wall', 'name': 'Flame Wall', 'supportSocketCount': 2},
        {'id': 'on', 'name': 'A', 'support': true, 'enabled': true},
        {'id': 'off', 'name': 'B', 'support': true, 'enabled': false},
      ],
    });
    final state = SkillGroupState(gems: gems, maxSupportGems: 5);
    Future<void> show(SkillGroupState state) => tester.pumpWidget(
      MaterialApp(home: Scaffold(body: SkillSocketSummary(state))),
    );

    await show(state);
    expect(find.text('Максимум поддержек:'), findsOneWidget);
    expect(find.text('5'), findsOneWidget);
    expect(find.text('Открыто ячеек:'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    expect(find.text('Свободно ячеек:'), findsOneWidget);
    expect(find.text('2'), findsNWidgets(2));
    expect(find.text('Вместимость ячеек неизвестна'), findsNothing);

    await show(state.copyWith(supportTargetKey: gems[1].key));
    expect(find.text('4'), findsNothing);
    expect(find.text('0'), findsOneWidget);
  });
}
