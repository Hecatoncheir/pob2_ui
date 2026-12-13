import 'dart:async';
import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/native_plan.dart';

class NativeState {
  const NativeState({
    this.plan = examplePlan,
    this.report = const {},
    this.busy = false,
    this.error,
    this.revision = 0,
  });
  final PlanJson plan;
  final PlanJson report;
  final bool busy;
  final String? error;
  final int revision;
  bool get ready => !busy && error == null && report.isNotEmpty;
}

class NativePlanCubit extends Cubit<NativeState> {
  NativePlanCubit(this.engine) : super(const NativeState());
  final NativeCalculator engine;
  Timer? _timer;
  int _request = 0;
  String _query = '';
  PlanJson? _pausedHit;

  void search(String value) {
    _query = value;
    _schedule(state.plan);
  }

  void _schedule(PlanJson plan) {
    _timer?.cancel();
    _request++;
    _pending(plan);
    _timer = Timer(const Duration(milliseconds: 230), () => calculate(plan));
  }

  void _pending(PlanJson plan) {
    emit(
      NativeState(
        plan: plan,
        report: state.report,
        busy: true,
        revision: state.revision,
      ),
    );
  }

  void field(String section, String key, Object value) {
    final plan = state.plan;
    _schedule({
      ...plan,
      section: {...plan.fields(section), key: value},
    });
  }

  void level(String key, String value) =>
      _schedule({...state.plan, key: int.tryParse(value.trim()) ?? 0});

  void changeClass(String name) {
    _schedule({
      ...state.plan,
      'class': name,
      'targets': <int>[],
      'choices': <String, Object?>{},
    });
  }

  void add(int position) {
    _schedule({
      ...state.plan,
      'targets': [...state.plan.targets, position],
    });
  }

  void undo() {
    final targets = state.plan.targets.toList()..removeLast();
    final previous = targets.isEmpty ? null : targets.last;
    final positions = <String>{};
    for (final node in state.report.rows('nodes')) {
      if (previous == null) break;
      positions.add(node['position'].toString());
      if (node['position'] == previous) break;
    }
    final choices = Map.of(state.plan.fields('choices'))
      ..removeWhere((k, _) => !positions.contains(k));
    _schedule({...state.plan, 'targets': targets, 'choices': choices});
  }

  void clear() => _schedule({
    ...state.plan,
    'targets': <int>[],
    'choices': <String, Object?>{},
  });

  void toggleHit(bool on) {
    final plan = Map.of(state.plan);
    if (on) {
      plan['hit'] =
          _pausedHit ??
          const {
            'kind': 'melee',
            'element': 'physical',
            'min': 0,
            'max': 0,
            'seconds': 1,
          };
    } else {
      _pausedHit = plan.remove('hit') as PlanJson?;
    }
    _schedule(plan);
  }

  Future<void> calculate(PlanJson plan, {bool replace = false}) async {
    _timer?.cancel();
    final request = ++_request;
    final old = state;
    _pending(replace ? old.plan : plan);
    try {
      final report = await engine.calculate(plan, replace ? '' : _query);
      if (isClosed || request != _request) return;
      if (replace) {
        _query = '';
        _pausedHit = null;
      }
      emit(
        NativeState(
          plan: plan,
          report: report,
          revision: old.revision + (replace ? 1 : 0),
        ),
      );
    } on Exception catch (error) {
      if (isClosed || request != _request) return;
      emit(
        NativeState(
          plan: replace ? old.plan : plan,
          report: old.report,
          revision: old.revision,
          error: _message(error),
        ),
      );
    }
  }

  String _message(Exception error) => switch (error) {
    ProcessException() =>
      'Не удалось запустить pob2-engine. Проверьте путь к движку.',
    TimeoutException() => 'Движок не ответил за 10 секунд.',
    FormatException(:final message) => message,
    _ => error.toString(),
  };

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
