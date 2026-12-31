/// Root serializable GameState with derived cultivation stat calculations.
library;

import 'dart:math' as math;

import '../data/herbs_and_pills_data.dart';
import '../data/meridians_data.dart';
import '../data/realms_data.dart';
import 'combat.dart';
import 'item.dart';
import 'log_entry.dart';
import 'meridian.dart';
import 'realm.dart';

enum OriginBackground {
  herbGatherer(
    'Herb Gatherer',
    'Raised on Misty Valley slopes. Starts with Wood affinity, extra herbs, and +10 Alchemy XP.',
    ElementType.wood,
  ),
  swordDisciple(
    'Sword Disciple',
    'Outer-court blade initiate. Starts with Metal affinity, higher ATK, and an extra martial technique.',
    ElementType.metal,
  ),
  fallenNoble(
    'Fallen Scholar',
    'Exiled clan heir carrying heirloom pills, Spirit Stones, and steady Dao Heart.',
    ElementType.water,
  );

  const OriginBackground(this.title, this.description, this.affinity);
  final String title;
  final String description;
  final ElementType affinity;

  static OriginBackground fromName(String? value) {
    return OriginBackground.values.firstWhere(
      (o) => o.name == value,
      orElse: () => OriginBackground.herbGatherer,
    );
  }
}

enum GameEnding {
  none,
  ascended,
  lifespanExhausted,
  slain;

  static GameEnding fromName(String? value) {
    return GameEnding.values.firstWhere(
      (e) => e.name == value,
      orElse: () => GameEnding.none,
    );
  }
}

class GameState {
  const GameState({
    required this.schemaVersion,
    required this.name,
    required this.origin,
    required this.affinity,
    required this.day,
    required this.startAgeYears,
    required this.lifespanBonusYears,
    required this.realmIndex,
    required this.cultivationQi,
    required this.hp,
    required this.qi,
    required this.daoHeart,
    required this.toxicity,
    required this.injuryTurns,
    required this.spiritStones,
    required this.alchemyXp,
    required this.currentLocationId,
    required this.meridians,
    required this.inventory,
    required this.learnedTechniqueIds,
    required this.equippedTechniqueIds,
    required this.tempAttackBuff,
    required this.tempDefenseBuff,
    required this.buffDaysRemaining,
    required this.battlesWon,
    required this.breakthroughsAttempted,
    required this.breakthroughsSucceeded,
    required this.pillsRefined,
    required this.herbsForaged,
    required this.defeatedBossIds,
    required this.activeCombat,
    required this.activeEncounter,
    required this.logs,
    required this.nextLogId,
    required this.ending,
    required this.rngSeed,
    required this.lastSavedIso,
    this.sandboxMode = false,
  });

  static const int currentSchemaVersion = 1;
  static const int maxLogEntries = 220;

  final int schemaVersion;
  final String name;
  final OriginBackground origin;
  final ElementType affinity;

  final int day;
  final int startAgeYears;
  final int lifespanBonusYears;

  final int realmIndex;
  final int cultivationQi;
  final int hp;
  final int qi;

  /// 0..100 mental composure / heavenly dao resistance.
  final double daoHeart;

  /// 0..100 pill impurity burden. High toxicity lowers breakthrough odds and hurts qi flow.
  final double toxicity;

  /// Remaining recovery days from setback or serious wound.
  final int injuryTurns;

  final int spiritStones;
  final int alchemyXp;
  final String currentLocationId;

  final List<MeridianState> meridians;
  final List<InventoryItem> inventory;
  final List<String> learnedTechniqueIds;
  final List<String> equippedTechniqueIds;

  final int tempAttackBuff;
  final int tempDefenseBuff;
  final int buffDaysRemaining;

  final int battlesWon;
  final int breakthroughsAttempted;
  final int breakthroughsSucceeded;
  final int pillsRefined;
  final int herbsForaged;
  final List<String> defeatedBossIds;

  final CombatState? activeCombat;
  final ActiveEncounter? activeEncounter;
  final List<LogEntry> logs;
  final int nextLogId;
  final GameEnding ending;
  final int rngSeed;
  final String lastSavedIso;
  final bool sandboxMode;

  RealmStage get realmStage =>
      RealmsData.all[realmIndex.clamp(0, RealmsData.all.length - 1)];

