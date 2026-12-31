/// Techniques and combat status effect models.
library;

import 'realm.dart';

enum StatusEffectKind {
  burn('Burn', true),
  bleed('Bleed', true),
  vulnerable('Vulnerable', true),
  qiBlock('Qi Block', true),
  shield('Jade Ward', false),
  regen('Rejuvenate', false),
  might('Qi Surge', false);

  const StatusEffectKind(this.label, this.isDebuff);
  final String label;
  final bool isDebuff;

  static StatusEffectKind fromName(String? value) {
    return StatusEffectKind.values.firstWhere(
      (s) => s.name == value,
      orElse: () => StatusEffectKind.burn,
    );
  }
}

class StatusEffect {
  const StatusEffect({
    required this.kind,
    required this.turns,
    required this.magnitude,
  });

  final StatusEffectKind kind;
  final int turns;
  final int magnitude;

  StatusEffect tick() => StatusEffect(
        kind: kind,
        turns: turns - 1,
        magnitude: magnitude,
      );

  Map<String, dynamic> toJson() => {
        'kind': kind.name,
        'turns': turns,
        'magnitude': magnitude,
      };

  factory StatusEffect.fromJson(Map<String, dynamic> json) => StatusEffect(
        kind: StatusEffectKind.fromName(json['kind'] as String?),
        turns: (json['turns'] as num?)?.toInt() ?? 1,
        magnitude: (json['magnitude'] as num?)?.toInt() ?? 0,
      );
}

class TechniqueDefinition {
  const TechniqueDefinition({
    required this.id,
    required this.name,
    required this.element,
    required this.qiCost,
    required this.cooldownTurns,
    required this.powerRatio,
    required this.description,
    this.shieldRatio = 0,
    this.healRatio = 0,
    this.inflictStatus,
    this.inflictTurns = 0,
    this.inflictMagnitude = 0,
    this.selfStatus,
    this.selfTurns = 0,
    this.selfMagnitude = 0,
    this.price = 0,
    this.minRealmIndex = 0,
    this.armorPierce = 0,
    this.breaksCharge = false,
  });

  final String id;
  final String name;
  final ElementType element;
  final int qiCost;
  final int cooldownTurns;
  final double powerRatio;
  final String description;
  final double shieldRatio;
  final double healRatio;
  final StatusEffectKind? inflictStatus;
  final int inflictTurns;
  final int inflictMagnitude;
  final StatusEffectKind? selfStatus;
  final int selfTurns;
  final int selfMagnitude;
  final int price;
  final int minRealmIndex;
  final double armorPierce;
  final bool breaksCharge;
}
