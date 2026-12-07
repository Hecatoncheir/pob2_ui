import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/build_report.dart';
import 'mcp_activity_result.dart';

typedef McpActivityState = ({String? command, McpActivityResult? result});

/// Показывает выполняемую команду и последний готовый результат.
class McpActivityCubit extends Cubit<McpActivityState> {
  McpActivityCubit() : super((command: null, result: null));

  int _sequence = 0;
  Timer? _hide;

  Future<JsonMap> track(
    String tool,
    JsonMap args,
    Future<JsonMap> Function() run, {
    McpActivityResult? Function(JsonMap reply)? summarize,
    String? Function()? build,
  }) async {
    if (tool == 'pob_editor_status' || tool == 'pob_editor_job') return run();
    final action = args['action'];
    if (tool == 'pob_editor_ui' &&
        const {'status', 'snapshot', 'screenshot'}.contains(action))
      return run();
    final detail = action == 'gesture' || action == 'perform'
        ? args['operation']
        : action;
    final sequence = begin(detail is String ? '$tool · $detail' : tool);
    try {
      final result = await run();
      finish(sequence, summarize?.call(result));
      return result;
    } catch (_) {
      finish(
        sequence,
        McpActivityResult(
          build: build?.call(),
          message: 'Команда MCP завершилась ошибкой.',
        ),
      );
      rethrow;
    }
  }

  int begin(String command) {
    _hide?.cancel();
    emit((command: command, result: state.result));
    return ++_sequence;
  }

  void finish(int sequence, McpActivityResult? result) {
    if (isClosed || sequence != _sequence) return;
    if (result != null) emit((command: state.command, result: result));
    _hide = Timer(const Duration(milliseconds: 1400), () {
      if (!isClosed) emit((command: null, result: state.result));
    });
  }

  void clear() {
    _sequence++;
    _hide?.cancel();
    emit((command: null, result: null));
  }

  @override
  Future<void> close() {
    _sequence++;
    _hide?.cancel();
    return super.close();
  }
}
