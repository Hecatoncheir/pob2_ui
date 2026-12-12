import '../domain/build_report.dart';
import '../domain/component.dart';
import '../domain/pob_character.dart';
import 'bundled_engine.dart';

typedef PobBuildFolders = ({List<String> paths, String? suggested});

class PobWindowRepository {
  PobWindowRepository({String? engineExecutable})
    : engineExecutable = engineExecutable ?? defaultEngineExecutable();

  final String engineExecutable;

  bool get supported => false;
  bool get canRestart => false;
  Future<List<String>> findInstallations(Installation pob) async => const [];
  Future<PobBuildFolders> discoverBuildFolders() async =>
      (paths: const <String>[], suggested: null);
  Future<void> closeLaunchedWindows() async {}
  Future<String?> checkBridge(Installation pob, String directory) async => null;

  Never _unavailable() =>
      throw UnsupportedError('Внешнее окно не используется в версии 2');
  Future<void> installBridge(Installation pob, String directory) async =>
      _unavailable();
  Future<void> restartAndCheckBridge(
    Installation pob,
    String directory,
  ) async => _unavailable();
  Future<String> readXml(Installations components) async => _unavailable();
  Future<List<PobCharacter>> listCharacters(Installations components) async =>
      _unavailable();
  Future<JsonMap> readCharacter(Installations components, String name) async =>
      _unavailable();
  Future<String> buildDirectory(Installations components) async =>
      _unavailable();
}
