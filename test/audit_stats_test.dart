import 'package:flutter_test/flutter_test.dart';
import 'package:pob2_ui/domain/build_report.dart';

void main() {
  test('Эталон сохраняет нули, исключает заметки и нечисловые поля', () {
    final report = BuildReport.fromJson({
      'source': 'ggg-native',
      'stats': {
        'Life': 1274,
        'Spirit': 0,
        'FullDPS': 1.25,
        'x': double.nan,
        'label': 'имя',
      },
      'notes': 'заметка',
    });
    expect(report.auditStats, {'Life': 1274, 'Spirit': 0, 'FullDPS': 1.25});
  });
}
