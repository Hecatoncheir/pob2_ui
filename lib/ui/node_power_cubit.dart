import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/workbench_client.dart';
import '../domain/build_report.dart';
import '../domain/node_power.dart';
import '../domain/original_tree_scene.dart';

typedef _WorkbenchJob = ({WorkbenchClient client, int id});

class NodePowerCubit extends Cubit<NodePowerState> {
  NodePowerCubit(
    this.engine,
    this.loadImages, {
    this.sharedMetrics,
    this.sharedPower,
    this.withPreview,
    this.loadPreviewImages,
  }) : super((
         metrics: const [],
         options: (stat: 'Evasion', distance: 10, allocation: 'unallocated'),
         progress: null,
         report: null,
         error: null,
         stale: false,
       ));
  final WorkbenchClient engine;
  final Future<Map<String, Uint8List>> Function(OriginalTreeScene) loadImages;
  final Future<List<JsonMap>>? Function()? sharedMetrics;
  final Stream<NodePowerUpdate>? Function(NodePowerOptions)? sharedPower;
  final WorkbenchPreview? withPreview;
  final Future<Map<String, Uint8List>> Function(
    OriginalTreeScene,
    WorkbenchClient,
  )?
  loadPreviewImages;
  int _generation = 0;
  _WorkbenchJob? _job;
  StreamIterator<NodePowerUpdate>? _sharedJob;

  void _publish({
    List<JsonMap>? metrics,
    NodePowerOptions? options,
    double? progress,
    NodePowerReport? report,
    String? error,
    bool preserveReport = false,
    bool stale = false,
  }) {
    if (isClosed) return;
    emit((
      metrics: metrics ?? state.metrics,
      options: options ?? state.options,
      progress: progress,
      report: report ?? (preserveReport ? state.report : null),
      error: error,
      stale: stale,
    ));
  }

  Future<void> load() async {
    try {
      final metrics = await (sharedMetrics?.call() ?? _legacyMetrics());
      if (metrics.isEmpty)
        throw const FormatException('Движок не вернул характеристики');
      final stat = metrics.any((metric) => metric['id'] == state.options.stat)
          ? state.options.stat
          : '${metrics.first['id']}';
      _publish(
        metrics: metrics,
        options: (
          stat: stat,
          distance: state.options.distance,
          allocation: state.options.allocation,
        ),
      );
    } catch (error) {
      _publish(error: '$error');
    }
  }

  Future<List<JsonMap>> _legacyMetrics() async {
    if (!engine.tools.contains('pob_node_power')) {
      throw StateError(
        'Для поиска по характеристике обновите MCP до 0.9.0 в разделе «Компоненты».',
      );
    }
    Future<JsonMap> read(WorkbenchClient client) =>
        client.call('pob_node_power', {'action': 'catalog'});
    return jsonRows(
      (await (withPreview?.call(read) ?? read(engine)))['entries'],
    );
  }

  bool _current(int generation) => !isClosed && generation == _generation;

  Future<void> configure(NodePowerOptions options) async {
    final pending = cancel();
    _publish(options: options);
    await pending;
  }

  Future<void> calculate({bool preserveReport = false}) async {
    final pending = cancel(preserveReport: preserveReport);
    final generation = ++_generation;
    final options = state.options;
    _publish(progress: 0, preserveReport: preserveReport, stale: state.stale);
    try {
      await pending;
      if (!_current(generation)) return;
      final stream = sharedPower?.call(options);
      if (stream != null) {
        await _readSharedPower(stream, generation);
        return;
      }
      await _readWorkbenchPower(options, generation);
    } catch (error) {
      if (_current(generation))
        _publish(error: '$error', preserveReport: true, stale: state.stale);
    }
  }

  Future<void> _readWorkbenchPower(
    NodePowerOptions options,
    int generation,
  ) async {
    Future<NodePowerReport?> calculate(WorkbenchClient client) =>
        _startLegacyPower(client, options, generation);
    final report = await (withPreview?.call(calculate) ?? calculate(engine));
    if (_current(generation) && report != null) _publish(report: report);
  }

  Future<NodePowerReport?> _startLegacyPower(
    WorkbenchClient client,
    NodePowerOptions options,
    int generation,
  ) async {
    if (!_current(generation)) return null;
    final start = await client.call('pob_node_power', {
      'action': 'start',
      'stat': options.stat,
      if (options.distance != null) 'maxDistance': options.distance,
    });
    final job = (client: client, id: start['job'] as int);
    if (!_current(generation)) {
      await _cancelJob(job);
      return null;
    }
    _job = job;
    return _poll(job, generation, options);
  }

  Future<void> _readSharedPower(
    Stream<NodePowerUpdate> stream,
    int generation,
  ) async {
    final job = StreamIterator(stream);
    _sharedJob = job;
    try {
      while (_current(generation) && await job.moveNext()) {
        if (!_current(generation)) return;
        await _acceptSharedUpdate(job.current, generation);
      }
    } finally {
      if (identical(_sharedJob, job)) _sharedJob = null;
      await job.cancel();
    }
  }

  Future<void> _acceptSharedUpdate(
    NodePowerUpdate update,
    int generation,
  ) async {
    final report = update.report;
    if (report == null) {
      _publish(
        progress: update.progress,
        preserveReport: true,
        stale: state.stale,
      );
      return;
    }
    final scene = report.scene;
    final images = scene == null
        ? const <String, Uint8List>{}
        : await loadImages(scene);
    if (_current(generation)) {
      _publish(
        report: NodePowerReport(
          entries: report.entries,
          scene: report.scene,
          images: images,
        ),
      );
    }
  }

  Future<NodePowerReport?> _poll(
    _WorkbenchJob job,
    int generation,
    NodePowerOptions options,
  ) async {
    while (_current(generation)) {
      final result = await job.client.call('pob_node_power', {
        'action': 'poll',
        'job': job.id,
        'allocation': options.allocation,
        'includeScene': true,
      });
      if (!_current(generation)) return null;
      if (result['complete'] == true) {
        if (result['scene'] == null)
          return NodePowerReport.fromJson(result, const {});
        final scene = OriginalTreeScene.fromJson(jsonMap(result['scene']));
        final images =
            await (loadPreviewImages?.call(scene, job.client) ??
                loadImages(scene));
        return NodePowerReport.fromJson(result, images);
      }
      _publish(
        progress: (result['progress'] as num).toDouble() / 100,
        preserveReport: true,
        stale: state.stale,
      );
      await Future<void>.delayed(const Duration(milliseconds: 16));
    }
    return null;
  }

  Future<void> _cancelJob(_WorkbenchJob? job) async {
    if (job == null) return;
    try {
      await job.client.call('pob_node_power', {
        'action': 'cancel',
        'job': job.id,
      });
    } catch (_) {
      /* Сессия могла уже закрыться или сменить сборку. */
    }
  }

  Future<void> cancel({bool preserveReport = false}) async {
    _generation++;
    final job = _job;
    _job = null;
    final shared = _sharedJob;
    _sharedJob = null;
    _publish(
      preserveReport: preserveReport,
      stale: preserveReport && state.report != null,
    );
    await shared?.cancel();
    await _cancelJob(job);
  }

  Future<void> refresh(Set<int> allocated) async {
    final report = state.report;
    if (report == null) return;
    _publish(
      report: report.filtered(allocated, state.options.allocation),
      stale: true,
    );
    await calculate(preserveReport: true);
  }

  @override
  Future<void> close() async {
    _generation++;
    await _sharedJob?.cancel();
    await _cancelJob(_job);
    return super.close();
  }
}
