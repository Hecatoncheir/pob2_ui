import 'dart:io';
import 'dart:async';

import 'data/league_service.dart';

import 'package:flutter/services.dart';

import 'ui/core/spark_theme.dart';
import 'ui/native_planner.dart';

import 'data/appearance_repository.dart';
import 'data/bundled_engine.dart';
import 'data/client_catalog.dart';
import 'data/game_pack.dart';
import 'data/engine_library_metadata.dart';
import 'domain/engine_session.dart';
import 'installer_check.dart';
import 'ui/appearance_bloc.dart';

import 'package:material_ui/material_ui.dart';

import 'data/startup_health.dart';
import 'ui/app_update_cubit.dart';

import 'data/engine_components.dart';
import 'data/engine_session_client.dart';
import 'data/installation_store.dart';
import 'data/process_service.dart';
import 'data/proxy_http_overrides.dart';
import 'data/proxy_preferences.dart';
import 'data/workbench_client.dart';
import 'data/pob_build_library.dart';
import 'data/pob_window_repository.dart';
import 'data/profile_use.dart';
import 'ui/app.dart';
import 'ui/workshop_cubit.dart';
import 'data/language_preferences.dart';
import 'data/game_dictionary_repository.dart';
import 'ui/language_bloc.dart';
import 'data/interface_scale_repository.dart';
import 'ui/interface_scale_bloc.dart';
import 'data/workspace_preferences_repository.dart';
import 'ui/workspace_preferences_bloc.dart';
import 'ui/exit_protection.dart';
import 'ui/proxy_cubit.dart';

void _runOffline() {
  WidgetsFlutterBinding.ensureInitialized();
  const MethodChannel('pob2_ui/window').setMethodCallHandler((call) async {
    if (call.method != 'requestClose') throw MissingPluginException();
    return true;
  });
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'PoB II · Автономный расчёт',
      theme: Spark.theme(),
      darkTheme: Spark.theme(brightness: Brightness.dark),
      home: const NativePlanner(),
    ),
  );
}

// Полная мастерская и компактный планировщик используют один локальный движок.
bool useNativePlanner(List<String> arguments, {bool installerCheck = false}) =>
    !installerCheck && arguments.contains('--planner');

Future<void> main(List<String> arguments) async {
  if (useNativePlanner(
    arguments,
    installerCheck: _installerCheckStage() != null,
  )) {
    _runOffline();
    return;
  }
  await _runWorkshop(arguments);
}

