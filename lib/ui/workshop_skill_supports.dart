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

  Future<Set<String>>? supportsForSkillEditor(
    EngineSupportDraft Function() draft,
    bool saved,
  ) {
    final source = skillSupportSource;
    return source == null
        ? null
        : readSkillSupports(source, draft(), saved: saved);
  }

  Future<Set<String>> readSkillSupports(
    WorkshopSkillSource source,
    EngineSupportDraft draft, {
    required bool saved,
  }) async {
    final snapshot = _skillSupportSnapshot(source);
    final group = draft.groupId;
    final result = saved && group != null
        ? await engineSession.skillSupportReader!.compatibleSkillSupports(
            snapshot,
            group,
            draft.targetIndex,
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
