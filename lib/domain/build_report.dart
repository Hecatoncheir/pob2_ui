typedef JsonMap = Map<String, dynamic>;

BuildReport parseBuildReport(JsonMap result) => switch (result) {
  {'report': final JsonMap report} => BuildReport.fromJson(report),
  _ => throw const FormatException('Движок не вернул отчёт сборки'),
};

JsonMap jsonMap(dynamic value) => value is JsonMap ? value : const {};
List<JsonMap> jsonRows(dynamic value) => value is List
    ? value
          .map((row) => Map<String, dynamic>.unmodifiable(row as JsonMap))
          .toList(growable: false)
    : const [];
List<String> jsonStrings(dynamic value) => value is List
    ? value.map((row) => '$row').toList(growable: false)
    : const [];
String cleanPoB(String value) =>
    value.replaceAll(RegExp(r'\^x[0-9a-fA-F]{6}|\^\d'), '').trim();

class BuildReport {
  BuildReport.fromJson(JsonMap json) : raw = Map.unmodifiable(json) {
    if (json['source'] != 'ggg-native')
      throw const FormatException('Ожидался отчёт движка Go');
  }
  final JsonMap raw;
  JsonMap get stats => jsonMap(raw['stats']);
  Map<String, num> get auditStats => {
    for (final entry in stats.entries)
      if (entry.value case final num value when value.isFinite)
        entry.key: value,
  };
  int? get maxSupportGems => switch (raw['maxSupportGems']) {
    final int count when count > 0 => count,
    _ => null,
  };
  JsonMap get snapshot => jsonMap(raw['snapshot']);
  JsonMap get character => jsonMap(snapshot['buildInfo']);
  JsonMap get config => jsonMap(raw['config']);
  JsonMap get configPlaceholders => jsonMap(raw['configPlaceholders']);
  List<JsonMap> get groups => jsonRows(raw['groups']);
  Iterable<JsonMap> get skillGroups =>
      groups.where((group) => group['slotSupports'] != true);
  List<JsonMap> get items => jsonRows(raw['items']);
  List<JsonMap> get slots => jsonRows(raw['slots']);
  late final Map<int, JsonMap> socketedItems = _socketedItems();
  String get name => character['name'] as String? ?? 'Сборка';
  String get characterClass => character['class'] as String? ?? '—';
  int get level => character['level'] as int? ?? 0;
  int get weaponSet => raw['weaponSet'] as int? ?? 1;
  String get points => cleanPoB(raw['pointDisplay'] as String? ?? '');
  String get treeVersion => snapshot['treeVersion'] as String? ?? '—';
  int? get activeTreeSpec => switch (jsonMap(raw['activeSets'])['tree']) {
    final int id => id,
    _ => null,
  };
  List<({int id, String title})> get treeSpecs => [
    for (final row in jsonRows(jsonMap(raw['sets'])['tree']))
      if (row['id'] case final int id)
        (id: id, title: row['title'] is String ? row['title'] as String : ''),
  ];
  JsonMap get groupSelector => jsonMap(character['groups']);
  JsonMap get skillSelector => jsonMap(character['skills']);
  JsonMap groupSettingSelector(String key) {
    final value = character[key];
    if (value is! int || value < 0 || value > 100) return const {};
    return {
      'enabled': true,
      'selected': value,
      'entries': [
        {'id': 0, 'label': 'По умолчанию'},
        for (var i = 1; i <= 100; i++) {'id': i, 'label': '$i'},
      ],
    };
  }

  JsonMap get skillPartSelector => jsonMap(character['parts']);
  JsonMap get skillStatSetSelector => jsonMap(character['statSets']);
  String get mainSkill {
    final selected = skillSelector['selected'];
    return jsonRows(skillSelector['entries'])
            .where((entry) => entry['id'] == selected)
            .map((entry) => '${entry['label']}')
            .firstOrNull ??
        'Умение не выбрано';
  }

  Map<int, JsonMap> _socketedItems() {
    final byId = {for (final item in items) item['id']: item};
    return Map.unmodifiable({
      for (final slot in slots)
        if (slot case {'nodeId': final int nodeId, 'itemId': final int itemId})
          if (byId[itemId] case final item?) nodeId: item,
    });
  }

