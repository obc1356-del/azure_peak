/// Meridian unblocking, qi circulation, harmonization, and repair system.
library;

import 'dart:math' as math;

import '../data/meridians_data.dart';
import '../models/game_state.dart';
import '../models/log_entry.dart';
import '../models/meridian.dart';
import 'cultivation_system.dart';

class MeridianSystem {
  MeridianSystem._();

  static GameState unblockMeridian(
    GameState state,
    String meridianId,
    math.Random rng,
  ) {
    final def = MeridiansData.byId(meridianId);
    if (def == null) return state;
    final cur = state.meridianById(meridianId);

    if (cur.isUsable) {
      return state;
    }
    if (state.realmIndex < def.minRealmIndex) {
      return state.addLog(
        LogCategory.meridian,
        'Realm Too Low',
        'Opening ${def.name} Vessel requires a higher cultivation realm.',
        severity: LogSeverity.warning,
      );
    }
    if (state.qi < def.unblockCostQi || state.spiritStones < def.unblockCostStones) {
      return state.addLog(
        LogCategory.meridian,
        'Insufficient Resources',
        'Need ${def.unblockCostQi} Qi and ${def.unblockCostStones} Spirit Stones to open ${def.name}.',
        severity: LogSeverity.warning,
      );
    }

    final chance = (0.72 + (state.daoHeart - 50) * 0.004 - state.toxicity * 0.003)
        .clamp(0.40, 0.96);
    final success = rng.nextDouble() <= chance;

    var updated = CultivationSystem.advanceDays(
      state.copyWith(
        qi: state.qi - def.unblockCostQi,
        spiritStones: state.spiritStones - def.unblockCostStones,
      ),
      3,
    );

    final list = List<MeridianState>.from(updated.meridians);
    final idx = list.indexWhere((m) => m.id == meridianId);
    if (idx < 0) return state;

    if (success) {
      list[idx] = cur.copyWith(
        condition: MeridianCondition.open,
        purity: math.max(58, cur.purity + 18),
      );
      updated = updated.copyWith(
        meridians: list,
        daoHeart: updated.daoHeart + 3,
      );
      return updated.addLog(
        LogCategory.meridian,
        '${def.name} Vessel Opened',
        'Qi surged cleanly through the ${def.title}! Stats and breakthrough odds rose.',
        severity: LogSeverity.triumph,
      );
    }

    final hpLoss = math.max(6, (updated.maxHp * 0.09).round());
    list[idx] = cur.copyWith(
      condition: MeridianCondition.blocked,
      purity: math.max(25, cur.purity - 5),
    );
    updated = updated.copyWith(
      meridians: list,
      hp: math.max(1, updated.hp - hpLoss),
    );
    return updated.addLog(
      LogCategory.meridian,
      'Meridian Resistance',
      '${def.name} Vessel resisted opening. Lost $hpLoss HP; try again after stabilizing purity or Dao Heart.',
      severity: LogSeverity.warning,
    );
  }

  /// Circulates qi to raise a meridian's flow level (0..5) and purify slight residue.
  static GameState circulateQi(
    GameState state,
    String meridianId,
    math.Random rng,
  ) {
    final def = MeridiansData.byId(meridianId);
    if (def == null) return state;
    final cur = state.meridianById(meridianId);
    if (!cur.isUsable) return state;

    final qiCost = 18 + cur.flowLevel * 12;
    if (state.qi < qiCost) {
      return state.addLog(
        LogCategory.meridian,
        'Low Qi',
        'Need $qiCost Qi to circulate through ${def.name}.',
        severity: LogSeverity.warning,
      );
    }

    final list = List<MeridianState>.from(state.meridians);
    final idx = list.indexWhere((m) => m.id == meridianId);
    if (idx < 0) return state;

    // Low purity raises mild strain risk
    final strainRisk = cur.purity < 45 ? 0.25 : (cur.purity < 65 ? 0.08 : 0.02);
    final strained = rng.nextDouble() < strainRisk;

    var updated = CultivationSystem.advanceDays(
      state.copyWith(qi: state.qi - qiCost),
      2,
    );

    if (strained) {
      list[idx] = cur.copyWith(purity: cur.purity - 6);
      final dmg = math.max(5, (updated.maxHp * 0.07).round());
      return updated
          .copyWith(meridians: list, hp: math.max(1, updated.hp - dmg))
          .addLog(
            LogCategory.meridian,
            'Channel Strain',
            'Turbulent qi chafed ${def.name} (-$dmg HP, -6 purity). Purify it before forcing higher flow.',
            severity: LogSeverity.warning,
          );
    }

    final nextLevel = math.min(5, cur.flowLevel + 1);
    final gainedLevel = nextLevel > cur.flowLevel;
    final nextPurity = math.min(100.0, cur.purity + 9.0);
    var nextCondition = cur.condition;

    // Check harmonic pairing!
    final pair = updated.meridianById(def.pairId);
    var pairHarmonyMsg = '';
    if (pair.isUsable && nextPurity >= 80 && pair.purity >= 80) {
      nextCondition = MeridianCondition.harmonized;
      final pairIdx = list.indexWhere((m) => m.id == def.pairId);
      if (pairIdx >= 0 && list[pairIdx].condition != MeridianCondition.harmonized) {
        list[pairIdx] = list[pairIdx].copyWith(
          condition: MeridianCondition.harmonized,
        );
        pairHarmonyMsg = ' Resonance achieved with ${def.pairId.toUpperCase()} (+25% vessel power)!';
      }
    }

    list[idx] = cur.copyWith(
      flowLevel: nextLevel,
      purity: nextPurity,
      condition: nextCondition,
    );

    return updated
        .copyWith(
          meridians: list,
          cultivationQi: updated.cultivationQi + 12 + nextLevel * 4,
        )
        .addLog(
          LogCategory.meridian,
          gainedLevel ? 'Refined ${def.name} (Lv.$nextLevel)' : 'Purified ${def.name}',
          'Channel clarity rose to ${nextPurity.round()}%.$pairHarmonyMsg',
          severity: pairHarmonyMsg.isNotEmpty
              ? LogSeverity.triumph
              : LogSeverity.positive,
        );
  }

  /// Gently purges meridian impurity and global toxicity.
  static GameState cleanseMeridians(GameState state) {
    const stoneCost = 20;
    if (state.spiritStones < stoneCost && state.qi < 20) {
      return state.addLog(
        LogCategory.meridian,
        'Need Qi or Spirit Stones',
        'Purging requires 20 Qi or 20 Spirit Stones for incense.',
        severity: LogSeverity.warning,
      );
    }
    final useStones = state.spiritStones >= stoneCost;
    final list = state.meridians.map((m) {
      if (!m.isUsable && m.condition != MeridianCondition.cracked) return m;
      return m.copyWith(purity: math.min(100, m.purity + 14));
    }).toList();

    return CultivationSystem.advanceDays(
      state.copyWith(
        spiritStones: useStones ? state.spiritStones - stoneCost : state.spiritStones,
        qi: useStones ? state.qi : state.qi - 20,
        toxicity: state.toxicity - 16,
        daoHeart: state.daoHeart + 3,
        meridians: list,
      ),
      3,
      resting: true,
    ).addLog(
      LogCategory.meridian,
      'Meridian Purge',
      'Flushed -16 toxicity and lifted clarity (+14%) across open channels.',
      severity: LogSeverity.positive,
    );
  }
}
