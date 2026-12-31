/// World exploration, foraging, random encounters, market, and technique learning.
library;

import 'dart:math' as math;

import '../data/herbs_and_pills_data.dart';
import '../data/locations_and_enemies_data.dart';
import '../data/techniques_data.dart';
import '../models/game_state.dart';
import '../models/item.dart';
import '../models/log_entry.dart';
import 'combat_system.dart';
import 'cultivation_system.dart';
import 'inventory_utils.dart';

class WorldSystem {
  WorldSystem._();

  static GameState travelTo(GameState state, String locationId) {
    final loc = LocationsAndEnemiesData.locationById(locationId);
    if (state.realmIndex < loc.minRealmIndex) {
      return state.addLog(
        LogCategory.world,
        'Region Sealed',
        '${loc.name} is too perilous until you reach a higher realm.',
        severity: LogSeverity.warning,
      );
    }
    if (state.currentLocationId == locationId) return state;

    return CultivationSystem.advanceDays(
      state.copyWith(currentLocationId: locationId, clearEncounter: true),
      3,
    ).addLog(
      LogCategory.world,
      'Arrived at ${loc.name}',
      '${loc.subtitle} (Ambient Qi ×${loc.ambientQiMultiplier.toStringAsFixed(2)}).',
      severity: LogSeverity.info,
    );
  }

  static GameState forageHerbs(GameState state, math.Random rng) {
    if (state.activeCombat != null || state.ending != GameEnding.none) {
      return state;
    }
    final loc = LocationsAndEnemiesData.locationById(state.currentLocationId);
    var inv = state.inventory;
    final found = <String, int>{};

    for (final entry in loc.herbPool.entries) {
      if (rng.nextDouble() <= entry.value) {
        final qty = rng.nextDouble() < 0.25 ? 2 : 1;
        inv = InventoryUtils.addItem(inv, entry.key, qty);
        found[entry.key] = (found[entry.key] ?? 0) + qty;
      }
    }

    if (found.isEmpty) {
      inv = InventoryUtils.addItem(inv, loc.herbPool.keys.first, 1);
      found[loc.herbPool.keys.first] = 1;
    }

    final totalCount = found.values.fold<int>(0, (a, b) => a + b);
    final label = found.entries.map((e) {
      final def = HerbsAndPillsData.byId(e.key);
      return '${e.value}× ${def?.name ?? e.key}';
    }).join(', ');

    var next = CultivationSystem.advanceDays(
      state.copyWith(
        inventory: inv,
        herbsForaged: state.herbsForaged + totalCount,
        cultivationQi: state.cultivationQi + loc.tier * 6,
      ),
      loc.forageDays,
    ).addLog(
      LogCategory.loot,
      'Foraged in ${loc.name}',
      'Gathered $label.',
      severity: LogSeverity.positive,
    );

    // Occasional ambush while foraging
    if (rng.nextDouble() < 0.16) {
      final foeId = loc.enemyIds[rng.nextInt(loc.enemyIds.length)];
      next = CombatSystem.startEncounter(next, foeId, loc.id, rng);
    }
    return next;
  }

  static GameState seekBattle(
    GameState state,
    math.Random rng, {
    bool boss = false,
  }) {
    if (state.activeCombat != null || state.ending != GameEnding.none) {
      return state;
    }
    final loc = LocationsAndEnemiesData.locationById(state.currentLocationId);
    final enemyId =
        boss ? loc.bossId : loc.enemyIds[rng.nextInt(loc.enemyIds.length)];
    return CombatSystem.startEncounter(state, enemyId, loc.id, rng);
  }

  static GameState wander(GameState state, math.Random rng) {
    if (state.activeCombat != null || state.ending != GameEnding.none) {
      return state;
    }
    final loc = LocationsAndEnemiesData.locationById(state.currentLocationId);
    final roll = rng.nextDouble();
    if (roll < 0.25) {
      final foeId = loc.enemyIds[rng.nextInt(loc.enemyIds.length)];
      return CombatSystem.startEncounter(state, foeId, loc.id, rng);
    }
    final template = LocationsAndEnemiesData.encounterTemplates[
        rng.nextInt(LocationsAndEnemiesData.encounterTemplates.length)];
    return CultivationSystem.advanceDays(
      state.copyWith(activeEncounter: template),
      3,
    ).addLog(
      LogCategory.world,
      template.title,
      template.body,
      severity: LogSeverity.info,
    );
  }

