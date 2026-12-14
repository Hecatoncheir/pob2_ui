import 'package:flutter_test/flutter_test.dart';
import 'package:pob2_ui/domain/skill_gem.dart';
import 'package:pob2_ui/ui/skill_group_cubit.dart';

void main() {
  test(
    'Поиск различает отсутствие правила, семейство, тип и доступную поддержку',
    () {
      SkillGem gem(String id, String family, {bool known = true}) =>
          SkillGem.fromJson({
            'id': id,
            'name': id,
            'support': true,
            'supportRuleKnown': known,
            'supportFamily': family,
          });
      final installed = gem('quick', 'speed');
      final state = SkillGroupState(
        catalog: [installed],
        gems: [
          (
            key: 1,
            gem: installed,
            level: '1',
            quality: '0',
            enabled: true,
            sourceIndex: null,
          ),
        ],
        support: (
          loading: false,
          error: null,
          ids: {'quick', 'crit'},
          warnings: [],
        ),
      );
      expect(state.supportRestriction(installed), 'Поддержка уже установлена');
      expect(
        state.supportRestriction(gem('speed2', 'speed')),
        contains('семейства'),
      );
      expect(
        state.supportRestriction(gem('attack', 'other')),
        contains('не подходит'),
      );
      expect(
        state.supportRestriction(gem('unknown', 'other', known: false)),
        contains('Нет данных'),
      );
      expect(state.supportRestriction(gem('crit', 'other')), isNull);
    },
  );

  test('Пустой массив ячеек отличается от неизвестной вместимости', () {
    SkillGroupState group(int? count) => SkillGroupState(
      gems: [
        (
          key: 1,
          gem: SkillGem(id: 'cold', name: 'Cold', supportSocketCount: count),
          level: '1',
          quality: '0',
          enabled: true,
          sourceIndex: null,
        ),
      ],
      support: (loading: false, error: null, ids: {'fast'}, warnings: []),
    );
    const gem = SkillGem(id: 'fast', name: 'Quick', support: true);
    expect(group(null).isAvailableSupport(gem), isTrue);
    expect(group(1).isAvailableSupport(gem), isTrue);
    expect(group(0).isAvailableSupport(gem), isFalse);
    expect(group(0).supportRestriction(gem), 'Нет свободных ячеек поддержки');
  });
}
