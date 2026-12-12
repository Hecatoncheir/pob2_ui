import 'dart:io';

import '../domain/component.dart';
import 'bundled_engine.dart';
import 'component_source.dart';
import 'engine_maintenance.dart';
import 'installation_store.dart';
import 'process_service.dart';
import 'profile_cleanup.dart';
import 'profile_use.dart';

class EngineComponents implements ComponentSource {
  EngineComponents({
    required this.store,
    this.profileUse,
    String? executable,
    this.processes = const ProcessService(),
  }) : executable = executable ?? defaultEngineExecutable();

  @override
  final InstallationStore store;
  @override
  final ProfileUse? profileUse;
  final String executable;
  final ProcessService processes;
  @override
  Installations active = {};
  @override
  late final profileCleanup = ProfileCleanup(store, active: () => active);

  @override
  List<Component> get requiredComponents => const [];

  @override
  String get engineExecutable => executable;

  @override
  Map<Component, Release> availableReleases() => const {};
  @override
  bool needsInstall(Component component, Release release) => false;
  @override
  Future<void> load() async => store.root.create(recursive: true);
  @override
  Future<List<Installations>> installedPairs() async => const [];
  @override
  Future<void> installPair(
    Map<Component, Release> releases,
    void Function(String) log, {
    Future<void> Function(Installations)? validate,
    void Function(ComponentInstallStage)? onStage,
  }) async {
    if (releases.isNotEmpty)
      throw UnsupportedError('Внешний движок не требуется');
    await validate?.call(active);
  }

  @override
  Future<void> rollback({
    Future<void> Function(Installations)? validate,
  }) async =>
      throw UnsupportedError('Нет предыдущей версии локального каталога');
  @override
  Future<void> selectInstalled(
    Component component,
    String commit, {
    Future<void> Function(Installations)? validate,
  }) => rollback(validate: validate);
  @override
  Future<Map<String, dynamic>> doctor([Installations? installations]) =>
      EngineMaintenance(executable, processes: processes).doctor();
  @override
  Future<CleanupResult> cleanProfile(Set<CleanupEntry> selected) {
    final use = profileUse;
    if (use == null) throw StateError('Очистка профиля сейчас недоступна.');
    return use.exclusively(store.root, () async {
      final lock = await File.fromUri(store.root.uri.resolve('.install.lock'))
          .open(mode: FileMode.append);
      try {
        await lock.lock(FileLock.exclusive);
        return await profileCleanup.apply(selected);
      } finally {
        await lock.close();
      }
    });
  }
}