  static GameState resolveEncounterChoice(
    GameState state,
    String choiceId,
    math.Random rng,
  ) {
    final enc = state.activeEncounter;
    if (enc == null) return state;

    final choice = enc.choices.firstWhere(
      (c) => c.id == choiceId,
      orElse: () => enc.choices.first,
    );
    if (state.spiritStones < choice.costStones) {
      return state.addLog(
        LogCategory.world,
        'Not Enough Spirit Stones',
        'Need ${choice.costStones} Spirit Stones for that choice.',
        severity: LogSeverity.warning,
      );
    }
    if (state.qi < choice.costQi) {
      return state.addLog(
        LogCategory.world,
        'Insufficient Qi',
        'Need ${choice.costQi} Qi for that choice.',
        severity: LogSeverity.warning,
      );
    }

    var next = state.copyWith(
      spiritStones: state.spiritStones - choice.costStones,
      qi: state.qi - choice.costQi,
      clearEncounter: true,
    );
    final loc = LocationsAndEnemiesData.locationById(next.currentLocationId);

    switch ('${enc.id}:$choiceId') {
      case 'wandering_daoist:listen':
        final gain = (32 * next.realmStage.qiGainMultiplier).round();
        return next
            .copyWith(
              daoHeart: next.daoHeart + 8,
              cultivationQi: next.cultivationQi + gain,
            )
            .addLog(
              LogCategory.world,
              'Flute of Clear Mist',
              'The melody untangled restless thoughts: +8 Dao Heart, +$gain cultivation Qi.',
              severity: LogSeverity.triumph,
            );
      case 'wandering_daoist:trade':
        final herb = loc.herbPool.keys.elementAt(rng.nextInt(loc.herbPool.length));
        return next
            .copyWith(
              inventory: InventoryUtils.addItem(next.inventory, herb, 2),
              alchemyXp: next.alchemyXp + 18,
            )
            .addLog(
              LogCategory.loot,
              'Daoist Trade',
              'Received 2× ${HerbsAndPillsData.byId(herb)?.name ?? herb} and +18 Alchemy XP.',
              severity: LogSeverity.positive,
            );
      case 'spirit_spring:bathe':
        if (rng.nextDouble() < 0.78) {
          final ms = next.meridians
              .map((m) => m.isUsable ? m.copyWith(purity: m.purity + 10) : m)
              .toList();
          return next.copyWith(toxicity: next.toxicity - 22, meridians: ms).addLog(
                LogCategory.meridian,
                'Spring Purification',
                'Warm teal waters cleared -22 toxicity and boosted open meridian purity (+10%).',
                severity: LogSeverity.triumph,
              );
        }
        return next.copyWith(hp: math.max(1, next.hp - (next.maxHp * 0.12).round())).addLog(
              LogCategory.meridian,
              'Cold Backlash',
              'The spring qi bit deep into your bones, costing HP—though it still washed -8 toxicity.',
              severity: LogSeverity.warning,
            ).copyWith(toxicity: next.toxicity - 8);
      case 'spirit_spring:bottle':
        return next
            .copyWith(
              inventory: InventoryUtils.addItem(next.inventory, 'azure_moss', 2),
              hp: next.hp + (next.maxHp * 0.25).round(),
            )
            .addLog(
              LogCategory.loot,
              'Spring Harvest',
              'Bottled 2× Azure Spring Moss and eased fatigue (+25% HP).',
              severity: LogSeverity.positive,
            );
      case 'sealed_stele:comprehend':
        if (rng.nextDouble() < 0.72) {
          final gain = (75 * next.realmStage.qiGainMultiplier).round();
          return next
              .copyWith(cultivationQi: next.cultivationQi + gain, daoHeart: next.daoHeart + 4)
              .addLog(
                LogCategory.cultivation,
                'Sword Marks Awakened',
                'You traced a forgotten breath through the stone: +$gain cultivation Qi!',
                severity: LogSeverity.triumph,
              );
        }
        return next
            .copyWith(daoHeart: next.daoHeart - 7, hp: math.max(1, next.hp - (next.maxHp * 0.14).round()))
            .addLog(
              LogCategory.world,
              'Sharp Intent Recoil',
              'The ancient blade intent rattled your Dao Heart (-7) and drew blood.',
              severity: LogSeverity.danger,
            );
      case 'sealed_stele:record':
        final gain = (28 * next.realmStage.qiGainMultiplier).round();
        return next.copyWith(cultivationQi: next.cultivationQi + gain, daoHeart: next.daoHeart + 3).addLog(
              LogCategory.cultivation,
              'Stele Transcribed',
              'Careful study yielded +$gain cultivation Qi and +3 Dao Heart.',
              severity: LogSeverity.positive,
            );
      case 'injured_beast:heal':
        final pillId = loc.tier >= 3 ? 'calm_heart_pill' : 'cleansing_elixir';
        return next
            .copyWith(
              daoHeart: next.daoHeart + 9,
              inventory: InventoryUtils.addItem(next.inventory, pillId, 1, grade: PillGrade.fine),
            )
            .addLog(
              LogCategory.loot,
              'Spirit Fox Gift',
              'The fox nudged a Fine ${HerbsAndPillsData.byId(pillId)?.name ?? pillId} toward you before vanishing into mist.',
              severity: LogSeverity.triumph,
            );
      case 'injured_beast:take_herb':
        final herb = loc.tier >= 2 ? 'silver_ginseng' : 'crimson_petal';
        return next
            .copyWith(
              daoHeart: next.daoHeart - 6,
              inventory: InventoryUtils.addItem(next.inventory, herb, 2),
            )
            .addLog(
              LogCategory.world,
              'Bitter Spoils',
              'Took 2× ${HerbsAndPillsData.byId(herb)?.name ?? herb}, weighing slightly on your Dao Heart (-6).',
              severity: LogSeverity.warning,
            );
      case 'traveling_merchant:buy_bundle':
        if (rng.nextDouble() < 0.62) {
          final pill = loc.tier >= 3 ? 'golden_core_pill' : 'breakthrough_pill_t1';
          return next
              .copyWith(
                inventory: InventoryUtils.addItem(next.inventory, pill, 1, grade: PillGrade.fine),
              )
              .addLog(
                LogCategory.loot,
                'Treasure in Dust!',
                'Inside the waxed gourd lay a Fine ${HerbsAndPillsData.byId(pill)?.name ?? pill}!',
                severity: LogSeverity.triumph,
              );
        }
        return next
            .copyWith(
              inventory: InventoryUtils.addItem(next.inventory, 'dew_grass', 3),
            )
            .addLog(
              LogCategory.world,
              'Shrewd Peddler',
              'The vial held only 3× Morning Dew Grass. The merchant is already long gone.',
              severity: LogSeverity.warning,
            );
      default:
        return next.copyWith(qi: next.qi + (next.maxQi * 0.15).round()).addLog(
              LogCategory.world,
              'Journey Resumed',
              'You moved on calmly, restoring a breath of Qi.',
            );
    }
  }

