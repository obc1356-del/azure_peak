/// Core elemental affinities and cultivation realm models.
library;

enum ElementType {
  neutral('Void', '无'),
  wood('Wood', '木'),
  fire('Fire', '火'),
  earth('Earth', '土'),
  metal('Metal', '金'),
  water('Water', '水');

  const ElementType(this.label, this.glyph);

  final String label;
  final String glyph;

  /// Five-elements overcoming cycle (Wu Xing):
  /// Wood > Earth > Water > Fire > Metal > Wood.
  bool overcomes(ElementType other) {
    return switch (this) {
      ElementType.wood => other == ElementType.earth,
      ElementType.earth => other == ElementType.water,
      ElementType.water => other == ElementType.fire,
      ElementType.fire => other == ElementType.metal,
      ElementType.metal => other == ElementType.wood,
      ElementType.neutral => false,
    };
  }

  /// Returns damage multiplier against [target].
  double damageMultiplierAgainst(ElementType target) {
    if (overcomes(target)) return 1.30;
    if (target.overcomes(this)) return 0.78;
    return 1.0;
  }

  /// Five-elements generating cycle (supports alchemy synergy).
  bool generates(ElementType other) {
    return switch (this) {
      ElementType.wood => other == ElementType.fire,
      ElementType.fire => other == ElementType.earth,
      ElementType.earth => other == ElementType.metal,
      ElementType.metal => other == ElementType.water,
      ElementType.water => other == ElementType.wood,
      ElementType.neutral => false,
    };
  }

  static ElementType fromName(String? value) {
    return ElementType.values.firstWhere(
      (e) => e.name == value,
      orElse: () => ElementType.neutral,
    );
  }
}

enum MajorRealm {
  qiCondensation('Qi Condensation', '炼气', 120),
  foundationEstablishment('Foundation Est.', '筑基', 220),
  coreFormation('Core Formation', '金丹', 420),
  nascentSoul('Nascent Soul', '元婴', 800),
  spiritSevering('Spirit Severing', '化神', 1500),
  tribulationTranscendence('Transcendence', '渡劫', 3000);

  const MajorRealm(this.title, this.glyph, this.lifespanBonusYears);

  final String title;
  final String glyph;
  final int lifespanBonusYears;

  static MajorRealm fromName(String? value) {
    return MajorRealm.values.firstWhere(
      (r) => r.name == value,
      orElse: () => MajorRealm.qiCondensation,
    );
  }
}

enum MinorStage {
  early('Early'),
  mid('Mid'),
  late('Late'),
  peak('Peak');

  const MinorStage(this.label);
  final String label;
}

class RealmStage {
  const RealmStage({
    required this.index,
    required this.major,
    required this.minor,
    required this.qiRequired,
    required this.baseBreakthroughChance,
    required this.isMajorBreakthrough,
    required this.tribulationWaves,
    required this.baseHp,
    required this.baseQi,
    required this.baseAttack,
    required this.baseDefense,
    required this.baseSpeed,
    required this.qiGainMultiplier,
    required this.lifespanYears,
    required this.recommendedMinPower,
  });

  final int index;
  final MajorRealm major;
  final MinorStage minor;
  final int qiRequired;
  final double baseBreakthroughChance;
  final bool isMajorBreakthrough;
  final int tribulationWaves;
  final int baseHp;
  final int baseQi;
  final int baseAttack;
  final int baseDefense;
  final int baseSpeed;
  final double qiGainMultiplier;
  final int lifespanYears;
  final int recommendedMinPower;

  String get displayName => '${major.title} (${minor.label})';
  String get shortName => '${major.glyph} · ${minor.label}';
}
