/// Optional Sandbox / Cheat Menu actions kept strictly isolated from core balance.
library;

import '../data/herbs_and_pills_data.dart';
import '../data/meridians_data.dart';
import '../data/realms_data.dart';
import '../data/techniques_data.dart';
import '../models/game_state.dart';
import '../models/item.dart';
import '../models/log_entry.dart';
import '../models/meridian.dart';
import 'inventory_utils.dart';

class SandboxSystem {
  SandboxSystem._();

  static GameState toggleSandboxMode(GameState state) {
    final next = !state.sandboxMode;
    return state
        .copyWith(
          sandboxMode: next,
          qi: next ? state.maxQi : state.qi,
        )
        .addLog(
          LogCategory.system,
          next ? 'Sandbox Mode Enabled' : 'Sandbox Mode Disabled',
          next
              ? 'Breakthrough & alchemy backlash disabled; Qi auto-replenishes after actions.'
              : 'Standard cultivation risks restored.',
          severity: next ? LogSeverity.warning : LogSeverity.info,
        );
  }

  static GameState addSpiritStones(GameState state, int amount) {
    return state
        .copyWith(spiritStones: state.spiritStones + amount)
        .addLog(
          LogCategory.system,
          'Sandbox: +$amount Spirit Stones',
          'Granted spirit stones to your spatial pouch.',
          severity: LogSeverity.positive,
        );
  }

  static GameState restoreVitals(GameState state) {
    return state
        .copyWith(hp: state.maxHp, qi: state.maxQi)
        .addLog(
          LogCategory.system,
          'Sandbox: Vitals Restored',
          'HP and Qi replenished to 100%.',
          severity: LogSeverity.positive,
        );
  }

  static GameState fillCultivationQi(GameState state) {
    final target = state.realmStage.qiRequired;
    return state
        .copyWith(cultivationQi: target)
        .addLog(
          LogCategory.system,
          'Sandbox: Cultivation Qi Filled',
          'Reservoir set to $target / $target — ready for breakthrough.',
          severity: LogSeverity.positive,
        );
  }

  static GameState purgeDebuffs(GameState state) {
    return state
        .copyWith(
          toxicity: 0,
          injuryTurns: 0,
          daoHeart: 100,
        )
        .addLog(
          LogCategory.system,
          'Sandbox: Body & Heart Cleansed',
          'Toxicity 0%, Injury cleared, Dao Heart set to 100%.',
          severity: LogSeverity.positive,
        );
  }

  static GameState instantBreakthrough(GameState state) {
    final targetIndex = (state.realmIndex + 1).clamp(0, RealmsData.all.length - 1);
    if (targetIndex == state.realmIndex) {
      return state.addLog(
        LogCategory.system,
        'Sandbox: Already at Peak',
        'You are already at the final realm stage.',
        severity: LogSeverity.info,
      );
    }
    return setRealmStage(state, targetIndex);
  }

  static GameState setRealmStage(GameState state, int realmIndex) {
    final clamped = realmIndex.clamp(0, RealmsData.all.length - 1);
    var updated = state.copyWith(
      realmIndex: clamped,
      cultivationQi: 0,
      injuryTurns: 0,
      ending: GameEnding.none,
    );
    updated = updated.copyWith(hp: updated.maxHp, qi: updated.maxQi);
    return updated.addLog(
      LogCategory.system,
      'Sandbox: Realm Set',
      'Realm shifted to ${updated.realmStage.displayName}.',
      severity: LogSeverity.triumph,
    );
  }

  static GameState harmonizeAllMeridians(GameState state) {
    final harmonized = MeridiansData.all
        .map(
          (m) => MeridianState(
            id: m.id,
            condition: MeridianCondition.harmonized,
            purity: 100.0,
            flowLevel: 5,
          ),
        )
        .toList();
    var updated = state.copyWith(meridians: harmonized);
    updated = updated.copyWith(hp: updated.maxHp, qi: updated.maxQi);
    return updated.addLog(
      LogCategory.system,
      'Sandbox: All Meridians Harmonized',
      'All 8 Extraordinary Vessels opened at 100% purity, Lv. 5 flow.',
      severity: LogSeverity.triumph,
    );
  }

  static GameState grantAllItems(GameState state, {int amount = 5}) {
    var inv = state.inventory;
    for (final item in HerbsAndPillsData.items) {
      inv = InventoryUtils.addItem(
        inv,
        item.id,
        amount,
        grade: item.kind == ItemKind.pill ? PillGrade.fine : null,
      );
    }
    return state
        .copyWith(inventory: inv)
        .addLog(
          LogCategory.system,
          'Sandbox: Treasury Granted',
          'Added +$amount of every spirit herb and Fine pill.',
          severity: LogSeverity.positive,
        );
  }

  static GameState unlockAllTechniques(GameState state) {
    final allIds = TechniquesData.all.map((t) => t.id).toList();
    return state
        .copyWith(learnedTechniqueIds: allIds)
        .addLog(
          LogCategory.system,
          'Sandbox: All Manuals Unlocked',
          'Learned all ${allIds.length} combat techniques. Equip up to 4 in Profile.',
          severity: LogSeverity.positive,
        );
  }

  static GameState winCurrentBattle(GameState state) {
    final combat = state.activeCombat;
    if (combat == null) return state;
    final bosses = List<String>.from(state.defeatedBossIds);
    if (combat.isBoss && !bosses.contains(combat.enemyId)) {
      bosses.add(combat.enemyId);
    }
    return state
        .copyWith(
          spiritStones: state.spiritStones + (combat.isBoss ? 120 : 40),
          cultivationQi: state.cultivationQi + (combat.isBoss ? 180 : 60),
          battlesWon: state.battlesWon + 1,
          defeatedBossIds: bosses,
          clearCombat: true,
        )
        .addLog(
          LogCategory.system,
          'Sandbox: Battle Won',
          'Defeated ${combat.enemyName} instantly.',
          severity: LogSeverity.triumph,
        );
  }
}
