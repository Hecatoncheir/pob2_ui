import 'dart:async';
import 'dart:convert';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/mcp_error_message.dart';
import '../domain/build_report.dart';
import '../domain/engine_session.dart';
import '../domain/skill_gem.dart';
import 'skill_group_cubit.dart';
import 'workshop_cubit.dart';

typedef _SupportDraft = ({EngineSupportDraft draft, String label, bool saved});

class SkillSupportComparisonState {
  const SkillSupportComparisonState({
    this.choices = const {},
    this.selected = const [],
    this.result,
    this.loading = true,
    this.applying = false,
    this.error,
  });
  final Set<String> choices;
  final List<String> selected;
  final EngineSupportComparison? result;
  final bool loading, applying;
  final String? error;

  bool get canSelect => !applying && (choices.isNotEmpty || result != null);
}

class SkillSupportComparisonCubit extends Cubit<SkillSupportComparisonState> {
  SkillSupportComparisonCubit(this.model, SkillGroupCubit editor, this.origin)
    : catalog = editor.state.catalog,
      target = editor.state.supportTarget!,
      _group = editor.group,
      _initial = (
        draft: editor.supportDraft,
        label: editor.state.label.trim(),
        saved: editor.groupId != null && !editor.dirty,
      ),
      super(const SkillSupportComparisonState()) {
    _workshopChanges = model.stream.listen((_) => _refresh());
    _sessionChanges = model.engineSession.stream.listen((_) => _refresh());
    _refresh(force: true);
  }

  final WorkshopCubit model;
  final WorkshopSkillSource origin;
  final List<SkillGem> catalog;
  final GemDraft target;
  final JsonMap? _group;
  final _SupportDraft _initial;
  late final StreamSubscription<Object?> _workshopChanges, _sessionChanges;
  WorkshopSkillSource? _source;
  _SupportDraft? _loaded;
  Timer? _debounce;
  int _generation = 0;

  void _refresh({bool force = false}) {
    final next = model.skillSupportSource;
    if (isClosed || state.applying || (!force && _source == next)) return;
    _source = next;
    _loaded = null;
    _debounce?.cancel();
    final generation = ++_generation;
    if (next == null) {
      _publish(choices: const {}, error: 'Ожидание актуальной ревизии сборки');
      return;
    }
    _publish(choices: const {}, loading: true);
    unawaited(_load(next, generation));
  }

  Future<void> _load(WorkshopSkillSource source, int generation) async {
    try {
      final draft = _draftAt(source);
      final options = await model.readSkillSupports(
        source,
        draft.draft,
        saved: draft.saved,
      );
      if (!_isCurrent(generation)) return;
      _loaded = draft;
      _publish(choices: options.ids);
      if (state.selected.isNotEmpty) _queueComparison();
    } catch (error) {
      if (_isCurrent(generation)) _publish(error: _message(error));
    }
  }

  _SupportDraft _draftAt(WorkshopSkillSource source) {
    if (source.bindingEpoch != origin.bindingEpoch ||
        source.sessionId != origin.sessionId) {
      throw const FormatException('Открыта другая сборка');
    }
    final id = _initial.draft.groupId;
    if (id == null) return _initial;
    final group = model.state.report?.skillGroups
        .where((row) => row['id'] == id && row['source'] == _group?['source'])
        .firstOrNull;
    if (group == null) throw const FormatException('Группа умения изменилась');
    return _rebase(group);
  }

  _SupportDraft _rebase(JsonMap group) {
    if (!_initial.saved) {
      if (_groupSignature(group) == _groupSignature(_group!)) return _initial;
      throw const FormatException(
        'Группа изменилась. Откройте её редактор заново',
      );
    }
    final gems = groupGemDrafts(group);
    final index = gems.indexWhere(
      (gem) =>
          gem.enabled &&
          !gem.gem.support &&
          gem.sourceIndex == target.sourceIndex &&
          gem.gem.id == target.gem.id,
    );
    if (index < 0) throw const FormatException('Выбранное умение изменилось');
    return (
      draft: (
        groupId: _initial.draft.groupId,
        targetIndex: index + 1,
        gems: groupGemRequests(gems, group),
      ),
      label: group['customLabel'] as String? ?? '',
      saved: true,
    );
  }

  String _groupSignature(JsonMap group) => jsonEncode([
    group['customLabel'],
    group['supportScope'],
    groupGemRequests(groupGemDrafts(group), group),
  ]);

  void toggle(String id) {
    if (_loaded == null || state.applying) return;
    final selected = [...state.selected];
    if (!selected.remove(id)) {
      if (selected.length == 8 || !state.choices.contains(id)) return;
      selected.add(id);
    }
    _publish(selected: List.unmodifiable(selected));
    _queueComparison();
  }

  void _queueComparison() {
    _debounce?.cancel();
    final generation = ++_generation;
    if (state.selected.isEmpty) return;
    _publish(loading: true);
    _debounce = Timer(const Duration(milliseconds: 180), () {
      if (_isCurrent(generation)) unawaited(_compare(generation));
    });
  }

  Future<void> _compare(int generation) async {
    try {
      final result = await model.compareSkillSupports(
        _source!,
        _loaded!.draft,
        state.selected,
      );
      if (_isCurrent(generation)) _publish(result: result);
    } catch (error) {
      if (_isCurrent(generation)) _publish(error: _message(error));
    }
  }

  Future<bool> apply(String id) async {
    final source = _source;
    final draft = _loaded;
    final result = state.result;
    if (source == null ||
        draft == null ||
        result == null ||
        source != model.skillSupportSource ||
        state.applying)
      return false;
    if (!result.results.any((row) => row.id == id && row.error == null))
      return false;
    _publish(result: result, applying: true);
    final edit = await model.applyComparedSupport(source, (
      id: draft.draft.groupId,
      label: draft.label,
      delete: false,
      gems: [
        ...draft.draft.gems,
        {'id': id, 'level': 1, 'quality': 0, 'enabled': true},
      ],
    ));
    if (isClosed) return edit.committed;
    _publish(result: result, error: edit.error);
    if (!edit.committed) _refresh();
    return edit.committed;
  }

  void _publish({
    Set<String>? choices,
    List<String>? selected,
    EngineSupportComparison? result,
    bool loading = false,
    bool applying = false,
    String? error,
  }) => emit(
    SkillSupportComparisonState(
      choices: choices ?? state.choices,
      selected: selected ?? state.selected,
      result: result,
      loading: loading,
      applying: applying,
      error: error,
    ),
  );

  bool _isCurrent(int generation) => !isClosed && generation == _generation;
  String _message(Object error) =>
      error is FormatException ? error.message : mcpErrorMessage(error);

  @override
  Future<void> close() async {
    _debounce?.cancel();
    _generation++;
    await _workshopChanges.cancel();
    await _sessionChanges.cancel();
    await super.close();
  }
}