  late final Set<String> missingConditions = {
    for (final issue in jsonRows(raw['issues']))
      if (issue['code'] == 'missing' && issue['path'] is String)
        (issue['path'] as String).replaceFirst('config.', ''),
  };

  String? get rotationHint {
    if (stats['FullDPS'] is num) return null;
    for (final issue in jsonRows(raw['issues'])) {
      if (issue case {
        'path': 'rotation.unavailable',
        'message': final String text,
      }) {
        return text;
      }
    }
    return null;
  }

  bool get estimated =>
      jsonMap(raw['coverage'])['status'] == 'estimated' && warnings.isEmpty;

  late final List<String> warnings =
      [
            ...jsonStrings(raw['warnings']),
            ..._gemWarnings(),
            ..._itemWarnings(),
            ..._modifierWarnings(),
          ]
          .map(cleanPoB)
          .where((line) => line.isNotEmpty)
          .toSet()
          .toList(growable: false);

  Iterable<String> _gemWarnings() sync* {
    for (final group in groups) {
      for (final gem in jsonRows(group['gems'])) {
        if (gem['error'] case final String error when error.isNotEmpty)
          yield '${gem['name']}: $error';
      }
    }
  }

  Iterable<String> _itemWarnings() sync* {
    final messages = jsonStrings(raw['warnings']).toSet();
    final reported = <(String, String)>{};
    final pattern = RegExp(r'^item\.(\d+)\..+\.(line\.\d+)$');
    for (final issue in jsonRows(raw['issues'])) {
      final match = pattern.firstMatch('${issue['path']}');
      if (match == null || !messages.contains(issue['message'])) continue;
      reported.add((match[1]!, match[2]!));
    }
    for (final item in items.where((value) => value['active'] != false)) {
      for (final line in jsonRows(item['unsupported'])) {
        final key = ('${item['id']}', '${line['source']}');
        if (reported.contains(key)) continue;
        yield '${item['name']}: ${line['line']}';
      }
    }
  }

  Iterable<String> _modifierWarnings() sync* {
    for (final block in jsonRows(raw['customMods'])) {
      for (final line in jsonRows(block['unparsed'])) {
        yield '${block['title']}: ${line['line']}';
      }
    }
  }
}

String formatStat(dynamic value, {String suffix = '', int? fractionDigits}) {
  if (value is! num || !value.isFinite) return '—';
  final digits =
      fractionDigits ??
      (value.abs() < 10 && value != value.roundToDouble() ? 2 : 0);
  final parts = value.toStringAsFixed(digits).split('.');
  final integer = parts.first.replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
    (match) => '${match[1]}\u2009',
  );
  return '$integer${parts.length == 2 ? ',${parts[1]}' : ''}$suffix';
}

const resourceStats = {
  'Life': 'Здоровье',
  'LifeReserved': 'Резерв здоровья',
  'LifeUnreserved': 'Доступно здоровья',
  'Mana': 'Мана',
  'ManaReserved': 'Резерв маны',
  'ManaUnreserved': 'Доступно маны',
  'Spirit': 'Дух',
  'SpiritReserved': 'Резерв духа',
  'SpiritUnreserved': 'Доступно духа',
};

const resistanceStats = {
  'FireResist': 'Огонь',
  'ColdResist': 'Холод',
  'LightningResist': 'Молния',
  'ChaosResist': 'Хаос',
};

const resistanceRows = {
  'Total': 'Сумма',
  'Penalty': 'Штраф',
  'Uncapped': 'Без предела',
  'Max': 'Предел',
  '': 'Действует',
  'OverCap': 'Превышение',
};

final resistanceLabels = {
  for (final type in resistanceStats.entries)
    for (final row in resistanceRows.entries)
      '${type.key}${row.key}': '${type.value} · ${row.value.toLowerCase()}',
};

