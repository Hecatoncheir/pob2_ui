import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pob2_ui/data/build_library.dart';
import 'package:pob2_ui/data/installation_store.dart';
import 'package:pob2_ui/data/workbench_client.dart';
import 'package:pob2_ui/domain/build_card_appearance.dart';
import 'package:pob2_ui/domain/library_entry.dart';
import 'package:pob2_ui/ui/app.dart';
import 'package:pob2_ui/ui/core/spark_art.dart';
import 'package:pob2_ui/ui/workshop_cubit.dart';
import 'package:pob2_ui/ui/workshop_state.dart';

import 'support/legacy/component_repository.dart';
import 'support/temporary_directory.dart';
import 'support/workshop_fixture.dart';

class _WidgetLibrary extends BuildLibrary {
  _WidgetLibrary(super.data);

  LibraryState? saved;

  @override
  Future<void> writeIndex(LibraryState state, {bool backup = true}) async {
    saved = state;
  }
}

void main() {
  late Directory root;
  late LibraryState initial;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('pob2-library-appearance-');
    addTearDown(() => removeTemporaryDirectory(root));
    final builds = BuildLibrary(root);
    final first = await builds.save(
      LibraryState(),
      fixture,
      '<build value="1"/>',
      title: 'Огненная ведьма',
    );
    initial = await builds.save(
      LibraryState(entries: first.entries),
      fixture,
      '<build value="2"/>',
      title: 'Ледяная ведьма',
    );
  });

  testWidgets('Карточка показывает местное время изменения до секунды', (
    tester,
  ) async {
    final saved = initial.entries.first;
    final entry = LibraryEntry.fromJson({
      ...saved.toJson(),
      'updated': DateTime(2026, 2, 3, 4, 5, 6, 789).toUtc().toIso8601String(),
    });
    final model = WorkshopCubit(
      ComponentRepository(store: InstallationStore(root)),
      WorkbenchClient(),
      library: _WidgetLibrary(root),
      initialState: WorkshopState(library: LibraryState(entries: [entry])),
    );
    addTearDown(model.close);

    await tester.pumpWidget(PobApp(model: model));
    await tester.pumpAndSettle();
    await _tap(tester, find.byKey(const ValueKey('page-library')));

    expect(find.text('03.02.2026 04:05:06'), findsOneWidget);
  });

  testWidgets('Фильтры совместимы с таблицей, выбор вида переживает переход', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1240, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final entries = [
      LibraryEntry.fromJson({
        ...initial.entries.first.toJson(),
        'ascendancy': 'Lich',
        'league': 'Standard',
        'appearance': {'color': 'purple', 'icon': 'minion'},
      }),
      LibraryEntry.fromJson({
        ...initial.entries.last.toJson(),
        'class': 'Monk',
        'ascendancy': 'Invoker',
      }),
    ];
    final model = WorkshopCubit(
      ComponentRepository(store: InstallationStore(root)),
      WorkbenchClient(),
      library: _WidgetLibrary(root),
      initialState: WorkshopState(library: LibraryState(entries: entries)),
    );
    addTearDown(model.close);
    await tester.pumpWidget(PobApp(model: model));
    await tester.pumpAndSettle();
    final library = find.byKey(const ValueKey('page-library'));
    await _tap(tester, library);
    final first = find.byKey(ValueKey('build-card-${entries.first.id}'));
    final second = find.byKey(ValueKey('build-card-${entries.last.id}'));
    expect(tester.getSize(first).height, lessThan(180));
    expect(second, findsOneWidget);

    await _tap(tester, find.byKey(const Key('library-filters')));
    Future<void> filter(String name, String value) async {
      await _tap(tester, find.byKey(ValueKey('library-filter-$name')));
      await _tap(tester, find.text(value).last);
    }

    await filter('characterClass', 'Witch');
    await filter('ascendancy', 'Lich');
    await _tap(tester, find.byKey(const Key('library-filter-color-purple')));
    await filter('icon', 'Приспешник');
    await filter('league', 'Standard');
    expect(first, findsOneWidget);
    expect(second, findsNothing);
    await _tap(tester, find.byKey(const Key('library-layout-table')));
    final row = find.byKey(ValueKey('build-table-row-${entries.first.id}'));
    final otherRow = find.byKey(ValueKey('build-table-row-${entries.last.id}'));
    expect(row, findsOneWidget);
    expect(otherRow, findsNothing);

    await _tap(tester, find.text('Сбросить фильтры'));
    expect(otherRow, findsOneWidget);
    await _tap(tester, find.byKey(const Key('library-filters')));
    await tester.binding.setSurfaceSize(const Size(360, 800));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      row,
      120,
      scrollable: find
          .descendant(
            of: find.byKey(const Key('library-scroll')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(row, findsOneWidget);
    await _tap(
      tester,
      find.byKey(ValueKey('build-table-menu-${entries.first.id}')),
    );
    expect(find.text('Заметки к сборке'), findsOneWidget);
    await tester.binding.setSurfaceSize(const Size(1240, 900));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    await _tap(tester, find.byKey(const ValueKey('page-workspace')));
    await _tap(tester, library);
    expect(row, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Заголовок даты разворачивает порядок сборок в таблице', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1240, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final entries = [
      LibraryEntry.fromJson({
        ...initial.entries.first.toJson(),
        'updated': DateTime(2026, 2, 20, 23, 59).toIso8601String(),
      }),
      LibraryEntry.fromJson({
        ...initial.entries.last.toJson(),
        'updated': DateTime(2026, 2, 20, 12).toIso8601String(),
      }),
    ];
    final model = WorkshopCubit(
      ComponentRepository(store: InstallationStore(root)),
      WorkbenchClient(),
      library: _WidgetLibrary(root),
      initialState: WorkshopState(
        library: LibraryState(entries: entries.reversed.toList()),
      ),
    );
    addTearDown(model.close);
    await tester.pumpWidget(PobApp(model: model));
    await tester.pumpAndSettle();
    await _tap(tester, find.byKey(const Key('page-library')));
    await _tap(tester, find.byKey(const Key('library-layout-table')));
    final first = find.byKey(ValueKey('build-table-row-${entries.first.id}'));
    final second = find.byKey(ValueKey('build-table-row-${entries.last.id}'));
    final updated = find.byKey(const Key('library-sort-updated'));
    expect(tester.getTopLeft(first).dy, lessThan(tester.getTopLeft(second).dy));
    expect(
      find.descendant(
        of: updated,
        matching: find.byIcon(Icons.arrow_downward_rounded),
      ),
      findsOneWidget,
    );
    await _tap(tester, updated);
    expect(tester.getTopLeft(second).dy, lessThan(tester.getTopLeft(first).dy));
    await tester.binding.setSurfaceSize(const Size(360, 800));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: updated,
        matching: find.byIcon(Icons.arrow_upward_rounded),
      ),
      findsOneWidget,
    );
    await _tap(tester, updated);
    expect(tester.getTopLeft(first).dy, lessThan(tester.getTopLeft(second).dy));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Оформление применяется к одной карточке и сбрасывается', (
    tester,
  ) async {
    final library = _WidgetLibrary(root);
    final model = WorkshopCubit(
      ComponentRepository(store: InstallationStore(root)),
      WorkbenchClient(),
      library: library,
      initialState: WorkshopState(library: initial),
    );
    addTearDown(model.close);
    final selected = initial.entries.first.id;
    final other = initial.entries.last.id;
    const defaults = (BuildCardIcon.gem, BuildCardColor.none);
    const custom = (BuildCardIcon.sword, BuildCardColor.lightPurple);

    await tester.pumpWidget(PobApp(model: model));
    await tester.pumpAndSettle();
    await _tap(tester, find.byKey(const ValueKey('page-library')));
    final initialColor = _surfaceColor(tester, selected);
    final otherColor = _surfaceColor(tester, other);
    final edit = find.byKey(ValueKey('build-appearance-$selected'));
    final gem = _art(edit, 'illustrations/gem');
    expect(gem, findsOneWidget);

    await _tap(tester, edit);
    await _tap(tester, find.byKey(const ValueKey('build-icon-sword')));
    await _tap(tester, find.byKey(const ValueKey('build-color-lightPurple')));
    expect(_appearance(model.state.library, selected), defaults);
    await _tap(tester, find.text('Сохранить'));

    expect(_appearance(model.state.library, selected), custom);
    expect(_appearance(library.saved!, selected), custom);
    expect(_appearance(model.state.library, other), defaults);
    expect(_art(edit, 'icons/sword'), findsOneWidget);
    expect(_surfaceColor(tester, selected), isNot(initialColor));
    expect(_surfaceColor(tester, other), otherColor);

    await _tap(tester, edit);
    await _tap(tester, find.byKey(const ValueKey('build-icon-frost')));
    await _tap(tester, find.byKey(const ValueKey('build-color-blue')));
    await _tap(tester, find.text('Отмена'));
    expect(_appearance(model.state.library, selected), custom);

    await _tap(tester, edit);
    await _tap(tester, find.byKey(const ValueKey('build-icon-gem')));
    await _tap(tester, find.byKey(const ValueKey('build-color-none')));
    await _tap(tester, find.text('Сохранить'));
    expect(_appearance(library.saved!, selected), defaults);
    expect(_surfaceColor(tester, selected), initialColor);
    expect(gem, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Название меняется прямо в оформлении закрытой сборки', (
    tester,
  ) async {
    final library = _WidgetLibrary(root);
    final model = WorkshopCubit(
      ComponentRepository(store: InstallationStore(root)),
      WorkbenchClient(),
      library: library,
      initialState: WorkshopState(library: initial),
    );
    addTearDown(model.close);
    final active = initial.activeId;
    final edited = initial.entries.last.id;
    final edit = find.byKey(ValueKey('build-appearance-$edited'));
    final field = find.byKey(const Key('card-build-title'));
    final save = find.widgetWithText(FilledButton, 'Сохранить');

    await tester.pumpWidget(PobApp(model: model));
    await tester.pumpAndSettle();
    await _tap(tester, find.byKey(const ValueKey('page-library')));
    await _tap(tester, edit);
    expect(tester.widget<TextField>(field).controller!.text, 'Огненная ведьма');
    await tester.enterText(field, '  ');
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(save).onPressed, isNull);

    await tester.enterText(field, 'Черновик названия');
    await _tap(tester, find.text('Отмена'));
    expect(model.state.library.requireEntry(edited).title, 'Огненная ведьма');

    await _tap(tester, edit);
    await tester.enterText(field, '  Ведьма с огненным шаром  ');
    await _tap(tester, find.byKey(const ValueKey('build-icon-fire')));
    await _tap(tester, save);

    expect(model.state.error, isNull);
    expect(model.state.library.activeId, active);
    expect(
      library.saved!.requireEntry(edited).title,
      'Ведьма с огненным шаром',
    );
    expect(
      library.saved!.requireEntry(edited).appearance.icon,
      BuildCardIcon.fire,
    );
    expect(find.text('Ведьма с огненным шаром'), findsOneWidget);
  });
}

Future<void> _tap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Finder _art(Finder ancestor, String name) => find.descendant(
  of: ancestor,
  matching: find.byWidgetPredicate(
    (widget) => widget is SparkArt && widget.name == name,
  ),
);

(BuildCardIcon, BuildCardColor) _appearance(LibraryState library, String id) {
  final style = library.entries
      .firstWhere((entry) => entry.id == id)
      .appearance;
  return (style.icon, style.color);
}

Color? _surfaceColor(WidgetTester tester, String id) => tester
    .widget<Material>(
      find
          .descendant(
            of: find.byKey(ValueKey('build-card-$id')),
            matching: find.byType(Material),
          )
          .first,
    )
    .color;
