import 'dart:io';
import 'dart:math';

import 'package:azure_peak/data/herbs_and_pills_data.dart';
import 'package:azure_peak/models/combat.dart';
import 'package:azure_peak/models/game_state.dart';
import 'package:azure_peak/models/item.dart';
import 'package:azure_peak/models/meridian.dart';
import 'package:azure_peak/models/realm.dart';
import 'package:azure_peak/services/storage_service.dart';
import 'package:azure_peak/systems/alchemy_system.dart';
import 'package:azure_peak/systems/cultivation_system.dart';
import 'package:azure_peak/systems/game_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('GameEngine & CultivationSystem', () {
    test('new game initializes valid stats, meridians, and welcome log', () {
      final engine = GameEngine(rng: Random(7));
      final state = engine.newGame(
        name: 'Mei Lin',
        origin: OriginBackground.herbGatherer,
      );

      expect(state.name, 'Mei Lin');
      expect(state.realmIndex, 0);
      expect(state.hp, state.maxHp);
      expect(state.qi, state.maxQi);
      expect(state.meridians.length, 8);
      expect(state.openMeridianCount, 1);
      expect(state.logs.length, 1);
      expect(state.alchemyLevel, 1);
    });

    test('meditation gathers cultivation qi and advances calendar days', () {
      final engine = GameEngine(rng: Random(12));
      var state = engine.newGame(
        name: 'Han',
        origin: OriginBackground.swordDisciple,
      );
      final beforeQi = state.cultivationQi;
      state = engine.meditate(state, 7);

      expect(state.day, 7);
      expect(state.cultivationQi, greaterThan(beforeQi));
      expect(state.logs.first.title, contains('Meditation'));
    });

    test('breakthrough odds respond to toxicity, dao heart, and pills', () {
      final engine = GameEngine(rng: Random(3));
      final base = engine
          .newGame(name: 'Test', origin: OriginBackground.fallenNoble)
          .copyWith(cultivationQi: 100);

      final cleanOdds = CultivationSystem.calculateBreakthroughOdds(base);
      final pillOdds = CultivationSystem.calculateBreakthroughOdds(
        base,
        pillId: 'breakthrough_pill_t1',
        pillGrade: PillGrade.fine,
      );
      final toxicOdds = CultivationSystem.calculateBreakthroughOdds(
        base.copyWith(toxicity: 80, injuryTurns: 10),
      );

      expect(pillOdds.finalChance, greaterThan(cleanOdds.finalChance));
      expect(toxicOdds.finalChance, lessThan(cleanOdds.finalChance));
    });

    test('major breakthrough success advances realm and resets injury', () {
      final engine = GameEngine(rng: _FixedRandom(0.01));
      final ready = engine
          .newGame(name: 'Azure', origin: OriginBackground.fallenNoble)
          .copyWith(realmIndex: 3, cultivationQi: 400, injuryTurns: 5);

      final result = engine.attemptBreakthrough(ready);
      expect(result.success, isTrue);
      expect(result.state.realmIndex, 4);
      expect(result.state.injuryTurns, 0);
      expect(result.state.breakthroughsSucceeded, 1);
      expect(result.state.maxLifespanYears, greaterThan(ready.maxLifespanYears));
    });

    test('failed major breakthrough applies backlash penalty', () {
      final engine = GameEngine(rng: _FixedRandom(0.99));
      final ready = engine
          .newGame(name: 'Risky', origin: OriginBackground.swordDisciple)
          .copyWith(realmIndex: 3, cultivationQi: 400);

      final result = engine.attemptBreakthrough(ready);
      expect(result.success, isFalse);
      expect(result.state.realmIndex, 3);
      expect(result.state.injuryTurns, greaterThan(0));
      expect(result.state.cultivationQi, lessThan(ready.cultivationQi));
    });
  });

  group('Meridians & Alchemy', () {
    test('unblocking and circulating meridians boosts stats and purity', () {
      final engine = GameEngine(rng: _FixedRandom(0.35));
      var state = engine
          .newGame(name: 'Daoist', origin: OriginBackground.fallenNoble)
          .copyWith(spiritStones: 200);
      final initialMaxHp = state.maxHp;

      state = engine.unblockMeridian(state, 'du');
      expect(state.meridianById('du').isUsable, isTrue);
      expect(state.maxHp, greaterThan(initialMaxHp));

      state = engine.circulateMeridian(state, 'ren');
      state = engine.circulateMeridian(state, 'du');
      expect(state.meridianById('du').flowLevel, greaterThanOrEqualTo(1));
      expect(state.meridianById('du').purity, greaterThan(60));
    });

    test('alchemy preview rewards matching element catalyst and refines pill', () {
      final engine = GameEngine(rng: _FixedRandom(0.05));
      var state = engine.newGame(
        name: 'Alchemist',
        origin: OriginBackground.herbGatherer,
      );
      final recipe = HerbsAndPillsData.recipeById('recipe_qi_gathering')!;
      final fndRecipe = HerbsAndPillsData.recipeById('recipe_foundation')!;
      final noCat = AlchemySystem.previewOdds(
        state,
        fndRecipe,
        flameMode: FlameMode.balanced,
      );
      final withSynergy = AlchemySystem.previewOdds(
        state,
        fndRecipe,
        flameMode: FlameMode.balanced,
        catalystHerbId: 'iron_bark', // Earth generates Metal
      );
      expect(withSynergy.hasCatalystSynergy, isTrue);
      expect(withSynergy.successChance, greaterThan(noCat.successChance));

      final beforePills = state.pillsRefined;
      state = engine.refinePill(
        state,
        recipe.id,
        flameMode: FlameMode.balanced,
        catalystHerbId: 'azure_moss',
      );
      expect(state.pillsRefined, greaterThan(beforePills));
      expect(state.alchemyXp, greaterThan(20));
    });

    test('meridian mending pill repairs cracked vessels', () {
      final engine = GameEngine(rng: Random(1));
      var state = engine.newGame(
        name: 'Mender',
        origin: OriginBackground.fallenNoble,
      );
      final cracked = state.meridians
          .map((m) => m.id == 'ren'
              ? m.copyWith(condition: MeridianCondition.cracked, purity: 25)
              : m)
          .toList();
      state = state.copyWith(
        meridians: cracked,
        inventory: [
          ...state.inventory,
          const InventoryItem(
            itemId: 'meridian_mending_pill',
            quantity: 1,
            grade: PillGrade.standard,
          ),
        ],
      );

      state = engine.consumePill(state, 'meridian_mending_pill');
      expect(state.meridianById('ren').condition, MeridianCondition.open);
    });
  });

  group('Combat & Storage', () {
    test('Wu Xing cycle follows Wood > Earth > Water > Fire > Metal > Wood', () {
      expect(ElementType.wood.overcomes(ElementType.earth), isTrue);
      expect(ElementType.earth.overcomes(ElementType.water), isTrue);
      expect(ElementType.water.overcomes(ElementType.fire), isTrue);
      expect(ElementType.fire.overcomes(ElementType.metal), isTrue);
      expect(ElementType.metal.overcomes(ElementType.wood), isTrue);
      expect(ElementType.wood.overcomes(ElementType.fire), isFalse);
    });

    test('tactical combat loop resolves stances, techniques, and victory loot', () {
      final engine = GameEngine(rng: _FixedRandom(0.2));
      var state = engine.newGame(
        name: 'Fighter',
        origin: OriginBackground.swordDisciple,
      );

      state = engine.seekBattle(state);
      expect(state.activeCombat, isNotNull);

      state = engine.setCombatStance(state, CombatStance.aggressive);
      expect(state.activeCombat!.stance, CombatStance.aggressive);

      // Run turns until battle finishes
      var guard = 0;
      while (state.activeCombat != null && guard < 30) {
        if (guard.isEven) {
          state = engine.useTechnique(state, 'iron_sword_cut');
        } else {
          state = engine.basicStrike(state);
        }
        guard++;
      }

      expect(state.activeCombat, isNull);
      expect(state.battlesWon, 1);
      expect(state.spiritStones, greaterThan(55));
    });

    test('save/load round-trip preserves full GameState atomically', () async {
      final tmpDir = await Directory.systemTemp.createTemp('azure_peak_test_');
      addTearDown(() async {
        if (await tmpDir.exists()) await tmpDir.delete(recursive: true);
      });

      final storage = StorageService(overrideDirectoryPath: tmpDir.path);
      final engine = GameEngine(rng: Random(99));
      var original = engine.newGame(
        name: 'Yun Shan',
        origin: OriginBackground.fallenNoble,
      );
      original = engine.meditate(original, 10);
      original = engine.forageHerbs(original);

      await storage.saveSlot('slot_1', original);
      final summaries = await storage.listSlots();
      final slot1 = summaries.firstWhere((s) => s.slotId == 'slot_1');
      expect(slot1.exists, isTrue);
      expect(slot1.name, 'Yun Shan');

      final loaded = await storage.loadSlot('slot_1');
      expect(loaded, isNotNull);
      expect(loaded!.name, 'Yun Shan');
      expect(loaded.day, original.day);
      expect(loaded.cultivationQi, original.cultivationQi);
      expect(loaded.spiritStones, original.spiritStones);
      expect(loaded.logs.length, original.logs.length);
      expect(loaded.inventory.length, original.inventory.length);
      expect(loaded.sandboxMode, isFalse);
    });
  });

  group('Sandbox / Cheat Menu', () {
    test('toggleSandboxMode prevents breakthrough and alchemy backlash', () {
      final engine = GameEngine(rng: _FixedRandom(0.99));
      var state = engine
          .newGame(name: 'Tester', origin: OriginBackground.herbGatherer)
          .copyWith(realmIndex: 3, cultivationQi: 400);

      state = engine.toggleSandboxMode(state);
      expect(state.sandboxMode, isTrue);

      final bt = engine.attemptBreakthrough(state);
      expect(bt.success, isTrue);
      expect(bt.state.realmIndex, 4);

      final beforePills = bt.state.pillsRefined;
      final afterAlch = engine.refinePill(
        bt.state,
        'recipe_qi_gathering',
        flameMode: FlameMode.fierce,
      );
      expect(afterAlch.pillsRefined, greaterThan(beforePills));
      expect(afterAlch.qi, afterAlch.maxQi);
    });

    test('sandbox actions grant stones, harmonize meridians, unlock techniques, and win battles', () {
      final engine = GameEngine(rng: Random(7));
      var state = engine.newGame(
        name: 'Sovereign',
        origin: OriginBackground.swordDisciple,
      );
      final initialStones = state.spiritStones;

      state = engine.sandboxAddStones(state, 500);
      expect(state.spiritStones, initialStones + 500);

      state = engine.sandboxHarmonizeMeridians(state);
      expect(state.harmonizedMeridianCount, 8);

      state = engine.sandboxUnlockAllTechniques(state);
      expect(state.learnedTechniqueIds.length, 10);

      state = engine.sandboxInstantBreakthrough(state);
      expect(state.realmIndex, 1);

      state = engine.seekBattle(state);
      expect(state.activeCombat, isNotNull);
      state = engine.sandboxWinBattle(state);
      expect(state.activeCombat, isNull);
      expect(state.battlesWon, 1);
    });
  });
}

class _FixedRandom implements Random {
  _FixedRandom(this.value);
  final double value;

  @override
  bool nextBool() => value < 0.5;

  @override
  double nextDouble() => value;

  @override
  int nextInt(int max) => 0;
}
