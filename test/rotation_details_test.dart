import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pob2_ui/domain/build_report.dart';
import 'package:pob2_ui/ui/rotation_details.dart';

void main() {
  testWidgets(
    'Пустой план объясняет отсутствие DPS, нулевой урон остаётся числом',
    (tester) async {
      const message = 'Добавьте умение на вкладке «Умения».';
      final data = {
        'source': 'ggg-native',
        'issues': [
          {'path': 'rotation.unavailable', 'code': 'info', 'message': message},
        ],
      };
      final report = BuildReport.fromJson(data);
      expect(report.warnings, isEmpty);
      await tester.pumpWidget(
        MaterialApp(home: Scaffold(body: RotationDetails(report))),
      );
      expect(find.text(message), findsOneWidget);
      expect(
        BuildReport.fromJson({
          ...data,
          'stats': {'FullDPS': 0},
        }).rotationHint,
        isNull,
      );
    },
  );

  testWidgets('Перезарядка показана только у своей группы', (tester) async {
    final report = BuildReport.fromJson({
      'source': 'ggg-native',
      'groups': [
        {'id': 1, 'label': 'Леденящий болт'},
        {'id': 2, 'label': 'Чары'},
      ],
      'stats': {
        'Group1Uses': 9,
        'Group1BoltCount': 2,
        'Group1BoltReloads': 5,
        'Group1BoltReloadSeconds': 0.8,
        'Group1BoltFiringRate': 1.6,
        'Group2GrenadeExplosions': 4,
        'Group2GrenadeDetonations': 2,
        'Group2GrenadesPending': 0,
        'Group2GrenadeFuseSeconds': 3,
        'Group2UsesRemaining': 1,
        'RotationManaLost': 60,
        'ConduitPresenceSeconds': 2.75,
        'Group1ConduitDPS': 140,
        'IgnitedExplosionDPS': 28,
        'Group2Uses': 1,
        'FullDPS': 21,
      },
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: SizedBox(width: 248, child: RotationDetails(report)),
          ),
        ),
      ),
    );
    await tester.tap(find.text('События ротации'));
    await tester.pumpAndSettle();
    expect(find.text('Завершено перезарядок'), findsOneWidget);
    expect(find.text('Взрывов гранат'), findsOneWidget);
    expect(find.text('Досрочных подрывов'), findsOneWidget);
    expect(find.text('Не успели взорваться'), findsOneWidget);
    expect(find.text('2,75'), findsOneWidget);
    expect(find.text('DPS дополнительного взрыва'), findsOneWidget);
    expect(find.text('0,80'), findsOneWidget);
    expect(find.text('5'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('События разделяют завершённые действия и удары в узком окне', (
    tester,
  ) async {
    final report = BuildReport.fromJson({
      'source': 'ggg-native',
      'groups': [
        {'id': 2, 'label': 'Стена льда'},
        {'id': 5, 'label': 'Огненный шторм'},
      ],
      'stats': {
        'RotationSeconds': 10,
        'Group2Uses': 4,
        'Group2Strikes': 0,
        'Group2CrystalExplosions': 0,
        'CrystalExplosions': 0,
        'Group2DPS': 0,
        'Group5Uses': 7,
        'Group5Unfinished': 1,
        'Group5FirstHitSeconds': 1.9,
        'Group5Strikes': 41,
        'Group5DPS': 175.91,
      },
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: SizedBox(width: 248, child: RotationDetails(report)),
          ),
        ),
      ),
    );
    await tester.tap(find.text('События ротации'));
    await tester.pumpAndSettle();
    expect(find.text('41'), findsOneWidget);
    expect(find.text('1,90'), findsOneWidget);
    expect(find.text('Начато без завершения'), findsOneWidget);
    expect(find.textContaining('задержку разрушения'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
