import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/build_report.dart';

/// Показывает команду, пока её выполняет открытый редактор.
class McpActivityCubit extends Cubit<String?> {
  McpActivityCubit() : super(null);

  int _sequence = 0;
  Timer? _hide;

  Future<JsonMap> track(
    String tool,
    JsonMap args,
    Future<JsonMap> Function() run,
  ) async {
    if (tool == 'pob_editor_status' || tool == 'pob_editor_job') return run();
    final action = args['action'];
    if (tool == 'pob_editor_ui' &&
        const {'status', 'snapshot', 'screenshot'}.contains(action))
      return run();
    _hide?.cancel();
    final sequence = ++_sequence;
    final detail = action == 'gesture' || action == 'perform'
        ? args['operation']
        : action;
    emit(detail is String ? '$tool · $detail' : tool);
    try {
      return await run();
    } finally {
      if (sequence == _sequence)
        _hide = Timer(const Duration(milliseconds: 1400), clear);
    }
  }

  void clear() {
    _sequence++;
    _hide?.cancel();
    emit(null);
  }

  @override
  Future<void> close() {
    _sequence++;
    _hide?.cancel();
    return super.close();
  }
}