  int get ageYears => startAgeYears + (day ~/ 360);
  int get maxLifespanYears => realmStage.lifespanYears + lifespanBonusYears;
  int get remainingYears => math.max(0, maxLifespanYears - ageYears);

  String get calendarDate {
    final year = (day ~/ 360) + 1;
    final rem = day % 360;
    final month = (rem ~/ 30) + 1;
    final dom = (rem % 30) + 1;
    return 'Year $year · Month $month · Day $dom';
  }

  int get alchemyLevel {
    if (alchemyXp < 60) return 1;
    if (alchemyXp < 160) return 2;
    if (alchemyXp < 320) return 3;
    if (alchemyXp < 540) return 4;
    if (alchemyXp < 850) return 5;
    return 6;
  }

  int get nextAlchemyLevelXp {
    return switch (alchemyLevel) {
      1 => 60,
      2 => 160,
      3 => 320,
      4 => 540,
      5 => 850,
      _ => 1200,
    };
  }

  MeridianState meridianById(String id) {
    return meridians.firstWhere(
      (m) => m.id == id,
      orElse: () => MeridianState(
        id: id,
        condition: MeridianCondition.sealed,
        purity: 40,
        flowLevel: 0,
      ),
    );
  }

  int get openMeridianCount => meridians.where((m) => m.isUsable).length;
  int get harmonizedMeridianCount =>
      meridians.where((m) => m.condition == MeridianCondition.harmonized).length;
  int get crackedMeridianCount =>
      meridians.where((m) => m.condition == MeridianCondition.cracked).length;

  int get _meridianHp => _sumMeridian((d, s) => (d.maxHpBonus * s.statScale).round());
  int get _meridianQi => _sumMeridian((d, s) => (d.maxQiBonus * s.statScale).round());
  int get _meridianAtk => _sumMeridian((d, s) => (d.attackBonus * s.statScale).round());
  int get _meridianDef => _sumMeridian((d, s) => (d.defenseBonus * s.statScale).round());
  int get _meridianSpd => _sumMeridian((d, s) => (d.speedBonus * s.statScale).round());

  double get meridianQiRegenBonus {
    var total = 0.0;
    for (final state in meridians) {
      if (!state.isUsable) continue;
      final def = MeridiansData.byId(state.id);
      if (def != null) {
        total += def.qiRegenBonus * state.statScale;
      }
    }
    return total;
  }

  double get meridianBreakthroughBonus {
    var total = 0.0;
    for (final state in meridians) {
      if (!state.isUsable) continue;
      final def = MeridiansData.byId(state.id);
      if (def != null) {
        total += def.breakthroughBonus * state.statScale;
      }
    }
    return total.clamp(0.0, 0.32);
  }

  int _sumMeridian(int Function(MeridianDefinition def, MeridianState state) fn) {
    var sum = 0;
    for (final state in meridians) {
      if (!state.isUsable) continue;
      final def = MeridiansData.byId(state.id);
      if (def != null) sum += fn(def, state);
    }
    return sum;
  }

  double get _injuryMultiplier => injuryTurns > 0 ? 0.85 : 1.0;

  int get maxHp => (realmStage.baseHp + _meridianHp).clamp(40, 99999);
  int get maxQi => (realmStage.baseQi + _meridianQi).clamp(30, 99999);

  int get attack =>
      (((realmStage.baseAttack + _meridianAtk + (origin == OriginBackground.swordDisciple ? 4 : 0)) *
                  _injuryMultiplier) +
              (buffDaysRemaining > 0 ? tempAttackBuff : 0))
          .round();

  int get defense =>
      (((realmStage.baseDefense + _meridianDef) * _injuryMultiplier) +
              (buffDaysRemaining > 0 ? tempDefenseBuff : 0))
          .round();

  int get speed => realmStage.baseSpeed + _meridianSpd;

  int get combatPower =>
      (maxHp * 0.22 + maxQi * 0.14 + attack * 3.1 + defense * 2.4 + speed * 1.4).round();

  int getItemQuantity(String itemId, {PillGrade? grade}) {
    var total = 0;
    for (final entry in inventory) {
      if (entry.itemId == itemId && (grade == null || entry.grade == grade)) {
        total += entry.quantity;
      }
    }
    return total;
  }

  bool hasIngredients(Map<String, int> reqs) {
    for (final entry in reqs.entries) {
      if (getItemQuantity(entry.key) < entry.value) return false;
    }
    return true;
  }