const armourEventStats = {
  'BaseArmourBreak': 'Базовое разрушение за удар',
  'ArmourBreakPerHit': 'Разрушение брони за попадание',
  'ArmourBreakSeconds': 'Длительность разрушения, с',
  'FirstArmourBreakSeconds': 'До полного разрушения, с',
  'ArmourBreakCount': 'Полных разрушений',
  'ArmourBreakUptimePct': 'Броня полностью разрушена, % времени',
  'SunderCount': 'Наложений расколотой брони',
  'SunderedUptimePct': 'Броня расколота, % времени',
  'ArmourBreakConsumed': 'Поглощений разрушения',
  'ArmourBreakExpired': 'Истечений эффекта разрушения',
  'FinalEnemyArmour': 'Броня в конце боя',
};

const skillDetails = {
  'DamagePerAttempt': 'Урон за попытку с учётом промаха',
  'DirectHitDPS': 'DPS прямых попаданий',
  'SingleStreamDPS': 'DPS одного снаряда при контакте',
  'PartExposurePct': 'Восприимчивость от бомбы, %',
  'SkillQualityBonus': 'Бонус качества умений, %',
  'SkillPartDPS': 'DPS выбранной части',
  'BlinkCooldown': 'Перезарядка Скачка, с',
  'ManaPerRemnant': 'Мана за сгусток',
  'EffectiveGemLevel': 'Уровень с прибавками',
  'ExtraLightningPct': 'Доп. урон молнией, %',
  'LightningAsColdPct': 'Урон молнией в виде холода, %',
  'ElectrocutionDamage': 'Урон для накопления электризации',
  'Electrocutions': 'Электризаций за бой',
  'ManaCostEfficiency': 'Эффективность затрат маны, %',
  'ESPerShockedKill': 'Энергощит за убийство врага под шоком',
  'OrbLimit': 'Предел сфер',
  'OrbsCreated': 'Сфер создано за бой',
  'UnleashRepeats': 'Повторы Высвобождения',
  'OrbDischarges': 'Разряды всех сфер',
  'InfusedArcs': 'Цепей молний с насыщением',
  'RemnantEchoes': 'Повторно собрано сгустков',
  'RemnantManaRestored': 'Мана от сгустков',
  'LivingLightningDPS': 'Из них Живая молния, урон/с',
  'StaticShocksDPS': 'Из них Статический шок, урон/с',
  'ChoirBoltDPS': 'Хор бури, урон/с',
  'ChoirBoltUses': 'Срабатывания Хора бури',
  'LightningExposurePct': 'Снижение сопротивления молнии, %',
  'ExposureUptimePct': 'Время восприимчивости, %',
  'RotationShockUptimePct': 'Время под шоком в ротации, %',
  'PeakShockPct': 'Максимальный эффект шока, %',
  'FullMinionDPS': 'Из них приспешники, урон/с',
  'TriggeredDPS': 'Из них срабатывания, урон/с',
  'MinionSpecialDPS': 'Из них особые атаки приспешников, урон/с',
  'MinionGasDPS': 'Яд газового облака, урон/с',
  'MinionSpecialUses': 'Особых атак и команд',
  'MinionCommandMana': 'Мана на команды',
  'MinionRage': 'Свирепость разорителя',
  'ChargedUses': 'Применений с зарядами',
  'RepeatedStrikes': 'Дополнительных ударов',
  'EnemyLeechResistance': 'Сопротивление похищению, %',
  'RotationSeconds': 'Длительность боя, с',
  'RotationManaSpent': 'Потрачено маны',
  'RotationManaPerSecond': 'Расход маны в секунду',
  'RotationManaRestored': 'Восстановлено маны',
  'RotationManaRemaining': 'Мана в конце боя',
  'RotationLifeSpent': 'Потрачено здоровья',
  'RotationLifePerSecond': 'Расход здоровья в секунду',
  'RotationLifeRestored': 'Восстановлено здоровья',
  'RotationLifeRemaining': 'Здоровье в конце боя',
  'ResourceMisses': 'Пропущено применений из-за нехватки ресурсов',
  'LifeCost': 'Здоровье за применение',
  'TriggerActivations': 'Срабатываний метакамней',
  'TriggeredCasts': 'Автоматически сотворено чар',
  'TriggerEnergyCapacity': 'Вместимость шкал энергии',
  'TriggerEnergyGained': 'Получено энергии до ограничения',
  'TriggerEnergyRemaining': 'Остаток энергии',
  'TriggerCooldownMisses': 'Чары пропущены из-за перезарядки',
  'TriggerResourceMisses': 'Чары пропущены из-за нехватки ресурсов',
  'MinionDPS': 'Базовые атаки всей группы, урон/с',
  'MinionLevel': 'Уровень приспешников',
  'MinionCount': 'Приспешников в группе',
  'EmpoweredZombies': 'Из них усиленных зомби',
  'MinionBaseHit': 'Базовый урон приспешника за удар',
  'MinionAverageDamage': 'Средний урон приспешника за удар',
  'MinionAttackRate': 'Атак приспешника в секунду',
  'MinionCritChance': 'Шанс крита приспешника, %',
  'MinionCritBonus': 'Бонус к урону крита приспешника, %',
  'SummonSeconds': 'Время призыва, с',
  'LifeOnKill': 'Восстановление здоровья за убийство',
  'DetonatorAreaPct': 'Увеличение площади детонатора, %',
  'AilmentChancePct': 'Увеличение шанса наложить состояния, %',
  'BlindEffectPct': 'Увеличение эффекта ослепления, %',
  'ChillDurationPct': 'Увеличение длительности охлаждения, %',
  'ChillMagnitudePct': 'Увеличение силы охлаждения, %',
  'AttackAttempts': 'Ударов за бой до проверки попадания',
  'ExpectedAttackHits': 'Ожидаемое число попаданий за бой',
  'FollowupHits': 'Срабатываний отдельных частей атак',
  'NearbyTargetDPS': 'Дополнительные цели, урон/с',
  'BrokenStanceDamage': 'Дополнительный урон от разбитой стойки до защиты',
  'FreezeReadyPct': 'Порог готовности к заморозке, %',
  'ArcticStageLimit': 'Предел стадий ледяной брони',
  'ArcticStageSeconds': 'Время накопления стадии, с',
  'ArcticStages': 'Стадий ледяной брони к концу боя',
  'ArcticExplosions': 'Ответных взрывов ледяной брони',
  'ArcticExplosionDamage': 'Урон взрыва ледяной брони до защиты',
  'DotActiveSeconds': 'Суммарное время действия периодических эффектов, с',
  'DecayApplied': 'Накоплено разложения',
  'ContagionSpreadPct': 'Усиление инфекции при переносе, %',
  'TornadoElementalDPS': 'Стихийная часть урона торнадо в секунду',
  'EnemyArmour': 'Оставшаяся броня цели',
  'EnemyArmourLost': 'Разрушено брони цели',
  'EnemyPhysicalHitTakenPct': 'Дополнительный физический урон от попаданий, %',
  'EnemyPhysicalReduction': 'Снижение физического урона вручную, %',
  ...armourEventStats,
  'FullPhysicalBonusDPS': 'Дополнительный DPS от разрушения брони',
  'ManaWaitSeconds': 'Ожидание восстановления маны, с',
  'SummonedAttacks': 'Завершённых атак призванных зомби',
  'SummonedAttackSeconds': 'Суммарное время атак зомби, с',
  'MinionLifetime': 'Время жизни после призыва, с',
  'MinionTravelSeconds': 'Время подхода после призыва, с',
  'HeartOfIceLevel': 'Уровень «Ледяного сердца»',
  'HeartOfIceActive': 'Действует «Ледяное сердце»',
  'PresenceRadius': 'Радиус присутствия, м',
  'PresenceFreezeThresholdPct': 'Изменение порога заморозки в присутствии, %',
  'EffectiveFreezeThreshold': 'Порог заморозки с учётом эффектов',
  'ChilledTarget': 'Цель охлаждена',
  'OpeningHitChance': 'Шанс попадания до ослепления, %',
  'OpeningCritChance': 'Шанс критического удара до ослепления, %',
  'EnemyBlindCritPct': 'Изменение шанса критического удара ослеплённой цели, %',
  'EnemyCritChance': 'Шанс критического удара противника, %',
  'StolenSight': 'Действует «Похищенное зрение»',
  'LifeRecoveryPct': 'Увеличение скорости восстановления здоровья, %',
  'SelfWitheredPct':
      'Дополнительный периодический урон по герою от Истощения, %',
  'IncomingDotAfterWither':
      'Периодический урон по герою с Истощением в секунду',
  'FireDetonations': 'Ловушек активировано огненным умением',
  'TrapRefundChance': 'Шанс вернуть применение за убийство, %',
  'TrapUsesRecovered': 'Возвращено применений ловушек за убийства',
  'LifeRecoveredOnKill': 'Восстановлено здоровья за убийства',
  'FreezeUses': 'Доступно поглощений одной заморозки',
  'ElectrocuteUses': 'Доступно поглощений одной электризации',
  'ElectrocutionsConsumed': 'Поглощений электризации',
  'AvailableDartTriggers': 'Возможных запусков дротиков вне итогового DPS',
  'DartTriggers': 'Запусков дротиков',
  'MaimUptimePct': 'Время действия увечья, %',
  'MaimSlowPct': 'Замедление от увечья, %',
  'MaimedHitChance': 'Шанс попадания по изувеченной цели, %',
  'CullThresholdPct': 'Порог добивания, % здоровья',
  'CullAtSeconds': 'Первое возможное добивание, с',
  'ImpalesApplied': 'Наложено проколов',
  'ImpalesExtracted': 'Извлечено проколов',
  'ImpaleExtraPhysical': 'Урон извлечённых проколов до защиты цели',
  'ImpalePoisonEruption': 'Урон от выбросов яда до защиты цели',
  'IceFragmentHits': 'Ударов ледяными осколками',
  'LinkedLevel': 'Уровень связанного удара',
  'StoredUses': 'Запас применений',
  'TrapLimitBonus': 'Дополнительные ловушки на поле',
  'TrapAreaPct': 'Изменение площади действия ловушки, %',
  'RearmChance': 'Шанс повторного взведения, %',
  'SecondaryCount': 'Малых взрывов за срабатывание',
  'SecondaryHits': 'Попаданий малых взрывов за бой',
  'FrozenExplosions': 'Взрывов по замороженной цели',
  'FireExplosions': 'Взрывов по подожжённой цели',
  'FreezeMultiplier': 'Множитель накопления заморозки',
  'FreezeCount': 'Заморозок за бой',
  'FreezeUptimePct': 'Доля времени в заморозке, %',
  'FreezeBuildupPct': 'Накоплено заморозки к концу боя, %',
  'FlammabilityPerAttempt': 'Горючесть за попытку попадания, п. п.',
  'FlammabilityPct': 'Горючесть при непрерывных ударах, %',
  'RotationFlammabilityPct': 'Пик горючести за бой, %',
  'EffectiveHitDPS': 'DPS попаданий по цели',
  'EffectiveDotDPS': 'Постепенный DPS умения по цели',
  'AilmentDPS': 'DPS состояний умения',
  'BleedDPS': 'Кровотечение, урон/с',
  'PoisonDPS': 'Яд, урон/с',
  'IgniteDPS': 'Поджог, урон/с',
  'ShockTakenPct': 'Доп. урон от шока, %',
  'WitheredTakenPct': 'Доп. постепенный урон от истощения, %',
  'IgniteUptimePct': 'Доля времени под поджогом, %',
  'PoisonUptimePct': 'Доля времени под действием яда, %',
  'BleedUptimePct': 'Доля времени с кровотечением, %',
  'ShockUptimePct': 'Доля времени под шоком умения, %',
  'PoisonStacks': 'Среднее число отравлений',
  'UsesPerSecond': 'Применений в секунду',
  'SuccessfulHitsPerSecond': 'Попаданий в секунду',
  'CycleSeconds': 'Длительность цикла, с',
  'DPSGroups': 'Умений в цикле',
  'FullHitDPS': 'Попадания за цикл, урон/с',
  'FullDotDPS': 'Длительные эффекты за цикл, урон/с',
  'FullAilmentDPS': 'Состояния за цикл, урон/с',
  'FireAverage': 'Средний урон огнём',
  'ChaosAverage': 'Средний урон хаосом',
  'QualityChains': 'Дополнительные цепи от качества',
  'QualityPierced': 'Бонус после пронзания от качества, %',
  'QualityProjectileSpeed': 'Скорость снарядов от качества, %',
  'DotDPS': 'Постепенный DPS до защиты цели',
  'BaseDotDPS': 'Базовый постепенный урон в секунду',
  'BaseDuration': 'Базовая длительность, с',
  'ZombieLimit': 'Базовый предел зомби',
  'ChargedZombieHitBonus': 'Бонус к урону усиленного зомби, %',
  'ShieldArmour': 'Броня щита',
  'PhysicalAverage': 'Средний физический урон',
  'ColdAverage': 'Средний урон холодом',
  'LightningAverage': 'Средний урон молнией',
  'ConversionPct': 'Преобразование физического урона, %',
};

