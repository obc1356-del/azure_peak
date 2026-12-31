/// Eight extraordinary meridians model for qi circulation and breakthrough synergy.
library;

import 'realm.dart';

enum MeridianCondition {
  sealed('Sealed'),
  blocked('Blocked'),
  open('Open'),
  harmonized('Harmonized'),
  cracked('Cracked');

  const MeridianCondition(this.label);
  final String label;

  static MeridianCondition fromName(String? value) {
    return MeridianCondition.values.firstWhere(
      (c) => c.name == value,
      orElse: () => MeridianCondition.sealed,
    );
  }
}

class MeridianDefinition {
  const MeridianDefinition({
    required this.id,
    required this.name,
    required this.title,
    required this.element,
    required this.pairId,
    required this.nx,
    required this.ny,
    required this.unblockCostQi,
    required this.unblockCostStones,
    required this.minRealmIndex,
    required this.attackBonus,
    required this.defenseBonus,
    required this.maxHpBonus,
    required this.maxQiBonus,
    required this.qiRegenBonus,
    required this.speedBonus,
    required this.breakthroughBonus,
    required this.description,
  });

  final String id;
  final String name;
  final String title;
  final ElementType element;
  final String pairId;

  /// Normalized schematic coordinates (0..1) inside the meridian body diagram.
  final double nx;
  final double ny;

  final int unblockCostQi;
  final int unblockCostStones;
  final int minRealmIndex;

  final int attackBonus;
  final int defenseBonus;
  final int maxHpBonus;
  final int maxQiBonus;
  final double qiRegenBonus;
  final int speedBonus;
  final double breakthroughBonus;
  final String description;
}

class MeridianState {
  const MeridianState({
    required this.id,
    required this.condition,
    required this.purity,
    required this.flowLevel,
  });

  final String id;
  final MeridianCondition condition;

  /// 0..100 clarity of the channel; low purity increases strain & deviation risk.
  final double purity;

  /// 0..5 refinement level of qi circulation through this vessel.
  final int flowLevel;

  bool get isUsable =>
      condition == MeridianCondition.open ||
      condition == MeridianCondition.harmonized;

  double get statScale {
    final purityFactor = 0.5 + (purity / 100.0) * 0.5;
    final levelFactor = 1.0 + flowLevel * 0.18;
    return switch (condition) {
      MeridianCondition.sealed => 0.0,
      MeridianCondition.blocked => 0.1,
      MeridianCondition.cracked => 0.25,
      MeridianCondition.open => purityFactor * levelFactor,
      MeridianCondition.harmonized => purityFactor * levelFactor * 1.25,
    };
  }

  MeridianState copyWith({
    MeridianCondition? condition,
    double? purity,
    int? flowLevel,
  }) {
    return MeridianState(
      id: id,
      condition: condition ?? this.condition,
      purity: (purity ?? this.purity).clamp(0.0, 100.0),
      flowLevel: (flowLevel ?? this.flowLevel).clamp(0, 5),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'condition': condition.name,
        'purity': purity,
        'flowLevel': flowLevel,
      };

  factory MeridianState.fromJson(Map<String, dynamic> json) {
    return MeridianState(
      id: json['id'] as String? ?? '',
      condition: MeridianCondition.fromName(json['condition'] as String?),
      purity: (json['purity'] as num?)?.toDouble() ?? 50.0,
      flowLevel: (json['flowLevel'] as num?)?.toInt() ?? 0,
    );
  }
}