  List<InventoryItem> get usableBreakthroughPills {
    return inventory.where((entry) {
      final def = HerbsAndPillsData.byId(entry.itemId);
      return def != null && def.breakthroughBonus > 0 && entry.quantity > 0;
    }).toList();
  }

  List<InventoryItem> get combatPills {
    return inventory.where((entry) {
      final def = HerbsAndPillsData.byId(entry.itemId);
      return def != null && def.combatUsable && entry.quantity > 0;
    }).toList();
  }

  double get breakthroughReadiness =>
      (cultivationQi / realmStage.qiRequired).clamp(0.0, 1.0);

  bool get canAttemptBreakthrough =>
      ending == GameEnding.none &&
      realmIndex < RealmsData.all.length - 1 &&
      cultivationQi >= realmStage.qiRequired;

  GameState copyWith({
    String? name,
    OriginBackground? origin,
    ElementType? affinity,
    int? day,
    int? startAgeYears,
    int? lifespanBonusYears,
    int? realmIndex,
    int? cultivationQi,
    int? hp,
    int? qi,
    double? daoHeart,
    double? toxicity,
    int? injuryTurns,
    int? spiritStones,
    int? alchemyXp,
    String? currentLocationId,
    List<MeridianState>? meridians,
    List<InventoryItem>? inventory,
    List<String>? learnedTechniqueIds,
    List<String>? equippedTechniqueIds,
    int? tempAttackBuff,
    int? tempDefenseBuff,
    int? buffDaysRemaining,
    int? battlesWon,
    int? breakthroughsAttempted,
    int? breakthroughsSucceeded,
    int? pillsRefined,
    int? herbsForaged,
    List<String>? defeatedBossIds,
    CombatState? activeCombat,
    bool clearCombat = false,
    ActiveEncounter? activeEncounter,
    bool clearEncounter = false,
    List<LogEntry>? logs,
    int? nextLogId,
    GameEnding? ending,
    int? rngSeed,
    String? lastSavedIso,
    bool? sandboxMode,
  }) {
    final nextRealm = realmIndex ?? this.realmIndex;
    final nextMeridians = meridians ?? this.meridians;
    final draft = GameState(
      schemaVersion: schemaVersion,
      name: name ?? this.name,
      origin: origin ?? this.origin,
      affinity: affinity ?? this.affinity,
      day: math.max(0, day ?? this.day),
      startAgeYears: startAgeYears ?? this.startAgeYears,
      lifespanBonusYears: lifespanBonusYears ?? this.lifespanBonusYears,
      realmIndex: nextRealm.clamp(0, RealmsData.all.length - 1),
      cultivationQi: math.max(0, cultivationQi ?? this.cultivationQi),
      hp: hp ?? this.hp,
      qi: qi ?? this.qi,
      daoHeart: (daoHeart ?? this.daoHeart).clamp(0.0, 100.0),
      toxicity: (toxicity ?? this.toxicity).clamp(0.0, 100.0),
      injuryTurns: math.max(0, injuryTurns ?? this.injuryTurns),
      spiritStones: math.max(0, spiritStones ?? this.spiritStones),
      alchemyXp: math.max(0, alchemyXp ?? this.alchemyXp),
      currentLocationId: currentLocationId ?? this.currentLocationId,
      meridians: nextMeridians,
      inventory: inventory ?? this.inventory,
      learnedTechniqueIds: learnedTechniqueIds ?? this.learnedTechniqueIds,
      equippedTechniqueIds: equippedTechniqueIds ?? this.equippedTechniqueIds,
      tempAttackBuff: math.max(0, tempAttackBuff ?? this.tempAttackBuff),
      tempDefenseBuff: math.max(0, tempDefenseBuff ?? this.tempDefenseBuff),
      buffDaysRemaining: math.max(0, buffDaysRemaining ?? this.buffDaysRemaining),
      battlesWon: battlesWon ?? this.battlesWon,
      breakthroughsAttempted:
          breakthroughsAttempted ?? this.breakthroughsAttempted,
      breakthroughsSucceeded:
          breakthroughsSucceeded ?? this.breakthroughsSucceeded,
      pillsRefined: pillsRefined ?? this.pillsRefined,
      herbsForaged: herbsForaged ?? this.herbsForaged,
      defeatedBossIds: defeatedBossIds ?? this.defeatedBossIds,
      activeCombat: clearCombat ? null : (activeCombat ?? this.activeCombat),
      activeEncounter:
          clearEncounter ? null : (activeEncounter ?? this.activeEncounter),
      logs: logs ?? this.logs,
      nextLogId: nextLogId ?? this.nextLogId,
      ending: ending ?? this.ending,
      rngSeed: rngSeed ?? this.rngSeed,
      lastSavedIso: lastSavedIso ?? this.lastSavedIso,
      sandboxMode: sandboxMode ?? this.sandboxMode,
    );
    return GameState(
      schemaVersion: draft.schemaVersion,
      name: draft.name,
      origin: draft.origin,
      affinity: draft.affinity,
      day: draft.day,
      startAgeYears: draft.startAgeYears,
      lifespanBonusYears: draft.lifespanBonusYears,
      realmIndex: draft.realmIndex,
      cultivationQi: draft.cultivationQi,
      hp: draft.hp.clamp(0, draft.maxHp),
      qi: draft.qi.clamp(0, draft.maxQi),
      daoHeart: draft.daoHeart,
      toxicity: draft.toxicity,
      injuryTurns: draft.injuryTurns,
      spiritStones: draft.spiritStones,
      alchemyXp: draft.alchemyXp,
      currentLocationId: draft.currentLocationId,
      meridians: draft.meridians,
      inventory: draft.inventory,
      learnedTechniqueIds: draft.learnedTechniqueIds,
      equippedTechniqueIds: draft.equippedTechniqueIds,
      tempAttackBuff: draft.tempAttackBuff,
      tempDefenseBuff: draft.tempDefenseBuff,
      buffDaysRemaining: draft.buffDaysRemaining,
      battlesWon: draft.battlesWon,
      breakthroughsAttempted: draft.breakthroughsAttempted,
      breakthroughsSucceeded: draft.breakthroughsSucceeded,
      pillsRefined: draft.pillsRefined,
      herbsForaged: draft.herbsForaged,
      defeatedBossIds: draft.defeatedBossIds,
      activeCombat: draft.activeCombat,
      activeEncounter: draft.activeEncounter,
      logs: draft.logs,
      nextLogId: draft.nextLogId,
      ending: draft.ending,
      rngSeed: draft.rngSeed,
      lastSavedIso: draft.lastSavedIso,
      sandboxMode: draft.sandboxMode,
    );
  }

