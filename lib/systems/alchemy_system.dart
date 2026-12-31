/// Spirit-herb refining and pill alchemy system.
library;

import 'dart:math' as math;

import '../data/herbs_and_pills_data.dart';
import '../models/game_state.dart';
import '../models/item.dart';
import '../models/log_entry.dart';
import 'cultivation_system.dart';
import 'inventory_utils.dart';

class AlchemyOdds {
  const AlchemyOdds({
    required this.successChance,
    required this.backlashRisk,
    required this.supremeChance,
    required this.fineChance,
    required this.hasOptimalFlame,
    required this.hasCatalystSynergy,
  });

  final double successChance;
  final double backlashRisk;
  final double supremeChance;
  final double fineChance;
  final bool hasOptimalFlame;
  final bool hasCatalystSynergy;

  int get successPercent => (successChance * 100).round();
  int get backlashPercent => (backlashRisk * 100).round();
  int get supremePercent => (supremeChance * 100).round();
}

class AlchemySystem {
  AlchemySystem._();

  static AlchemyOdds previewOdds(
    GameState state,
    AlchemyRecipe recipe, {
    required FlameMode flameMode,
    String? catalystHerbId,
  }) {
    final levelDiff = state.alchemyLevel - recipe.tier;
    final levelBonus = levelDiff * 0.08;
    final optimalBonus = flameMode == recipe.optimalFlame ? 0.11 : -0.03;

    var catalystBonus = 0.0;
    var hasSynergy = false;
    if (catalystHerbId != null) {
      final herb = HerbsAndPillsData.byId(catalystHerbId);
      if (herb != null && herb.kind == ItemKind.herb) {
        if (herb.element.generates(recipe.element) ||
            herb.element == recipe.element) {
          catalystBonus = 0.12;
          hasSynergy = true;
        } else {
          catalystBonus = 0.05;
        }
      }
    }

    final heartBonus = (state.daoHeart - 50) * 0.002;
    final success = (recipe.baseSuccessRate +
            levelBonus +
            flameMode.successDelta +
            optimalBonus +
            catalystBonus +
            heartBonus)
        .clamp(0.18, 0.98);

    final backlash = (recipe.baseBacklashRisk +
            flameMode.backlashDelta -
            (levelDiff * 0.03) -
            (hasSynergy ? 0.05 : 0.0))
        .clamp(0.02, 0.65);

    final supreme = (0.08 +
            (levelDiff * 0.06) +
            flameMode.supremeBonus +
            (hasSynergy ? 0.10 : 0.0) +
            (flameMode == recipe.optimalFlame ? 0.06 : 0.0))
        .clamp(0.02, 0.55);

    final fine = (0.28 + (levelDiff * 0.06) + (hasSynergy ? 0.08 : 0.0))
        .clamp(0.12, 0.55);

    return AlchemyOdds(
      successChance: success,
      backlashRisk: backlash,
      supremeChance: supreme,
      fineChance: fine,
      hasOptimalFlame: flameMode == recipe.optimalFlame,
      hasCatalystSynergy: hasSynergy,
    );
  }

  static GameState refinePill(
    GameState state,
    String recipeId,
    math.Random rng, {
    required FlameMode flameMode,
    String? catalystHerbId,
  }) {
    final recipe = HerbsAndPillsData.recipeById(recipeId);
    if (recipe == null || state.ending != GameEnding.none) return state;

    if (!state.hasIngredients(recipe.ingredients)) {
      return state.addLog(
        LogCategory.alchemy,
        'Missing Herbs',
        'You lack the required spirit herbs for ${recipe.name}.',
        severity: LogSeverity.warning,
      );
    }
    if (state.qi < recipe.qiCost) {
      return state.addLog(
        LogCategory.alchemy,
        'Insufficient Qi',
        'Refining ${recipe.name} demands ${recipe.qiCost} Qi to sustain the cauldron.',
        severity: LogSeverity.warning,
      );
    }

    var inv = state.inventory;
    for (final entry in recipe.ingredients.entries) {
      inv = InventoryUtils.removeItem(inv, entry.key, entry.value);
    }
    String? usedCatalyst;
    if (catalystHerbId != null && state.getItemQuantity(catalystHerbId) > 0) {
      inv = InventoryUtils.removeItem(inv, catalystHerbId, 1);
      usedCatalyst = catalystHerbId;
    }

    final odds = previewOdds(
      state,
      recipe,
      flameMode: flameMode,
      catalystHerbId: usedCatalyst,
    );

    var updated = CultivationSystem.advanceDays(
      state.copyWith(
        inventory: inv,
        qi: state.sandboxMode ? state.maxQi : state.qi - recipe.qiCost,
      ),
      2,
    );

    final roll = state.sandboxMode ? 0.0 : rng.nextDouble();
    if (state.sandboxMode || roll <= odds.successChance) {
      final gradeRoll = rng.nextDouble();
      final PillGrade grade;
      if (gradeRoll <= odds.supremeChance) {
        grade = PillGrade.supreme;
      } else if (gradeRoll <= odds.supremeChance + odds.fineChance) {
        grade = PillGrade.fine;
      } else if (gradeRoll <= 0.90) {
        grade = PillGrade.standard;
      } else {
        grade = PillGrade.impure;
      }

      final bonusYield = (flameMode == FlameMode.fierce && rng.nextDouble() < 0.28)
          ? 2
          : 1;
      final newInv = InventoryUtils.addItem(
        updated.inventory,
        recipe.resultItemId,
        bonusYield,
        grade: grade,
      );

      final xpGain = recipe.alchemyXp + (grade == PillGrade.supreme ? 12 : 0);
      updated = updated.copyWith(
        inventory: newInv,
        alchemyXp: updated.alchemyXp + xpGain,
        pillsRefined: updated.pillsRefined + bonusYield,
      );

      return updated.addLog(
        LogCategory.alchemy,
        'Refined $bonusYield× ${grade.label} ${recipe.name}',
        'Cauldron sang cleanly under ${flameMode.label}. +$xpGain Alchemy XP.',
        severity: grade == PillGrade.supreme
            ? LogSeverity.triumph
            : LogSeverity.positive,
      );
    }

    // Failure -> partial XP + backlash check
    final backlash = !state.sandboxMode && rng.nextDouble() <= odds.backlashRisk;
    final xpGain = (recipe.alchemyXp * 0.35).round();
    if (backlash) {
      final hpLoss = math.max(8, (updated.maxHp * 0.12).round());
      return updated
          .copyWith(
            alchemyXp: updated.alchemyXp + xpGain,
            hp: math.max(1, updated.hp - hpLoss),
            toxicity: updated.toxicity + 6,
          )
          .addLog(
            LogCategory.alchemy,
            'Cauldron Backlash!',
            'The ${recipe.name} batch exploded under ${flameMode.label}! Lost $hpLoss HP and absorbed +6 toxicity. (+$xpGain XP)',
            severity: LogSeverity.danger,
          );
    }

    return updated
        .copyWith(alchemyXp: updated.alchemyXp + xpGain)
        .addLog(
          LogCategory.alchemy,
          'Batch Turned to Ash',
          'The herbs failed to coalesce into ${recipe.name}, though the lesson yielded +$xpGain Alchemy XP.',
          severity: LogSeverity.warning,
        );
  }
}
