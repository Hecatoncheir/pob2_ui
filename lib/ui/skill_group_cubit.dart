import 'dart:async';
import 'dart:convert';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/game_catalog_repository.dart';
import '../data/mcp_error_message.dart';
import '../domain/build_report.dart';
import '../domain/build_edit_result.dart';
import '../domain/engine_session.dart';
import '../domain/skill_gem.dart';

typedef SaveSkillGroup = Future<BuildEditResult> Function(
  String label,
  List<JsonMap> gems,
);
typedef SupportSelection = ({
  bool loading,
  Set<String> ids,
  List<String> warnings,
  String? error,
});
typedef ReadSkillSupports = Future<SkillSupportOptions>? Function(
  EngineSupportDraft Function() draft,
  bool saved,
);

class SkillGroupState {
  SkillGroupState({
    List<SkillGem> catalog = const [],
    List<GemDraft> gems = const [],
    this.query = '',
    this.label = '',
    this.loading = true,
    this.saving = false,
    this.error,
    this.showSupports = false,
    this.locksPrimary = false,
    this.support = (
      loading: false,
      ids: const {},
      warnings: const [],
      error: null,
    ),
    this.selectedKey,
    this.supportTargetKey,
    this.maxSupportGems,
  }) : catalog = List.unmodifiable(catalog),
       gems = List.unmodifiable(gems);
  final List<SkillGem> catalog;
  final List<GemDraft> gems;
  final String query, label;
  final bool loading, saving;
  final String? error;
  final bool showSupports, locksPrimary;
  final SupportSelection support;
  final int? selectedKey, supportTargetKey;
  final int? maxSupportGems;
  late final List<GemDraft> activeGems = List.unmodifiable(
    gems.where((gem) => !gem.gem.support),
  );
  Iterable<GemDraft> get supportGems =>
      gems.where((draft) => draft.gem.support);
  // Запрос редактора принимает до 12 камней вместе с активными умениями.
  bool get hasRoomForGem => gems.length < 12;
  GemDraft? get supportTarget =>
      activeGems.where((gem) => gem.key == supportTargetKey).firstOrNull ??
      activeGems.firstOrNull;
  GemDraft? get selected =>
      gems.where((gem) => gem.key == selectedKey).firstOrNull ?? supportTarget;
  bool get canSave {
    if (saving || support.loading) return false;
    if (locksPrimary && (loading || support.error != null)) return false;
    // Список совместимости относится только к выбранному активному умению.
    return switch (activeGems.length) {
      0 => false,
      1 => supportGems.every(_canKeepSupport),
      _ => true,
    };
  }

  bool _canKeepSupport(GemDraft draft) =>
      (locksPrimary && draft.sourceIndex != null) ||
      support.ids.contains(draft.gem.id);

  bool get freeSocket {
    final open = supportTarget?.gem.supportSocketCount;
    return open == null || supportGems.length < open;
  }

  bool isAvailableSupport(SkillGem gem) =>
      gem.support &&
      freeSocket &&
      support.ids.contains(gem.id) &&
      gems.every((draft) => draft.gem.id != gem.id);

  String? supportRestriction(SkillGem gem) {
    if (!gem.support || support.loading || support.error != null) return null;
    if (supportGems.any((v) => v.gem.id == gem.id))
      return 'Поддержка уже установлена';
    if (!freeSocket) return 'Нет свободных ячеек поддержки';
    if (support.ids.contains(gem.id)) return null;
    if (gem.supportRuleKnown != true)
      return 'Нет данных для проверки совместимости';
    if (_usesFamily(gem.supportFamily))
      return 'В группе уже есть поддержка этого семейства';
    return 'Эта поддержка не подходит выбранному умению';
  }

  bool _usesFamily(String? family) {
    if (family == null || family.isEmpty) return false;
    final installed = supportGems.map((v) => v.gem.id).toSet();
    return catalog.any(
      (g) => g.supportFamily == family && installed.contains(g.id),
    );
  }

