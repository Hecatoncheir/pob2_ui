import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pob2_ui/data/engine_components.dart';
import 'package:pob2_ui/data/game_dictionary_repository.dart';
import 'package:pob2_ui/data/installation_store.dart';
import 'package:pob2_ui/data/language_preferences.dart';
import 'package:pob2_ui/data/workbench_client.dart';
import 'package:pob2_ui/domain/app_language.dart';
import 'package:pob2_ui/ui/app.dart';
import 'package:pob2_ui/ui/core/app_text.dart';
import 'package:pob2_ui/ui/language_bloc.dart';
import 'package:pob2_ui/ui/tree_canvas.dart';
import 'package:pob2_ui/ui/workshop_cubit.dart';

const _damagedHelmet =
    'Rarity: RARE\n???? ????\nImperial Greathelm\n'
    'Item Level: 80\n+50 to maximum Life';
const _namedArmour =
    'Rarity: RARE\nTide Song\nSacramental Robe\n'
    'Item Level: 80\n+30 to maximum Mana';
const _imageKey = Key('item-names-image');

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'Языки PoB II: предметы, поиск дерева, настройки и сохранность Lua',
    (tester) async {
      if (!Platform.environment.containsKey('POB2_UI_HOME')) {
        throw StateError('Нужен отдельный профиль POB2_UI_HOME');
      }
      final root = InstallationStore.defaultRoot();
      final model = WorkshopCubit(
        EngineComponents(store: InstallationStore(root)),
        WorkbenchClient(),
      );
      final preferences = LanguagePreferences(root);
      final language = LanguageBloc(
        preferences,
        GameDictionaryRepository(root),
      );
      addTearDown(model.close);
      addTearDown(language.close);
      await model.initialize();
      expect(
        model.ready,
        isTrue,
        reason: 'Для проверки должна быть установлена PoB',
      );
      expect(await model.loadClasses(), isTrue, reason: model.state.error);
      final witch = model.state.classes.firstWhere((c) => c['name'] == 'Witch');
      await model.createBuild(
        witch['id'] as int,
        90,
        name: 'Названия предметов',
      );
      await model.equipItem('Helmet', raw: _damagedHelmet);
      await model.equipItem('Body Armour', raw: _namedArmour);
      expect(model.state.error, isNull);
      final xml = await model.exportXml();
      final report = jsonEncode(model.state.report!.raw);
      final stats = model.state.report!.stats;
      await tester.pumpWidget(
        RepaintBoundary(
          key: _imageKey,
          child: PobApp(model: model, language: language),
        ),
      );
      await tester.pumpAndSettle();
      for (final value in AppLanguage.values) {
        language.add(LanguageSelected(value));
        await _waitLanguage(tester, language, value);
        await language.pendingSave;
        expect(await preferences.load(), value);
        await _checkItemNames(tester, language, value);
        await _checkTreeSearch(
          tester,
          language.state.dictionary!.translate('Intelligence'),
        );
        await _checkSettings(tester, value);
        expect(await model.exportXml(), xml);
        expect(jsonEncode(model.state.report!.raw), report);
      }
      await model.importXml(xml!);
      expect(model.state.error, isNull);
      expect(model.state.report!.stats, stats);
      expect(model.state.report!.items.first['name'], '???? ????');
      expect(model.state.report!.items.last['name'], 'Tide Song');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    },
    timeout: const Timeout(Duration(minutes: 8)),
  );
}

Future<void> _checkItemNames(
  WidgetTester tester,
  LanguageBloc language,
  AppLanguage value,
) async {
  await tester.tap(find.byKey(const ValueKey('tab-items')));
  await tester.pumpAndSettle();
  expect(find.textContaining('????'), findsNothing);
  expect(find.text('Tide Song'), findsOneWidget);
  final helmet = language.state.dictionary!.translate('Imperial Greathelm');
  expect(find.text(helmet), findsOneWidget);
  if (value != AppLanguage.russian) {
    expect(find.text('Сборка рассчитана исходным Lua'), findsNothing);
  }
  await _capture(tester, value.code);
}

Future<void> _checkTreeSearch(WidgetTester tester, String query) async {
  await tester.tap(find.byKey(const ValueKey('tab-tree')));
  await tester.pumpAndSettle();
  final field = find.byKey(const Key('tree-search'));
  await tester.tap(field);
  await tester.pump();
  await tester.enterText(field, query);
  await tester.pump();
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await tester.pumpAndSettle();
  final painter = tester
      .widgetList<CustomPaint>(find.byType(CustomPaint))
      .map((widget) => widget.painter)
      .whereType<TreePainter>()
      .first;
  expect(painter.query, query);
  expect(painter.matches, contains(painter.selected));
  final names = painter.matches!.map((id) => painter.scene.nodes[id]?.name);
  expect(names, anyOf(contains('Intelligence'), contains(query)));
}

Future<void> _checkSettings(WidgetTester tester, AppLanguage value) async {
  await tester.tap(find.byKey(const Key('appearance-settings')));
  await tester.pumpAndSettle();
  expect(find.text(value.label), findsWidgets);
  final motion = find.byWidgetPredicate(
    (widget) =>
        widget is AppText &&
        widget.data == 'Системное уменьшение движения имеет приоритет',
  );
  await tester.ensureVisible(motion);
  await tester.pumpAndSettle();
  final paragraph = tester.renderObject<RenderParagraph>(
    find.descendant(of: motion, matching: find.byType(RichText)),
  );
  expect(paragraph.didExceedMaxLines, isFalse);
  expect(tester.takeException(), isNull);
  await _capture(tester, 'settings-${value.code}');
  await tester.tap(
    find.byWidgetPredicate(
      (widget) => widget is AppText && widget.data == 'Готово',
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _waitLanguage(
  WidgetTester tester,
  LanguageBloc bloc,
  AppLanguage language,
) async {
  for (var attempt = 0; attempt < 600; attempt++) {
    await tester.pump(const Duration(milliseconds: 100));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    if (bloc.state.language == language &&
        !bloc.state.loading &&
        bloc.state.dictionary != null) {
      expect(bloc.state.error, isNull);
      await tester.pumpAndSettle();
      return;
    }
    if (bloc.state.error != null) fail(bloc.state.error!);
  }
  fail('Не загрузился язык ${language.code}');
}

Future<void> _capture(WidgetTester tester, String language) async {
  await tester.runAsync(() async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(_imageKey),
    );
    final picture = await boundary.toImage();
    final bytes = await picture.toByteData(format: ui.ImageByteFormat.png);
    final file = File(
      'build/review/item-names-$language-${Platform.operatingSystem}.png',
    );
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes!.buffer.asUint8List());
    picture.dispose();
  });
}
