/// Tactical combat, enemy, region, and narrative encounter models.
library;

import 'realm.dart';
import 'technique.dart';

enum CombatStance {
  balanced('Balanced', 1.0, 1.0, 1.0, 'Steady offense and defense.'),
  aggressive('Fierce', 1.24, 0.84, 0.90, '+24% Attack, -16% Defense.'),
  guarded('Iron Guard', 0.80, 1.32, 1.15, '+32% Defense, +15% Qi recovery.'),
  focus('Spirit Flow', 0.95, 0.92, 1.45, '+45% Qi recovery & skill efficiency.');

  const CombatStance(
    this.label,
    this.attackMult,
    this.defenseMult,
    this.qiRecoveryMult,
    this.description,
  );

  final String label;
  final double attackMult;
  final double defenseMult;
  final double qiRecoveryMult;
  final String description;

  static CombatStance fromName(String? value) {
    return CombatStance.values.firstWhere(
      (s) => s.name == value,
      orElse: () => CombatStance.balanced,
    );
  }
}

enum EnemyIntentKind {
  strike('Strike'),
  heavyStrike('Heavy Strike'),
  charge('Gathering Qi'),
  ward('Guard'),
  afflict('Hex'),
  drain('Qi Siphon');

  const EnemyIntentKind(this.label);
  final String label;

  static EnemyIntentKind fromName(String? value) {
    return EnemyIntentKind.values.firstWhere(
      (i) => i.name == value,
      orElse: () => EnemyIntentKind.strike,
    );
  }
}

class EnemyIntent {
  const EnemyIntent({
    required this.kind,
    required this.estimatedDamage,
    required this.label,
    this.inflictStatus,
  });

  final EnemyIntentKind kind;
  final int estimatedDamage;
  final String label;
  final StatusEffectKind? inflictStatus;

  Map<String, dynamic> toJson() => {
        'kind': kind.name,
        'estimatedDamage': estimatedDamage,
        'label': label,
        if (inflictStatus != null) 'inflictStatus': inflictStatus!.name,
      };

  factory EnemyIntent.fromJson(Map<String, dynamic> json) => EnemyIntent(
        kind: EnemyIntentKind.fromName(json['kind'] as String?),
        estimatedDamage: (json['estimatedDamage'] as num?)?.toInt() ?? 0,
        label: json['label'] as String? ?? 'Strike',
        inflictStatus: json['inflictStatus'] == null
            ? null
            : StatusEffectKind.fromName(json['inflictStatus'] as String?),
      );
}

class EnemyDefinition {
  const EnemyDefinition({
    required this.id,
    required this.name,
    required this.title,
    required this.element,
    required this.tier,
    required this.realmLabel,
    required this.maxHp,
    required this.attack,
    required this.defense,
    required this.speed,
    required this.stoneReward,
    required this.cultivationReward,
    required this.lootTable,
    this.isBoss = false,
    this.signatureStatus,
  });

  final String id;
  final String name;
  final String title;
  final ElementType element;
  final int tier;
  final String realmLabel;
  final int maxHp;
  final int attack;
  final int defense;
  final int speed;
  final int stoneReward;
  final int cultivationReward;
  final Map<String, double> lootTable;
  final bool isBoss;
  final StatusEffectKind? signatureStatus;
}

class LocationDefinition {
  const LocationDefinition({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.tier,
    required this.minRealmIndex,
    required this.ambientQiMultiplier,
    required this.forageDays,
    required this.herbPool,
    required this.enemyIds,
    required this.bossId,
    required this.description,
  });

  final String id;
  final String name;
  final String subtitle;
  final int tier;
  final int minRealmIndex;
  final double ambientQiMultiplier;
  final int forageDays;
  final Map<String, double> herbPool;
  final List<String> enemyIds;
  final String bossId;
  final String description;
}

class EncounterChoice {
  const EncounterChoice({
    required this.id,
    required this.label,
    required this.detail,
    this.costStones = 0,
    this.costQi = 0,
    this.riskLabel,
  });