  SkillGroupState copyWith({
    List<SkillGem>? catalog,
    List<GemDraft>? gems,
    String? query,
    String? label,
    bool? loading,
    bool? saving,
    String? error,
    bool? showSupports,
    SupportSelection? support,
    int? selectedKey,
    int? supportTargetKey,
  }) => SkillGroupState(
    catalog: catalog ?? this.catalog,
    gems: gems ?? this.gems,
    query: query ?? this.query,
    label: label ?? this.label,
    loading: loading ?? this.loading,
    saving: saving ?? this.saving,
    error: error,
    showSupports: showSupports ?? this.showSupports,
    locksPrimary: locksPrimary,
    support: support ?? this.support,
    selectedKey: selectedKey ?? this.selectedKey,
    supportTargetKey: supportTargetKey ?? this.supportTargetKey,
    maxSupportGems: maxSupportGems,
  );
}

class SkillGroupCubit extends Cubit<SkillGroupState> {
  SkillGroupCubit(
    this.repository,
    this.commit, {
    List<GemDraft> initial = const [],
    String label = '',
    this.groupId,
    this.group,
    this.readSkillSupports,
    int? supportTargetKey,
    int? maxSupportGems,
  }) : super(
         SkillGroupState(
           gems: initial,
           label: label,
           showSupports: isGrantedSkillGroup(group),
           locksPrimary: isGrantedSkillGroup(group),
           selectedKey: initial.firstOrNull?.key,
           supportTargetKey: supportTargetKey,
           maxSupportGems: maxSupportGems,
         ),
       ) {
    _nextKey = initial.fold(
      0,
      (next, gem) => gem.key >= next ? gem.key + 1 : next,
    );
    _original = _signature();
  }
  final GameCatalogRepository repository;
  final SaveSkillGroup commit;
  final int? groupId;
  final JsonMap? group;
  final ReadSkillSupports? readSkillSupports;
  bool get locksPrimary => state.locksPrimary;
  String? get supportScope => group?['supportScope'] as String?;
  late String _original;
  bool get dirty => _signature() != _original;
  int _nextKey = 0;
  Timer? _timer;
  int _generation = 0, _checkedGeneration = -1;
  bool _checking = false;

  bool mayExit() {
    if (state.saving) return false;
    if (!dirty) return true;
    emit(
      state.copyWith(
        error: 'Завершите редактирование перед закрытием приложения',
      ),
    );
    return false;
  }

  Future<void> load() async {
    emit(state.copyWith(loading: true));
    try {
      _checkEditorAvailable();
      final entries = await repository.gems();
      if (!isClosed) emit(state.copyWith(catalog: entries, loading: false));
      if (!isClosed && state.supportTarget != null) {
        refreshSupports(immediately: true);
      }
    } catch (error) {
      if (!isClosed)
        emit(state.copyWith(loading: false, error: mcpErrorMessage(error)));
    }
  }

  void _checkEditorAvailable() {
    if (!repository.hasGemEditor) {
      throw const FormatException(
        'Обновите MCP для оригинальных иконок и совместимости',
      );
    }
    final canUpdate = repository.engine.tools.contains(
      'pob_update_skill_group',
    );
    if ((groupId != null && !canUpdate) ||
        (locksPrimary && supportScope == null)) {
      throw const FormatException('Обновите MCP для редактирования группы');
    }
  }

  void search(String value) {
    if (!state.saving) emit(state.copyWith(query: value));
  }

  void label(String value) {
    if (!state.saving && !locksPrimary) emit(state.copyWith(label: value));
  }

  void chooseSupports(bool value) {
    if (!state.saving && !locksPrimary && value != state.showSupports)
      emit(state.copyWith(showSupports: value, query: ''));
  }

  void add(SkillGem gem) => insert(gem, state.gems.length);

