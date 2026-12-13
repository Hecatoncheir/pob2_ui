import 'package:file_selector/file_selector.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:path/path.dart' as path;

import '../data/league_service.dart';
import '../domain/game_version.dart';

class LeagueState {
  const LeagueState({
    this.source,
    this.build,
    this.busy = false,
    this.report,
    this.message,
  });
  final String? source, message;
  final LeagueBuild? build;
  final bool busy;
  final LeagueJson? report;

  LeagueState result({
    bool busy = false,
    LeagueJson? report,
    String? message,
  }) => LeagueState(
    source: source,
    build: build,
    busy: busy,
    report: report,
    message: message,
  );
}

class LeagueCubit extends Cubit<LeagueState> {
  LeagueCubit(this.service) : super(const LeagueState());
  final LeagueService service;
  static const _json = XTypeGroup(
    label: 'Снимок лиги',
    extensions: ['json'],
    uniformTypeIdentifiers: ['public.json'],
  );
  static const _xml = XTypeGroup(
    label: 'Сборка XML',
    extensions: ['xml'],
    uniformTypeIdentifiers: ['public.xml'],
  );

  void selectBuild(LeagueBuild? build) =>
      emit(LeagueState(source: state.source, build: build));
  void selectSource(String? source) =>
      emit(LeagueState(source: source, build: state.build));

  Future<void> checkArchive() async {
    final initial = state;
    try {
      await service.remember();
    } on Exception catch (error) {
      if (!isClosed && state == initial)
        emit(
          initial.result(
            message: 'Не удалось сохранить автоматический снимок. $error',
          ),
        );
    }
  }

  Future<void> open(bool snapshot) async {
    final dir = service.archive;
    final initial = snapshot && await dir.exists() ? dir.path : null;
    final file = await openFile(
      initialDirectory: initial,
      acceptedTypeGroups: [snapshot ? _json : _xml],
    );
    if (file == null || isClosed) return;
    if (snapshot) {
      selectSource(file.path);
      return;
    }
    selectBuild((
      name: file.name,
      read: () async {
        if (await file.length() > 1024 * 1024)
          throw const FormatException('Размер XML превышает 1 МиБ.');
        return file.readAsString();
      },
    ));
  }

  Future<void> compare() => _run(null, false);

  Future<void> save(bool snapshot) async {
    final location = await getSaveLocation(
      suggestedName: snapshot
          ? 'league-${GameVersion.tree}.json'
          : 'build-${GameVersion.tree}.xml',
      acceptedTypeGroups: [snapshot ? _json : _xml],
    );
    if (location != null && !isClosed) await _run(location.path, snapshot);
  }

  Future<void> _run(String? output, bool snapshot) async {
    final initial = state;
    if (initial.busy) return;
    emit(initial.result(busy: true, report: initial.report));
    try {
      final data = await service.run([
        if (snapshot)
          'snapshot'
        else ...[
          'compare',
          '--from',
          initial.source ?? GameVersion.previousTree,
        ],
        if (output != null) ...['--out', output],
        if (output != null && !snapshot) ...[
          '--expect',
          initial.report!['preview'] as String,
        ],
      ], build: initial.build);
      if (isClosed) return;
      emit(
        initial.result(
          report: snapshot ? initial.report : data,
          message: output == null
              ? null
              : 'Сохранено в новом файле ${path.basename(output)}',
        ),
      );
    } on Exception catch (error) {
      if (!isClosed)
        emit(
          initial.result(
            message: error is FormatException
                ? error.message
                : error.toString(),
          ),
        );
    }
  }
}
