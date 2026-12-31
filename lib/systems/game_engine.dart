/// Unified game engine facade coordinating all xianxia gameplay modules.
library;

import 'dart:math' as math;

import '../data/meridians_data.dart';
import '../models/combat.dart';
import '../models/game_state.dart';
import '../models/item.dart';
import '../models/log_entry.dart';
import 'alchemy_system.dart';
import 'combat_system.dart';
import 'cultivation_system.dart';
import 'meridian_system.dart';
import 'sandbox_system.dart';
import 'world_system.dart';

class GameEngine {
  GameEngine({math.Random? rng}) : _rng = rng ?? math.Random();

  final math.Random _rng;

  GameState newGame({
    required String name,
    required OriginBackground origin,
    int? seed,
  }) {
    final cleanName = name.trim().isEmpty ? 'Lin Feng' : name.trim();
    final initialSeed = seed ?? DateTime.now().millisecondsSinceEpoch & 0x7fffffff;

    final startingInventory = switch (origin) {
      OriginBackground.herbGatherer => const [
          InventoryItem(itemId: 'dew_grass', quantity: 5),
          InventoryItem(itemId: 'azure_moss', quantity: 4),
          InventoryItem(itemId: 'crimson_petal', quantity: 3),
          InventoryItem(itemId: 'silver_ginseng', quantity: 1),
          InventoryItem(
            itemId: 'qi_gathering_pill',
            quantity: 2,
            grade: PillGrade.standard,
          ),
        ],
      OriginBackground.swordDisciple => const [
          InventoryItem(itemId: 'dew_grass', quantity: 3),
          InventoryItem(itemId: 'crimson_petal', quantity: 2),
          InventoryItem(itemId: 'azure_moss', quantity: 2),
          InventoryItem(
            itemId: 'vitality_salve',
            quantity: 2,
            grade: PillGrade.standard,
          ),
        ],
      OriginBackground.fallenNoble => const [
          InventoryItem(itemId: 'dew_grass', quantity: 3),
          InventoryItem(itemId: 'azure_moss', quantity: 2),
          InventoryItem(itemId: 'silver_ginseng', quantity: 2),
          InventoryItem(
            itemId: 'breakthrough_pill_t1',
            quantity: 1,
            grade: PillGrade.standard,
          ),
          InventoryItem(
            itemId: 'cleansing_elixir',
            quantity: 1,
            grade: PillGrade.standard,
          ),
        ],
    };

    final learned = origin == OriginBackground.swordDisciple
        ? const ['azure_palm', 'jade_barrier', 'iron_sword_cut']
        : const ['azure_palm', 'jade_barrier'];

    var state = GameState(
      schemaVersion: GameState.currentSchemaVersion,
      name: cleanName,
      origin: origin,
      affinity: origin.affinity,
      day: 0,
      startAgeYears: 16,
      lifespanBonusYears: 0,
      realmIndex: 0,
      cultivationQi: 18,
      hp: 138,
      qi: 85,
      daoHeart: origin == OriginBackground.fallenNoble ? 78 : 68,
      toxicity: 0,
      injuryTurns: 0,
      spiritStones: origin == OriginBackground.fallenNoble ? 110 : 55,
      alchemyXp: origin == OriginBackground.herbGatherer ? 20 : 0,
      currentLocationId: 'bamboo_foothills',
      meridians: MeridiansData.initialStates(),
      inventory: startingInventory,
      learnedTechniqueIds: learned,
      equippedTechniqueIds: learned,
      tempAttackBuff: 0,
      tempDefenseBuff: 0,
      buffDaysRemaining: 0,
      battlesWon: 0,
      breakthroughsAttempted: 0,
      breakthroughsSucceeded: 0,
      pillsRefined: 0,
      herbsForaged: 0,
      defeatedBossIds: const [],
      activeCombat: null,
      activeEncounter: null,
      logs: const [],
      nextLogId: 1,
      ending: GameEnding.none,
      rngSeed: initialSeed,
      lastSavedIso: '',
    );

    // Sync HP/Qi to exact derived maximums
    state = state.copyWith(hp: state.maxHp, qi: state.maxQi);

    state = state.addLog(
      LogCategory.system,
      'Path Begins at Azure Peak',
      '$cleanName (${origin.title}, ${origin.affinity.label} affinity) enters Qi Condensation. Gather qi, refine herbs, harmonize meridians, and endure heavenly tribulations.',
      severity: LogSeverity.triumph,
    );
    return state;
  }

  GameState meditate(GameState state, int days) =>
      CultivationSystem.meditate(state, days, _rng);

