/// Spirit herbs, pills, relics, and alchemy recipe models.
library;

import 'realm.dart';

enum ItemKind {
  herb('Herb'),
  pill('Pill'),
  relic('Relic'),
  material('Material');

  const ItemKind(this.label);
  final String label;
}

enum PillGrade {
  impure('Impure', 0.72, 1.45),
  standard('Standard', 1.0, 1.0),
  fine('Fine', 1.32, 0.65),
  supreme('Supreme', 1.72, 0.25);

  const PillGrade(this.label, this.effectScale, this.toxicityScale);
  final String label;
  final double effectScale;
  final double toxicityScale;

  static PillGrade fromName(String? value) {
    return PillGrade.values.firstWhere(
      (g) => g.name == value,
      orElse: () => PillGrade.standard,
    );
  }
}

enum FlameMode {
  gentle('Gentle Flame', -0.14, 0.14, -0.10, 'Safer refining, higher purity, slightly slower potency.'),
  balanced('Balanced Flame', 0.0, 0.0, 0.0, 'Steady furnace control suited to most recipes.'),
  fierce('Fierce Flame', 0.18, -0.10, 0.16, 'Higher Supreme chance & bonus yield, but risks backlash.');

  const FlameMode(
    this.label,
    this.backlashDelta,
    this.successDelta,
    this.supremeBonus,
    this.description,
  );

  final String label;
  final double backlashDelta;
  final double successDelta;
  final double supremeBonus;
  final String description;
}

class ItemDefinition {
  const ItemDefinition({
    required this.id,
    required this.name,
    required this.kind,
    required this.tier,
    required this.element,
    required this.buyPrice,
    required this.sellPrice,
    required this.description,
    this.hpRestore = 0,
    this.qiRestore = 0,
    this.cultivationGain = 0,
    this.daoHeartGain = 0,
    this.toxicityDelta = 0,
    this.breakthroughBonus = 0,
    this.meridianRepair = false,
    this.combatUsable = false,
    this.attackBuff = 0,
    this.defenseBuff = 0,
    this.lifespanGain = 0,
  });

  final String id;
  final String name;
  final ItemKind kind;
  final int tier;
  final ElementType element;
  final int buyPrice;
  final int sellPrice;
  final String description;

  final int hpRestore;
  final int qiRestore;
  final int cultivationGain;
  final double daoHeartGain;
  final double toxicityDelta;
  final double breakthroughBonus;
  final bool meridianRepair;
  final bool combatUsable;
  final int attackBuff;
  final int defenseBuff;
  final int lifespanGain;
}

class AlchemyRecipe {
  const AlchemyRecipe({
    required this.id,
    required this.name,
    required this.resultItemId,
    required this.tier,
    required this.element,
    required this.ingredients,
    required this.qiCost,
    required this.baseSuccessRate,
    required this.baseBacklashRisk,
    required this.optimalFlame,
    required this.alchemyXp,
    required this.minRealmIndex,
    required this.description,
  });

  final String id;
  final String name;
  final String resultItemId;
  final int tier;
  final ElementType element;
  final Map<String, int> ingredients;
  final int qiCost;
  final double baseSuccessRate;
  final double baseBacklashRisk;
  final FlameMode optimalFlame;
  final int alchemyXp;
  final int minRealmIndex;
  final String description;
}

class InventoryItem {
  const InventoryItem({
    required this.itemId,
    required this.quantity,
    this.grade,
  });

  final String itemId;
  final int quantity;
  final PillGrade? grade;

  String get stackKey => grade == null ? itemId : '$itemId@${grade!.name}';

  InventoryItem copyWith({int? quantity}) => InventoryItem(
        itemId: itemId,
        quantity: quantity ?? this.quantity,
        grade: grade,
      );

  Map<String, dynamic> toJson() => {
        'itemId': itemId,
        'quantity': quantity,
        if (grade != null) 'grade': grade!.name,
      };

  factory InventoryItem.fromJson(Map<String, dynamic> json) {
    final gradeStr = json['grade'] as String?;
    return InventoryItem(
      itemId: json['itemId'] as String? ?? '',
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
      grade: gradeStr == null ? null : PillGrade.fromName(gradeStr),
    );
  }
}
