import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;

import 'support/legacy/component_repository.dart';

import 'package:pob2_ui/data/installation_store.dart';
import 'package:pob2_ui/data/workbench_client.dart';
import 'package:pob2_ui/data/pob_build_library.dart';
import 'package:pob2_ui/data/pob_build_locations.dart';
import 'package:pob2_ui/data/pob_window_repository.dart';
import 'package:pob2_ui/data/setup_preferences.dart';
import 'package:pob2_ui/domain/component.dart';
import 'package:pob2_ui/ui/workshop_cubit.dart';

import 'support/temporary_directory.dart';

class _WindowWithoutBridge extends PobWindowRepository {
  int checks = 0;

  @override
  bool get supported => true;

  @override
  Future<String> buildDirectory(Installations components) async {
    checks++;
    throw StateError('Нет связи с окном PoB');
  }
}

void main() {
  late Directory profile;

  setUp(
    () async => profile = await Directory.systemTemp.createTemp('pob2-setup-'),
  );
  tearDown(() => removeTemporaryDirectory(profile));

  Future<String> makeBuilds(String parent) async {
    final folder = Directory(
      path.join(parent, 'Path of Building (PoE2)', 'Builds'),
    );
    await folder.create(recursive: true);
    return folder.resolveSymbolicLinks();
  }

  test(
    'При недоступном мосте подключаются системные Документы Windows',
    () async {
      final documents = path.join(profile.path, 'Другие документы');
      final expected = await makeBuilds(documents);
      final components = ComponentRepository(store: InstallationStore(profile));
      components.active = {
        for (final component in Component.values)
          component: Installation(
            tag: 'test',
            commit: 'test',
            directory: profile.path,
          ),
      };
      final window = _WindowWithoutBridge();
      final model = WorkshopCubit(
        components,
        WorkbenchClient(),
        library: PobBuildLibrary(profile),
        pobWindow: window,
        buildLocations: PobBuildLocations(
          () async => (paths: [expected], suggested: null),
        ),
      );
      addTearDown(model.close);

      await model.detectPobBuildFolder();
      expect(window.checks, 1);
      expect(model.sharedLibrary?.directory, expected);
      expect(model.state.error, isNull);
    },
  );

  test('При нескольких папках нужен выбор пользователя', () async {
    final locations = PobBuildLocations(
      () async => (paths: ['/first', '/second'], suggested: null),
    );
    await expectLater(locations.find(), throwsStateError);
  });

  test('Создаётся и сохраняется папка, предложенная PoB2Engine', () async {
    final folder = Directory(path.join(profile.path, 'Documents', 'PoE2'));
    final model = WorkshopCubit(
      ComponentRepository(store: InstallationStore(profile)),
      WorkbenchClient(),
      library: PobBuildLibrary(profile),
      buildLocations: PobBuildLocations(
        () async => (paths: <String>[], suggested: folder.path),
      ),
    );
    addTearDown(model.close);

    await model.initialize();

    final expected = await folder.resolveSymbolicLinks();
    expect(model.state.error, isNull);
    expect(model.buildFolderReady, isTrue);
    expect(model.sharedLibrary?.directory, expected);
    final reopened = PobBuildLibrary(profile);
    await reopened.load();
    expect(reopened.directory, expected);
  });

  test('Ранее выбранная папка сохраняется при запуске', () async {
    final chosen = await Directory(path.join(profile.path, 'chosen')).create();
    final library = PobBuildLibrary(profile);
    await library.configure(chosen.path);
    final model = WorkshopCubit(
      ComponentRepository(store: InstallationStore(profile)),
      WorkbenchClient(),
      library: PobBuildLibrary(profile),
      buildLocations: PobBuildLocations(
        () async => throw StateError('Папка уже выбрана'),
      ),
    );
    addTearDown(model.close);

    await model.initialize();

    expect(model.state.error, isNull);
    expect(model.sharedLibrary?.directory, await chosen.resolveSymbolicLinks());
  });

  test('Отметка показа мастера переживает перезапуск', () async {
    final preferences = SetupPreferences(profile);
    expect(await preferences.wasShown(), isFalse);
    await preferences.markShown();
    expect(await SetupPreferences(profile).wasShown(), isTrue);
  });
}