  BreakthroughResult attemptBreakthrough(
    GameState state, {
    String? pillId,
    PillGrade? pillGrade,
  }) =>
      CultivationSystem.attemptBreakthrough(
        state,
        _rng,
        pillId: pillId,
        pillGrade: pillGrade,
      );

  GameState consumePill(
    GameState state,
    String itemId, {
    PillGrade? preferredGrade,
  }) =>
      CultivationSystem.consumePill(state, itemId, preferredGrade: preferredGrade);

  GameState unblockMeridian(GameState state, String meridianId) =>
      MeridianSystem.unblockMeridian(state, meridianId, _rng);

  GameState circulateMeridian(GameState state, String meridianId) =>
      MeridianSystem.circulateQi(state, meridianId, _rng);

  GameState cleanseMeridians(GameState state) =>
      MeridianSystem.cleanseMeridians(state);

  GameState refinePill(
    GameState state,
    String recipeId, {
    required FlameMode flameMode,
    String? catalystHerbId,
  }) =>
      AlchemySystem.refinePill(
        state,
        recipeId,
        _rng,
        flameMode: flameMode,
        catalystHerbId: catalystHerbId,
      );

  GameState travelTo(GameState state, String locationId) =>
      WorldSystem.travelTo(state, locationId);

  GameState forageHerbs(GameState state) =>
      WorldSystem.forageHerbs(state, _rng);

  GameState seekBattle(GameState state, {bool boss = false}) =>
      WorldSystem.seekBattle(state, _rng, boss: boss);

  GameState wander(GameState state) => WorldSystem.wander(state, _rng);

  GameState resolveEncounterChoice(GameState state, String choiceId) =>
      WorldSystem.resolveEncounterChoice(state, choiceId, _rng);

  GameState buyItem(GameState state, String itemId) =>
      WorldSystem.buyItem(state, itemId);

  GameState sellItem(GameState state, String itemId, {PillGrade? grade}) =>
      WorldSystem.sellItem(state, itemId, grade: grade);

  GameState learnTechnique(GameState state, String techniqueId) =>
      WorldSystem.learnTechnique(state, techniqueId);

  GameState toggleEquipTechnique(GameState state, String techniqueId) =>
      WorldSystem.toggleEquipTechnique(state, techniqueId);

  GameState setCombatStance(GameState state, CombatStance stance) =>
      CombatSystem.setStance(state, stance);

  GameState basicStrike(GameState state) =>
      CombatSystem.basicStrike(state, _rng);

  GameState useTechnique(GameState state, String techniqueId) =>
      CombatSystem.useTechnique(state, techniqueId, _rng);

  GameState defendAndBreathe(GameState state) =>
      CombatSystem.defendAndBreathe(state, _rng);

  GameState useCombatPill(
    GameState state,
    String itemId, {
    PillGrade? preferredGrade,
  }) =>
      CombatSystem.useCombatPill(
        state,
        itemId,
        _rng,
        preferredGrade: preferredGrade,
      );

  GameState attemptFlee(GameState state) =>
      CombatSystem.attemptFlee(state, _rng);

  // ---- Optional Sandbox / Cheat Menu ----

  GameState toggleSandboxMode(GameState state) =>
      SandboxSystem.toggleSandboxMode(state);

  GameState sandboxAddStones(GameState state, int amount) =>
      SandboxSystem.addSpiritStones(state, amount);

  GameState sandboxRestoreVitals(GameState state) =>
      SandboxSystem.restoreVitals(state);

  GameState sandboxFillCultivation(GameState state) =>
      SandboxSystem.fillCultivationQi(state);

  GameState sandboxPurgeDebuffs(GameState state) =>
      SandboxSystem.purgeDebuffs(state);

  GameState sandboxInstantBreakthrough(GameState state) =>
      SandboxSystem.instantBreakthrough(state);

  GameState sandboxSetRealmStage(GameState state, int realmIndex) =>
      SandboxSystem.setRealmStage(state, realmIndex);

  GameState sandboxHarmonizeMeridians(GameState state) =>
      SandboxSystem.harmonizeAllMeridians(state);

  GameState sandboxGrantAllItems(GameState state, {int amount = 5}) =>
      SandboxSystem.grantAllItems(state, amount: amount);

  GameState sandboxUnlockAllTechniques(GameState state) =>
      SandboxSystem.unlockAllTechniques(state);

  GameState sandboxWinBattle(GameState state) =>
      SandboxSystem.winCurrentBattle(state);
}
