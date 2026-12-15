import 'tree_allocation_mode.dart';

class EngineOptions {
  const EngineOptions({
    this.executable = 'pob2-engine',
    this.profile = 'default',
    this.sessionId = 'main',
    this.runtimeDirectory = '',
    this.dataDirectory = '',
    this.pobDirectory,
    this.pobNativeDirectory,
  });
  final String executable;
  final String profile;
  final String sessionId;
  final String runtimeDirectory;
  final String dataDirectory;
  final String? pobDirectory, pobNativeDirectory;

  EngineOptions forBuild(String id, {String? pob, String? native}) =>
      EngineOptions(
        executable: executable,
        profile: profile,
        sessionId: id,
        runtimeDirectory: runtimeDirectory,
        dataDirectory: dataDirectory,
        pobDirectory: pobDirectory ?? pob,
        pobNativeDirectory: pobNativeDirectory ?? native,
      );
}

typedef EngineSkillGroupEdit = ({
  int? id,
  String? label,
  bool delete,
  List<Map<String, dynamic>> gems,
});

class EngineSnapshot {
  const EngineSnapshot(
    this.sessionId,
    this.buildName,
    this.revision, {
    this.build,
  });
  final String sessionId;
  final String buildName;
  final int revision;
  final EngineBuild? build;
}

class EngineBuild {
  const EngineBuild({
    required this.xml,
    required this.level,
    required this.inputRevision,
    this.calculation,
    this.group,
    this.equipment = const {},
    this.tree,
  });

  final String xml;
  final int level;
  final int inputRevision;
  final EngineCalculation? calculation;
  final EngineSkillGroup? group;
  final Map<String, String> equipment;
  final EngineTree? tree;
}

typedef EngineGem = ({String name, int level, int quality, bool enabled});
typedef EngineSkillGroup = ({int id, String label, List<EngineGem> gems});
typedef EngineSupportSelection = ({String id, int level, int quality});
typedef EngineSupportOption = ({
  String id,
  String name,
  List<int> levels,
  List<int> qualities,
});
typedef EngineSupportPage = ({
  List<EngineSupportOption> entries,
  int? nextOffset,
});
typedef EngineSupportDraft = ({
  int? groupId,
  List<Map<String, dynamic>> gems,
  int targetIndex,
});
typedef EngineSupportComparison = ({
  String xmlHash,
  String effectId,
  int revision,
  double? before,
  List<EngineSupportVariant> results,
});
typedef EngineSupportVariant = ({
  String id,
  double? after,
  double? delta,
  List<String> warnings,
  String? error,
  String? errorCode,
});
List<EngineSupportVariant> orderedSupportResults(
  List<EngineSupportVariant> rows, {
  required bool bestFirst,
}) {
  if (!bestFirst) return rows;
  final indexed = rows.indexed.toList()
    ..sort((a, b) {
      final delta = _compareSupportDps(a.$2, b.$2);
      return delta == 0 ? a.$1.compareTo(b.$1) : delta;
    });
  return [for (final entry in indexed) entry.$2];
}

int _compareSupportDps(EngineSupportVariant a, EngineSupportVariant b) {
  int category(EngineSupportVariant row) {
    if (row.error != null) return 2;
    return row.delta == null ? 1 : 0;
  }

  final order = category(a).compareTo(category(b));
  if (order != 0) return order;
  return (b.delta ?? 0).compareTo(a.delta ?? 0);
}

typedef EngineStatDelta = ({
  String name,
  double before,
  double after,
  double difference,
});

typedef EngineEquipmentEdit = ({String slot, String raw, int itemId});
typedef EngineJewelEdit = ({int nodeId, int itemId, String raw});
typedef EngineEquipmentPreview = EngineBuildComparison;
typedef EngineBuildComparison = ({
  int revision,
  EngineCalculation before,
  EngineCalculation after,
  List<EngineStatDelta> deltas,
});

enum EnginePassiveAttribute {
  strength,
  dexterity,
  intelligence;

  static EnginePassiveAttribute parse(String name) =>
      values.where((attribute) => attribute.name == name).firstOrNull ??
      (throw FormatException('Неизвестный атрибут пассива: $name'));
}

enum EngineTreeAction {
  allocate('allocate'),
  refund('refund'),
  setAttribute('set_attribute');

  const EngineTreeAction(this.wireName);

  final String wireName;
}

typedef EngineTree = ({
  int spec,
  String version,
  Set<int> nodes,
  Map<int, EnginePassiveAttribute> attributes,
  Map<int, TreeAllocationMode> allocations,
  Map<int, int> jewels,
  int weaponSet,
});
typedef EnginePassive = ({int id, String name, bool attributeChoice});
typedef EnginePassivePage = ({List<EnginePassive> entries, int? nextOffset});
typedef EngineTreeEdit = ({
  int nodeId,
  EngineTreeAction action,
  EnginePassiveAttribute? attribute,
  TreeAllocationMode? allocationMode,
});
typedef EngineTreeClassEdit = ({int classId, int ascendancyId, String mode});
typedef EnginePassiveAttributeChange = ({
  int nodeId,
  EnginePassiveAttribute? before,
  EnginePassiveAttribute after,
});
typedef EnginePassiveAllocationChange = ({
  int nodeId,
  TreeAllocationMode? before,
  TreeAllocationMode? after,
});
typedef EnginePassivePoints = ({
  int passives,
  int weaponOne,
  int weaponTwo,
  int weaponThree,
});
typedef EnginePassivePointsChange = ({
  EnginePassivePoints before,
  EnginePassivePoints after,
});
typedef EngineTreePreview = ({
  EngineBuildComparison comparison,
  List<int> added,
  List<int> removed,
  List<EnginePassiveAttributeChange> attributes,
  List<EnginePassiveAllocationChange> allocations,
  EnginePassivePointsChange? points,
});

typedef EngineTreePreviewOffer = ({
  String sessionId,
  int connectionId,
  EngineTreeEdit edit,
  EngineTreePreview preview,
});

class EngineSupportPreview {
  const EngineSupportPreview({
    required this.revision,
    required this.compatible,
    required this.before,
    required this.after,
    required this.deltas,
  });
  final int revision;
  final bool compatible;
  final EngineCalculation before;
  final EngineCalculation after;
  final List<EngineStatDelta> deltas;
}

class EngineCalculation {
  const EngineCalculation({
    required this.status,
    this.life,
    this.dps,
    required this.warnings,
  });

  final String status;
  final double? life;
  final double? dps;
  final List<String> warnings;
}

class EngineChange {
  const EngineChange({
    required this.snapshot,
    required this.kind,
    this.requestId = '',
    this.previousName = '',
    this.fields = const [],
  });
  final EngineSnapshot snapshot;
  final String kind;
  final String requestId;
  final String previousName;
  final List<String> fields;

  String get description => switch (kind) {
    'snapshot' => 'Получен снимок сессии',
    'created' => 'Сессия создана',
    'renamed' => 'Название: «$previousName» → «${snapshot.buildName}»',
    'calculated' => 'Расчёт сохранён',
    'imported' || 'edited' => 'XML сборки обновлён',
    _ => 'Сборка обновлена',
  };
}
