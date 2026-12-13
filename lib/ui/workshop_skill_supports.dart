part of 'workshop_cubit.dart';

typedef WorkshopSkillSource = ({
  String sessionId,
  int revision,
  int inputRevision,
  int bindingEpoch,
});

extension WorkshopSkillSupports on WorkshopCubit {
  WorkshopSkillSource? get skillSupportSource {
    final binding = _engineXmlBinding;
    final snapshot = engineSession.state.snapshot;
    if (binding == null ||
        snapshot == null ||
        !workspaceConnected ||
        state.document?.stale != false ||
        engineSession.skillSupportReader == null ||
        snapshot.build?.inputRevision != binding.inputRevision) {
      return null;
    }
    return (
      sessionId: snapshot.sessionId,
      revision: snapshot.revision,
      inputRevision: binding.inputRevision,
      bindingEpoch: _engineBindingEpoch,
    );
  }

  EngineSnapshot _skillSupportSnapshot(WorkshopSkillSource source) {
    if (source != skillSupportSource) throw StateError(_staleBuild);
    return engineSession.state.snapshot!;
  }

  Future<SkillSupportOptions>? supportsForSkillEditor(
    EngineSupportDraft Function() draft,
    bool saved,
  ) {
    final source = skillSupportSource;
    return source == null
        ? null
        : readSkillSupports(source, draft(), saved: saved);
  }

  Future<SkillSupportOptions> readSkillSupports(
    WorkshopSkillSource source,
    EngineSupportDraft draft, {
    required bool saved,
  }) async {
    final snapshot = _skillSupportSnapshot(source);
    final group = draft.groupId;
    final result = saved && group != null
        ? (
            ids: await engineSession.skillSupportReader!
                .compatibleSkillSupports(snapshot, group, draft.targetIndex),
            warnings: [
              'Подбор учитывает типы умения. Взаимодействия поддержек и условия боя проверены частично.',
              ...jsonStrings(state.report?.raw['warnings']),
            ],
          )
        : await catalogs.supports(
            draft.gems,
            groupId: group,
            targetIndex: draft.targetIndex,
          );
    _skillSupportSnapshot(source);
    return result;
  }

  Future<EngineSupportComparison> compareSkillSupports(
    WorkshopSkillSource source,
    EngineSupportDraft draft,
    List<String> ids,
  ) async {
    final snapshot = _skillSupportSnapshot(source);
    final result = await engineSession.skillSupportReader!.compareSkillSupports(
      snapshot,
      draft,
      ids,
    );
    _skillSupportSnapshot(source);
    if (result.revision != source.revision) throw StateError(_staleBuild);
    return result;
  }

  Future<JsonMap> compareEditorSupports(JsonMap arguments) async {
    final source = skillSupportSource;
    if (source == null || source.revision != arguments['expectedRevision']) {
      throw const McpEditorFault('STALE_REVISION', _staleBuild);
    }
    final result = await compareSkillSupports(source, (
      groupId: arguments['groupId'] as int?,
      targetIndex: arguments['targetIndex'] as int,
      gems: jsonRows(arguments['gems']),
    ), List<String>.from(arguments['supportIds'] as List));
    return {
      'source': 'ggg-native',
      'xmlHash': result.xmlHash,
      'baseRevision': result.revision,
      'effectId': result.effectId,
      'entries': [
        for (final row in result.results)
          if (row.error != null)
            {
              'supportId': row.id,
              'error': {'code': row.errorCode, 'message': row.error},
            }
          else
            {
              'supportId': row.id,
              'source': 'ggg-native',
              'before': result.before,
              'after': row.after,
              'delta': row.delta,
              'warnings': row.warnings,
            },
      ],
    };
  }

  Future<BuildEditResult> applyComparedSupport(
    WorkshopSkillSource source,
    EngineSkillGroupEdit edit,
  ) => _applyEngineEdit(
    expectedInput: source.inputRevision,
    epoch: source.bindingEpoch,
    staleMessage: _staleBuild,
    apply: (current) {
      _skillSupportSnapshot(source);
      return engineSession.editSkillGroup(current, edit);
    },
    calculate: true,
  );
}