Future<void> _runWorkshop(List<String> arguments) async {
  final check = _installerCheckStage();
  final root = ClientCatalog.profile();
  final progress = check == null ? null : InstallerCheckProgress(root, check);
  progress?.record('startup');
  WidgetsFlutterBinding.ensureInitialized();
  if (!await checkUpdateEngine(arguments)) exit(1);
  final proxy = await _configureProxy(root, check);
  final clientData = await ClientCatalog(root).resolveCatalog();
  final clientArt = await GamePack(root, GameFile.pictures).forReading();
  Map<String, String> engineEnvironment() => {
    if (clientData != null) 'POB2_GAME_DATA': clientData.absolute.path,
    if (clientArt != null) 'POB2_GAME_ART': clientArt.absolute.path,
    if (check == null) ...proxy.state.engineEnvironment,
    'POB2_ENGINE_LIBRARY_DIR': root.absolute.path,
  };
  final model = await _openWorkshop(root, check, engineEnvironment);
  final updates = AppUpdateCubit(root: model.components.store.root);
  final preferences = AppearanceRepository(model.components.store.root);
  final appearance = AppearanceBloc(
    preferences,
    initialTheme: await preferences.load(),
  );
  final languagePreferences = LanguagePreferences(model.components.store.root);
  final language = LanguageBloc(
    languagePreferences,
    GameDictionaryRepository(model.components.store.root),
    initialLanguage: await languagePreferences.load(),
  );
  final scalePreferences = InterfaceScaleRepository(
    model.components.store.root,
  );
  final interfaceScale = InterfaceScaleBloc(
    scalePreferences,
    initialPercent: await scalePreferences.load(),
  );
  final workspaceRepository = WorkspacePreferencesRepository(
    model.components.store.root,
  );
  final workspacePreferences = WorkspacePreferencesBloc(
    workspaceRepository,
    initial: await workspaceRepository.load(),
  );
  final initialization = model.initialize();
  runApp(
    ExitProtection(
      model: model,
      child: PobApp(
        model: model,
        updates: updates,
        appearance: appearance,
        language: language,
        interfaceScale: interfaceScale,
        workspacePreferences: workspacePreferences,
        proxy: proxy,
        initialization: check == null ? initialization : null,
      ),
    ),
  );
  WidgetsBinding.instance.addPostFrameCallback((_) async {
    await markStartupHealthy(arguments);
    if (check != null) {
      progress!.record('first-frame');
      exit(await checkInstalledBuild(model, initialization, check, progress));
    }
    unawaited(updates.initialize(offline: arguments.contains('--offline')));
    _rememberLeague(model, root, clientData);
    if (arguments.contains('--mcp-editor')) {
      await initialization;
      await model.waitForPrimarySession();
      await model.mcpEditor.enable();
    }
  });
  if (check == null) language.add(const LanguageLoadRequested());
}

void _rememberLeague(WorkshopCubit model, Directory root, File? clientData) {
  if (clientData == null) return;
  final service = LeagueService(
    model.components.engineExecutable ?? model.engine.executable,
    root,
  );
  unawaited(service.rememberAtStartup());
}

Future<ProxyCubit> _configureProxy(Directory root, String? check) async {
  final preferences = ProxyPreferences(root);
  final proxy = ProxyCubit(preferences, initial: await preferences.load());
  HttpOverrides.global = switch (check) {
    'restore' || 'cleanup' => OfflineInstallerCheck(),
    _ => ProxyHttpOverrides(() => proxy.state),
  };
  return proxy;
}

Future<WorkshopCubit> _openWorkshop(
  Directory root,
  String? check,
  Map<String, String> Function() engineEnvironment,
) async {
  final executable = defaultEngineExecutable();
  final components = EngineComponents(
    store: InstallationStore(root),
    profileUse: await ProfileUse.open(root),
    executable: executable,
    processes: ProcessService(environment: engineEnvironment),
  );
  WorkbenchClient createWorkbench() =>
      WorkbenchClient(executable, engineEnvironment);
  return WorkshopCubit(
    components,
    createWorkbench(),
    createEngine: createWorkbench,
    openEngineSession: (options) =>
        EngineSessionClient.open(options, environment: engineEnvironment()),
    pobWindow: PobWindowRepository(engineExecutable: executable),
    library: PobBuildLibrary(
      root,
      metadata: EngineLibraryMetadata(executable, root),
    ),
    primaryEngine: _primaryEngineOptions(root, check, executable),
    deferTree: true,
  );
}

EngineOptions? _primaryEngineOptions(
  Directory root,
  String? installerCheck,
  String executable,
) {
  if (installerCheck == 'link') return null;
  return EngineOptions(
    executable: executable,
    profile: 'pob2-ui',
    runtimeDirectory: Directory.fromUri(root.uri.resolve('engine-run/')).path,
    dataDirectory: Directory.fromUri(root.uri.resolve('engine-data/')).path,
  );
}

String? _installerCheckStage() {
  final environment = Platform.environment;
  if (environment['POB2_UI_HOME']?.isNotEmpty != true) return null;
  return switch (environment['POB2_UI_INSTALLER_CHECK']) {
    final stage?
        when const {'save', 'restore', 'link', 'cleanup'}.contains(stage) =>
      stage,
    _ => null,
  };
}