const statGroups = <String, Map<String, String>>{
  'Урон': {
    'HitDPS': 'DPS до защиты цели, одно попадание',
    ...skillDetails,
    'TotalDPS': 'DPS основного умения',
    'FullDPS': 'DPS ротации',
    'BladeHitDPS': 'Удары героя, урон/с',
    'ShadeDashDPS': 'Рывки теней, урон/с',
    'FinalStrikes': 'Завершающих ударов с повторами',
    'FinalStrikeRepeats': 'Из них повторов',
    'ShadeDashes': 'Рывков теней за бой',
    'PeakShades': 'Максимум теней за бой',
    'ShadeLimit': 'Предел теней',
    'ShadeLife': 'Здоровье тени',
    'ShadeDuration': 'Время жизни тени, с',
    'ScapegoatTriggers': 'Теней от «Козла отпущения»',
    'CloseCombatPct': 'Больше урона от близости цели, %',
    'MainHandCrit': 'Шанс крита первого кинжала, %',
    'OffHandCrit': 'Шанс крита второго кинжала, %',
    'AverageDamage': 'Средний урон попадания до защиты цели',
    'Speed': 'Скорость',
    'CastSeconds': 'Время сотворения, с',
    'AttackSeconds': 'Базовое время атаки, с',
    'AttackDamagePct': 'Множитель урона атаки, %',
    'WeaponPhysicalMin': 'Мин. физ. урон оружия',
    'WeaponPhysicalMax': 'Макс. физ. урон оружия',
    'WeaponSpeed': 'Атак оружием в секунду',
    'BaseManaCost': 'Базовый расход маны',
    'ManaCost': 'Расход маны с поддержками',
    'BaseCooldown': 'Перезарядка, с',
    'CritBonus': 'Критический урон сверх обычного, %',
    'CritChance': 'Шанс критического удара, %',
    'HitChance': 'Шанс попадания, %',
  },
  'Ресурсы': {
    ...resourceStats,
    'MaxRunicWard': 'Рунический барьер',
    'RunicWardRegen': 'Восстановление барьера в секунду',
    'MaxDarkness': 'Предел тьмы',
    'ShadeIntercepted': 'Урон, принятый тенью',
    'ShadeLifeRecouped': 'Здоровье от возмещения урона теней',
    'WardSpent': 'Поглощено руническим барьером',
    'LifeBonus': 'Бонус здоровья',
    'ManaBonus': 'Бонус маны',
    'SpiritBonus': 'Бонус духа',
    'EnergyShield': 'Энергощит',
    'LifeRegen': 'Регенерация здоровья',
    'ManaRegen': 'Регенерация маны',
  },
  'Защита': {
    'Armour': 'Броня',
    'Evasion': 'Уклонение',
    'EvasionAfterHit': 'Уклонение после попадания по врагу',
    'EffectiveHitPool': 'Эффективное здоровье',
    'BlockChance': 'Блок',
  },
  'Сопротивления': resistanceStats,
  'Характеристики': {
    'Str': 'Сила',
    'Dex': 'Ловкость',
    'Int': 'Интеллект',
    'MovementSpeedMod': 'Передвижение',
  },
};

String statLabel(String key) =>
    statGroups.values
        .expand((group) => group.entries)
        .where((entry) => entry.key == key)
        .map((entry) => entry.value)
        .firstOrNull ??
    key;