  GameState addLog(
    LogCategory category,
    String title,
    String message, {
    LogSeverity severity = LogSeverity.info,
  }) {
    final entry = LogEntry(
      id: nextLogId,
      day: day,
      category: category,
      severity: severity,
      title: title,
      message: message,
    );
    final updated = [entry, ...logs];
    if (updated.length > maxLogEntries) {
      updated.removeRange(maxLogEntries, updated.length);
    }
    return copyWith(logs: updated, nextLogId: nextLogId + 1);
  }

  Map<String, dynamic> toJson() => {
        'schemaVersion': schemaVersion,
        'name': name,
        'origin': origin.name,
        'affinity': affinity.name,
        'day': day,
        'startAgeYears': startAgeYears,
        'lifespanBonusYears': lifespanBonusYears,
        'realmIndex': realmIndex,
        'cultivationQi': cultivationQi,
        'hp': hp,
        'qi': qi,
        'daoHeart': daoHeart,
        'toxicity': toxicity,
        'injuryTurns': injuryTurns,
        'spiritStones': spiritStones,
        'alchemyXp': alchemyXp,
        'currentLocationId': currentLocationId,
        'meridians': meridians.map((m) => m.toJson()).toList(),
        'inventory': inventory.map((i) => i.toJson()).toList(),
        'learnedTechniqueIds': learnedTechniqueIds,
        'equippedTechniqueIds': equippedTechniqueIds,
        'tempAttackBuff': tempAttackBuff,
        'tempDefenseBuff': tempDefenseBuff,
        'buffDaysRemaining': buffDaysRemaining,
        'battlesWon': battlesWon,
        'breakthroughsAttempted': breakthroughsAttempted,
        'breakthroughsSucceeded': breakthroughsSucceeded,
        'pillsRefined': pillsRefined,
        'herbsForaged': herbsForaged,
        'defeatedBossIds': defeatedBossIds,
        'activeCombat': activeCombat?.toJson(),
        'activeEncounter': activeEncounter?.toJson(),
        'logs': logs.map((l) => l.toJson()).toList(),
        'nextLogId': nextLogId,
        'ending': ending.name,
        'rngSeed': rngSeed,
        'lastSavedIso': lastSavedIso,
        'sandboxMode': sandboxMode,
      };