  final String id;
  final String label;
  final String detail;
  final int costStones;
  final int costQi;
  final String? riskLabel;

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'detail': detail,
        'costStones': costStones,
        'costQi': costQi,
        if (riskLabel != null) 'riskLabel': riskLabel,
      };

  factory EncounterChoice.fromJson(Map<String, dynamic> json) => EncounterChoice(
        id: json['id'] as String? ?? '',
        label: json['label'] as String? ?? '',
        detail: json['detail'] as String? ?? '',
        costStones: (json['costStones'] as num?)?.toInt() ?? 0,
        costQi: (json['costQi'] as num?)?.toInt() ?? 0,
        riskLabel: json['riskLabel'] as String?,
      );
}

class ActiveEncounter {
  const ActiveEncounter({
    required this.id,
    required this.title,
    required this.body,
    required this.locationId,
    required this.choices,
  });

  final String id;
  final String title;
  final String body;
  final String locationId;
  final List<EncounterChoice> choices;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'body': body,
        'locationId': locationId,
        'choices': choices.map((c) => c.toJson()).toList(),
      };

  factory ActiveEncounter.fromJson(Map<String, dynamic> json) => ActiveEncounter(
        id: json['id'] as String? ?? '',
        title: json['title'] as String? ?? '',
        body: json['body'] as String? ?? '',
        locationId: json['locationId'] as String? ?? 'bamboo_foothills',
        choices: (json['choices'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(EncounterChoice.fromJson)
            .toList(),
      );
}

class CombatState {
  const CombatState({
    required this.enemyId,
    required this.enemyName,
    required this.enemyTitle,
    required this.enemyElement,
    required this.enemyHp,
    required this.enemyMaxHp,
    required this.enemyAttack,
    required this.enemyDefense,
    required this.enemySpeed,
    required this.enemyShield,
    required this.enemyStatuses,
    required this.enemyIntent,
    required this.enemyCharged,
    required this.playerShield,
    required this.playerStatuses,
    required this.cooldowns,
    required this.stance,
    required this.turn,
    required this.locationId,
    required this.isBoss,
    this.isTribulation = false,
    this.tribulationWave = 0,
    this.recentActionBanner = '',
  });

  final String enemyId;
  final String enemyName;
  final String enemyTitle;
  final ElementType enemyElement;
  final int enemyHp;
  final int enemyMaxHp;
  final int enemyAttack;
  final int enemyDefense;
  final int enemySpeed;
  final int enemyShield;
  final List<StatusEffect> enemyStatuses;
  final EnemyIntent enemyIntent;
  final bool enemyCharged;

  final int playerShield;
  final List<StatusEffect> playerStatuses;
  final Map<String, int> cooldowns;
  final CombatStance stance;
  final int turn;
  final String locationId;
  final bool isBoss;
  final bool isTribulation;
  final int tribulationWave;
  final String recentActionBanner;

  CombatState copyWith({
    int? enemyHp,
    int? enemyShield,
    List<StatusEffect>? enemyStatuses,
    EnemyIntent? enemyIntent,
    bool? enemyCharged,
    int? playerShield,
    List<StatusEffect>? playerStatuses,
    Map<String, int>? cooldowns,
    CombatStance? stance,
    int? turn,
    String? recentActionBanner,
  }) {
    return CombatState(
      enemyId: enemyId,
      enemyName: enemyName,
      enemyTitle: enemyTitle,
      enemyElement: enemyElement,
      enemyHp: (enemyHp ?? this.enemyHp).clamp(0, enemyMaxHp),
      enemyMaxHp: enemyMaxHp,
      enemyAttack: enemyAttack,
      enemyDefense: enemyDefense,
      enemySpeed: enemySpeed,
      enemyShield: (enemyShield ?? this.enemyShield).clamp(0, 99999),
      enemyStatuses: enemyStatuses ?? this.enemyStatuses,
      enemyIntent: enemyIntent ?? this.enemyIntent,
      enemyCharged: enemyCharged ?? this.enemyCharged,
      playerShield: (playerShield ?? this.playerShield).clamp(0, 99999),
      playerStatuses: playerStatuses ?? this.playerStatuses,
      cooldowns: cooldowns ?? this.cooldowns,
      stance: stance ?? this.stance,
      turn: turn ?? this.turn,
      locationId: locationId,
      isBoss: isBoss,
      isTribulation: isTribulation,
      tribulationWave: tribulationWave,
      recentActionBanner: recentActionBanner ?? this.recentActionBanner,
    );
  }

  Map<String, dynamic> toJson() => {
        'enemyId': enemyId,
        'enemyName': enemyName,
        'enemyTitle': enemyTitle,
        'enemyElement': enemyElement.name,
        'enemyHp': enemyHp,
        'enemyMaxHp': enemyMaxHp,
        'enemyAttack': enemyAttack,
        'enemyDefense': enemyDefense,
        'enemySpeed': enemySpeed,
        'enemyShield': enemyShield,
        'enemyStatuses': enemyStatuses.map((e) => e.toJson()).toList(),
        'enemyIntent': enemyIntent.toJson(),
        'enemyCharged': enemyCharged,
        'playerShield': playerShield,
        'playerStatuses': playerStatuses.map((e) => e.toJson()).toList(),
        'cooldowns': cooldowns,
        'stance': stance.name,
        'turn': turn,
        'locationId': locationId,
        'isBoss': isBoss,
        'isTribulation': isTribulation,
        'tribulationWave': tribulationWave,
        'recentActionBanner': recentActionBanner,
      };

  factory CombatState.fromJson(Map<String, dynamic> json) {
    final rawCooldowns = json['cooldowns'] as Map<String, dynamic>? ?? const {};
    return CombatState(
      enemyId: json['enemyId'] as String? ?? '',
      enemyName: json['enemyName'] as String? ?? 'Foe',
      enemyTitle: json['enemyTitle'] as String? ?? '',
      enemyElement: ElementType.fromName(json['enemyElement'] as String?),
      enemyHp: (json['enemyHp'] as num?)?.toInt() ?? 1,
      enemyMaxHp: (json['enemyMaxHp'] as num?)?.toInt() ?? 1,
      enemyAttack: (json['enemyAttack'] as num?)?.toInt() ?? 10,
      enemyDefense: (json['enemyDefense'] as num?)?.toInt() ?? 4,
      enemySpeed: (json['enemySpeed'] as num?)?.toInt() ?? 8,
      enemyShield: (json['enemyShield'] as num?)?.toInt() ?? 0,
      enemyStatuses: (json['enemyStatuses'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(StatusEffect.fromJson)
          .toList(),
      enemyIntent: json['enemyIntent'] is Map<String, dynamic>
          ? EnemyIntent.fromJson(json['enemyIntent'] as Map<String, dynamic>)
          : const EnemyIntent(
              kind: EnemyIntentKind.strike,
              estimatedDamage: 10,
              label: 'Strike',
            ),
      enemyCharged: json['enemyCharged'] as bool? ?? false,
      playerShield: (json['playerShield'] as num?)?.toInt() ?? 0,
      playerStatuses: (json['playerStatuses'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(StatusEffect.fromJson)
          .toList(),
      cooldowns: rawCooldowns.map((k, v) => MapEntry(k, (v as num).toInt())),
      stance: CombatStance.fromName(json['stance'] as String?),
      turn: (json['turn'] as num?)?.toInt() ?? 1,
      locationId: json['locationId'] as String? ?? 'bamboo_foothills',
      isBoss: json['isBoss'] as bool? ?? false,
      isTribulation: json['isTribulation'] as bool? ?? false,
      tribulationWave: (json['tribulationWave'] as num?)?.toInt() ?? 0,
      recentActionBanner: json['recentActionBanner'] as String? ?? '',
    );
  }
}