  void selectGem(int key) {
    if (state.saving) return;
    if (state.activeGems.any((gem) => gem.key == key)) {
      selectSupportTarget(key);
      return;
    }
    emit(
      state.copyWith(
        selectedKey: state.selectedKey == key ? state.supportTarget?.key : key,
      ),
    );
  }

  void selectSupportTarget(int key) {
    if (state.saving || !state.activeGems.any((gem) => gem.key == key)) return;
    final changed = state.supportTarget?.key != key;
    emit(state.copyWith(selectedKey: key, supportTargetKey: key));
    if (changed) refreshSupports();
  }

  bool accepts(SkillGem gem, int index) {
    if (state.saving || supportScope == 'none' || !state.hasRoomForGem) {
      return false;
    }
    if (!gem.support) return !locksPrimary;
    return _isSupportSlot(index) &&
        state.supportTarget != null &&
        state.isAvailableSupport(gem);
  }

  void insert(SkillGem gem, int index) {
    if (!accepts(gem, index)) return;
    final gems = [...state.gems];
    final key = _nextKey++;
    final destination = gem.support
        ? index
        : gems.lastIndexWhere((draft) => !draft.gem.support) + 1;
    gems.insert(destination, (
      key: key,
      gem: gem,
      level: '1',
      quality: '0',
      enabled: true,
      sourceIndex: null,
    ));
    emit(
      state.copyWith(
        gems: gems,
        showSupports: true,
        query: gem.support ? state.query : '',
        selectedKey: gem.support ? state.selectedKey : key,
        supportTargetKey: gem.support ? state.supportTarget?.key : key,
      ),
    );
    refreshSupports();
  }

  void move(int key, int destination) {
    if (!canMoveSupport(key, destination)) return;
    final index = state.gems.indexWhere((draft) => draft.key == key);
    final gems = [...state.gems];
    final draft = gems.removeAt(index);
    gems.insert(destination.clamp(0, gems.length), draft);
    emit(state.copyWith(gems: gems));
  }

  bool canMoveSupport(int key, int destination) {
    if (state.saving || !_isSupportSlot(destination)) return false;
    final index = state.gems.indexWhere(
      (draft) => draft.key == key && draft.gem.support,
    );
    return index >= 0 && index != destination;
  }

  bool _isSupportSlot(int index) =>
      index == state.gems.length ||
      (index >= 0 &&
          index < state.gems.length &&
          state.gems[index].gem.support);

  bool canRemove(int key) {
    final draft = state.gems.where((gem) => gem.key == key).firstOrNull;
    if (state.saving || draft == null) return false;
    if (draft.gem.support) return true;
    return !locksPrimary &&
        (state.activeGems.length > 1 || state.gems.length == 1);
  }

  void remove(int key) {
    if (!canRemove(key)) return;
    emit(
      state.copyWith(gems: state.gems.where((gem) => gem.key != key).toList()),
    );
    refreshSupports();
  }

  void change(int key, {String? level, String? quality, bool? enabled}) {
    if (state.saving) return;
    if (locksPrimary && state.gems.first.key == key) return;
    final gems = state.gems
        .map(
          (draft) => draft.key == key
              ? (
                  key: key,
                  gem: draft.gem,
                  level: level ?? draft.level,
                  quality: quality ?? draft.quality,
                  enabled: enabled ?? draft.enabled,
                  sourceIndex: draft.sourceIndex,
                )
              : draft,
        )
        .toList();
    emit(state.copyWith(gems: gems));
    refreshSupports();
  }

  void refreshSupports({bool immediately = false}) {
    if (supportScope == 'none') return;
    _timer?.cancel();
    final generation = ++_generation;
    emit(
      state.copyWith(
        support: (
          loading: state.supportTarget != null,
          ids: const {},
          warnings: const [],
          error: null,
        ),
      ),
    );
    if (state.supportTarget == null) return;
    if (immediately) {
      unawaited(_check(generation));
    } else {
      _timer = Timer(
        const Duration(milliseconds: 300),
        () => _check(generation),
      );
    }
  }