  static GameState buyItem(GameState state, String itemId) {
    final def = HerbsAndPillsData.byId(itemId);
    if (def == null) return state;
    if (state.spiritStones < def.buyPrice) {
      return state.addLog(
        LogCategory.world,
        'Insufficient Spirit Stones',
        '${def.name} costs ${def.buyPrice} Spirit Stones.',
        severity: LogSeverity.warning,
      );
    }
    final inv = InventoryUtils.addItem(
      state.inventory,
      def.id,
      1,
      grade: def.kind == ItemKind.pill ? PillGrade.standard : null,
    );
    return state
        .copyWith(
          spiritStones: state.spiritStones - def.buyPrice,
          inventory: inv,
        )
        .addLog(
          LogCategory.loot,
          'Purchased ${def.name}',
          'Spent ${def.buyPrice} Spirit Stones.',
          severity: LogSeverity.info,
        );
  }

  static GameState sellItem(GameState state, String itemId, {PillGrade? grade}) {
    final def = HerbsAndPillsData.byId(itemId);
    if (def == null || state.getItemQuantity(itemId, grade: grade) <= 0) {
      return state;
    }
    final mult = grade == null ? 1.0 : grade.effectScale;
    final price = math.max(1, (def.sellPrice * mult).round());
    final inv = InventoryUtils.removeItem(state.inventory, itemId, 1, grade: grade);
    return state
        .copyWith(spiritStones: state.spiritStones + price, inventory: inv)
        .addLog(
          LogCategory.loot,
          'Sold ${def.name}',
          'Received +$price Spirit Stones.',
          severity: LogSeverity.info,
        );
  }

  static GameState learnTechnique(GameState state, String techniqueId) {
    final tech = TechniquesData.byId(techniqueId);
    if (tech == null || state.learnedTechniqueIds.contains(tech.id)) {
      return state;
    }
    if (state.realmIndex < tech.minRealmIndex) {
      return state.addLog(
        LogCategory.world,
        'Manual Sealed',
        'Comprehending ${tech.name} requires a higher realm.',
        severity: LogSeverity.warning,
      );
    }
    if (state.spiritStones < tech.price) {
      return state.addLog(
        LogCategory.world,
        'Insufficient Spirit Stones',
        '${tech.name} manual costs ${tech.price} Spirit Stones.',
        severity: LogSeverity.warning,
      );
    }

    final learned = [...state.learnedTechniqueIds, tech.id];
    final equipped = List<String>.from(state.equippedTechniqueIds);
    if (equipped.length < 4) equipped.add(tech.id);

    return state
        .copyWith(
          spiritStones: state.spiritStones - tech.price,
          learnedTechniqueIds: learned,
          equippedTechniqueIds: equipped,
        )
        .addLog(
          LogCategory.cultivation,
          'Learned ${tech.name}',
          'Acquired the ${tech.element.label} manual (${tech.price} Spirit Stones).',
          severity: LogSeverity.triumph,
        );
  }

  static GameState toggleEquipTechnique(GameState state, String techniqueId) {
    if (!state.learnedTechniqueIds.contains(techniqueId)) return state;
    final equipped = List<String>.from(state.equippedTechniqueIds);
    if (equipped.contains(techniqueId)) {
      if (equipped.length <= 1) return state;
      equipped.remove(techniqueId);
    } else {
      if (equipped.length >= 4) equipped.removeAt(0);
      equipped.add(techniqueId);
    }
    return state.copyWith(equippedTechniqueIds: equipped);
  }
}
