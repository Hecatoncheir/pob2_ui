import 'dart:convert';
import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pob2_ui/data/league_service.dart';
import 'package:pob2_ui/ui/league_cubit.dart';
import 'package:pob2_ui/ui/league_dialog.dart';

class _Local extends LeagueService {
  _Local() : super('', Directory.systemTemp);
  final requests = <List<String>>[];
  @override
  Future<LeagueJson> run(List<String> args, {LeagueBuild? build}) async {
    requests.add(args);
    return {
      'from': {'league': 'Conquerors of Wraeclast', 'tree': '1.0.0'},
      'changes': {
        'nodes': {
          'added': 540,
          'removed': 111,
          'changed': 1248,
          'entries': [
            {
              'id': 'skill',
              'name': 'Узел',
              'fields': ['свойства'],
              'before': ['+1'],
              'after': ['+2'],
            },
          ],
        },
      },
      if (build != null)
        'conflicts': ['Нужна проверка узла']
      else ...{
        'issueDiff': {
          'added': [
            {'message': 'Новое свойство', 'path': 'group.1'},
          ],
          'removed': [],
        },
        'preview': 'ok',
        'progressionSteps': 12,
        'stages': [
          {
            'before': {
              'stats': {'Life': 60},
            },
            'after': {
              'level': 6,
              'stats': {'Life': 70},
              'warnings': 1,
            },
          },
        ],
        'status': 'partial',
        'before': {'Life': 350, 'FireResist': 75, 'SpiritReserved': 30},
        'after': {'Life': 360, 'FireResist': 60},
      },
    };
  }
}

void main() {
  testWidgets(
    'Смена лиги показывает изменения и сбрасывает проверку при смене сборки',
    (tester) async {
      final service = _Local();
      final cubit = LeagueCubit(service);
      addTearDown(cubit.close);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BlocProvider.value(value: cubit, child: const LeagueDialog()),
          ),
        ),
      );
      expect(find.text('Сохранить копию XML'), findsNothing);
      await tester.tap(find.text('Сравнить'));
      await tester.pumpAndSettle();
      expect(service.requests.single, ['compare', '--from', '1.0.0']);
      expect(find.text('Сохранить копию XML'), findsOneWidget);
      expect(find.text('540  /  111  /  1248'), findsOneWidget);
      expect(find.text('До и после переноса'), findsOneWidget);
      expect(find.text('Проверено этапов прокачки · 12'), findsOneWidget);
      expect(find.text('60%'), findsOneWidget);
      expect(find.text('Резерв духа'), findsOneWidget);
      expect(find.textContaining('Часть механик не учтена'), findsOneWidget);
      await tester.ensureVisible(find.text('Показатели этапов'));
      await tester.tap(find.text('Показатели этапов'));
      await tester.pumpAndSettle();
      expect(find.text('Этап 1 · уровень 6'), findsOneWidget);
      expect(find.textContaining('DPS ротации не рассчитан'), findsOneWidget);
      await tester.ensureVisible(find.text('Узлы'));
      await tester.tap(find.text('Узлы'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Стало · +2'), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('league-search')),
        'no-such-id',
      );
      await tester.pumpAndSettle();
      expect(find.text('Совпадений нет'), findsOneWidget);
      await tester.tap(find.text('Закрыть').last);
      await tester.pumpAndSettle();
      cubit.selectBuild((name: 'Маг', read: () async => ''));
      await tester.pumpAndSettle();
      expect(find.text('Сохранить копию XML'), findsNothing);
      await cubit.compare();
      await tester.pumpAndSettle();
      expect(find.textContaining('Нужна проверка узла'), findsOneWidget);
      expect(find.text('Сохранить копию XML'), findsNothing);
    },
  );

  testWidgets('Смена лиги показывает новые ограничения и источник', (
    tester,
  ) async {
    final report = await _Local().run([]);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: LeagueResult(report)),
        ),
      ),
    );
    await tester.tap(find.text('Ограничения · появилось 1, исчезло 0'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Новое свойство · group.1'), findsOneWidget);
  });

  final exe = Platform.environment['POB2_LEAGUE_TEST_EXECUTABLE'];
  test('Полный снимок, повторное чтение и безопасная копия XML', () async {
    final home = await Directory.systemTemp.createTemp('league-');
    addTearDown(() => home.delete(recursive: true));
    final service = LeagueService(exe!, home);
    await service.remember();
    await service.remember();
    final auto = await service.archive.list().single;
    final doc = jsonDecode(await File(auto.path).readAsString()) as LeagueJson;
    final baseline = doc['baseline'] as LeagueJson;
    expect(baseline.containsKey('xml'), isFalse);
    final history = await service.run(['compare', '--from', '1.0.0']);
    expect((history['changes'] as LeagueJson).containsKey('gems'), isFalse);
    final build = (
      name: 'Воин',
      read: () async => '<PathOfBuilding2><Build className="Warrior" level="20"/><Tree><Spec classId="6" nodes="47175,3936" treeVersion="1.0.0"/></Tree><Skills><SkillSet id="1"/></Skills><Items><ItemSet id="1"/></Items><Config><ConfigSet id="1"/></Config><Notes>Пример</Notes></PathOfBuilding2>',
    );
    final file = File('${home.path}/воин.json');
    await service.run(['snapshot', '--out', file.path], build: build);
    final args = ['compare', '--from', file.path];
    final review = await service.run(args);
    expect(review['before'], review['after']);
    final copy = File('${home.path}/копия.xml');
    final out = [
      ...args,
      '--out',
      copy.path,
      '--expect',
      review['preview'] as String,
    ];
    await expectLater(
      service.run([...args, '--out', copy.path, '--expect', 'stale']),
      throwsFormatException,
    );
    expect(await copy.exists(), isFalse);
    await service.run(out);
    final saved = await copy.readAsString();
    expect(saved, contains('Пример'));
    expect(saved, contains('dataRevision='));
    await expectLater(service.run(out), throwsFormatException);
    expect(await copy.readAsString(), saved);
  }, skip: exe == null);
}