  factory GameState.fromJson(Map<String, dynamic> json) {
    final meridianList = (json['meridians'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(MeridianState.fromJson)
        .toList();
    return GameState(
      schemaVersion: (json['schemaVersion'] as num?)?.toInt() ?? currentSchemaVersion,
      name: json['name'] as String? ?? 'Wanderer',
      origin: OriginBackground.fromName(json['origin'] as String?),
      affinity: ElementType.fromName(json['affinity'] as String?),
      day: (json['day'] as num?)?.toInt() ?? 0,
      startAgeYears: (json['startAgeYears'] as num?)?.toInt() ?? 16,
      lifespanBonusYears: (json['lifespanBonusYears'] as num?)?.toInt() ?? 0,
      realmIndex: ((json['realmIndex'] as num?)?.toInt() ?? 0)
          .clamp(0, RealmsData.all.length - 1),
      cultivationQi: (json['cultivationQi'] as num?)?.toInt() ?? 0,
      hp: (json['hp'] as num?)?.toInt() ?? 100,
      qi: (json['qi'] as num?)?.toInt() ?? 60,
      daoHeart: (json['daoHeart'] as num?)?.toDouble() ?? 70.0,
      toxicity: (json['toxicity'] as num?)?.toDouble() ?? 0.0,
      injuryTurns: (json['injuryTurns'] as num?)?.toInt() ?? 0,
      spiritStones: (json['spiritStones'] as num?)?.toInt() ?? 0,
      alchemyXp: (json['alchemyXp'] as num?)?.toInt() ?? 0,
      currentLocationId:
          json['currentLocationId'] as String? ?? 'bamboo_foothills',
      meridians: meridianList.isEmpty ? MeridiansData.initialStates() : meridianList,
      inventory: (json['inventory'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(InventoryItem.fromJson)
          .where((e) => e.quantity > 0 && e.itemId.isNotEmpty)
          .toList(),
      learnedTechniqueIds:
          (json['learnedTechniqueIds'] as List<dynamic>? ?? const [])
              .map((e) => e.toString())
              .toList(),
      equippedTechniqueIds:
          (json['equippedTechniqueIds'] as List<dynamic>? ?? const [])
              .map((e) => e.toString())
              .toList(),
      tempAttackBuff: (json['tempAttackBuff'] as num?)?.toInt() ?? 0,
      tempDefenseBuff: (json['tempDefenseBuff'] as num?)?.toInt() ?? 0,
      buffDaysRemaining: (json['buffDaysRemaining'] as num?)?.toInt() ?? 0,
      battlesWon: (json['battlesWon'] as num?)?.toInt() ?? 0,
      breakthroughsAttempted:
          (json['breakthroughsAttempted'] as num?)?.toInt() ?? 0,
      breakthroughsSucceeded:
          (json['breakthroughsSucceeded'] as num?)?.toInt() ?? 0,
      pillsRefined: (json['pillsRefined'] as num?)?.toInt() ?? 0,
      herbsForaged: (json['herbsForaged'] as num?)?.toInt() ?? 0,
      defeatedBossIds: (json['defeatedBossIds'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      activeCombat: json['activeCombat'] is Map<String, dynamic>
          ? CombatState.fromJson(json['activeCombat'] as Map<String, dynamic>)
          : null,
      activeEncounter: json['activeEncounter'] is Map<String, dynamic>
          ? ActiveEncounter.fromJson(
              json['activeEncounter'] as Map<String, dynamic>)
          : null,
      logs: (json['logs'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(LogEntry.fromJson)
          .toList(),
      nextLogId: (json['nextLogId'] as num?)?.toInt() ?? 1,
      ending: GameEnding.fromName(json['ending'] as String?),
      rngSeed: (json['rngSeed'] as num?)?.toInt() ?? 42069,
      lastSavedIso: json['lastSavedIso'] as String? ?? '',
      sandboxMode: json['sandboxMode'] as bool? ?? false,
    );
  }
}
