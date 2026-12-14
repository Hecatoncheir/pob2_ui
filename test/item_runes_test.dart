import 'package:flutter_test/flutter_test.dart';
import 'package:pob2_ui/domain/equipment_item.dart';

void main() {
  test('Замена рун сохраняет прочие свойства и удаляет старые строки', () {
    const base = 'Rare\nНазвание\nPlate\n+30 to maximum Life';
    final item = EquipmentItem.fromJson({
      'name': 'Plate',
      'raw': '$base\nГнёзда рун: 2\nРуна: RuneFire\nRune: RuneCold',
    });
    expect(
      item.withRunes(1, ['RuneFire']),
      '$base\nRune sockets: 1\nRune: RuneFire',
    );
    expect(item.withRunes(0, []), base);
    expect(
      item.withRunes(2, ['', 'RuneCold']),
      '$base\nRune sockets: 2\nRune: RuneCold',
    );
  });
}