  Future<void> _check(int generation) async {
    if (_checking || generation == _checkedGeneration || isClosed) return;
    _checking = true;
    _checkedGeneration = generation;
    try {
      final options = await _readSupports();
      _applySupport(generation, (
        loading: false,
        ids: options.ids,
        warnings: options.warnings,
        error: null,
      ));
    } catch (error) {
      _applySupport(generation, (
        loading: false,
        ids: const {},
        warnings: const [],
        error: mcpErrorMessage(error),
      ));
    } finally {
      _checking = false;
      _checkLatest(generation);
    }
  }

  Future<SkillSupportOptions> _readSupports() {
    final selected = state.supportTarget!;
    if (readSkillSupports != null && selected.enabled) {
      final result = readSkillSupports!(() => supportDraft, !dirty);
      if (result != null) return result;
    }
    return repository.supports(_supportRequests(), groupId: groupId);
  }

  EngineSupportDraft get supportDraft => (
    groupId: groupId,
    gems: _gemRequests(),
    targetIndex: state.gems.indexOf(state.supportTarget!) + 1,
  );

  void _applySupport(int generation, SupportSelection support) {
    if (!isClosed && generation == _generation)
      emit(state.copyWith(support: support));
  }

  void _checkLatest(int generation) {
    if (!isClosed && state.supportTarget != null && generation != _generation)
      unawaited(_check(_generation));
  }

  Future<bool> save() async {
    if (!state.canSave || supportScope == 'none') return false;
    emit(state.copyWith(saving: true));
    try {
      final result = await commit(state.label.trim(), _gemRequests());
      if (!isClosed) {
        if (result.committed) _acknowledge();
        emit(state.copyWith(saving: false, error: result.error));
      }
      return result.committed;
    } catch (error) {
      if (!isClosed)
        emit(
          state.copyWith(
            saving: false,
            error: error is FormatException ? error.message : '$error',
          ),
        );
      return false;
    }
  }

  List<JsonMap> _gemRequests() => groupGemRequests(state.gems, group);

  bool canPreviewSupport(SkillGem gem) =>
      repository.hasSupportPreview &&
      gem.support &&
      state.supportTarget?.enabled == true &&
      accepts(gem, state.gems.length);

  Future<SupportDps> previewSupport(SkillGem gem) async =>
      repository.previewSupport(
        _gemRequests(),
        targetIndex: state.gems.indexOf(state.supportTarget!) + 1,
        supportId: gem.id,
        groupId: groupId,
      );

  List<JsonMap> _supportRequests() {
    if (locksPrimary) return _gemRequests();
    // MCP принимает один активный камень для проверки в пробной сессии.
    return [
      {...gemRequest(state.supportTarget!), 'enabled': true},
      ...state.supportGems.map(gemRequest),
    ];
  }

  @override
  Future<void> close() async {
    _timer?.cancel();
    _generation++;
    await super.close();
  }

  String _signature() => jsonEncode({
    'label': state.label,
    'gems': state.gems
        .map(
          (draft) => {
            'id': draft.gem.id,
            'level': draft.level,
            'quality': draft.quality,
            'enabled': draft.enabled,
            'sourceIndex': draft.sourceIndex,
          },
        )
        .toList(),
  });

  void _acknowledge() {
    if (groupId != null) {
      final gems = state.gems.indexed
          .map(
            (entry) => (
              key: entry.$2.key,
              gem: entry.$2.gem,
              level: entry.$2.level,
              quality: entry.$2.quality,
              enabled: entry.$2.enabled,
              sourceIndex: entry.$1 + 1,
            ),
          )
          .toList();
      emit(state.copyWith(gems: gems));
    }
    _original = _signature();
  }
}
