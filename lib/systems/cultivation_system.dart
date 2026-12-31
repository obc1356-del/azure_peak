/// Cultivation, time progression, qi deviation, and breakthrough risk system.
library;

import 'dart:math' as math;

import '../data/herbs_and_pills_data.dart';
import '../data/locations_and_enemies_data.dart';
import '../data/realms_data.dart';
import '../models/game_state.dart';
import '../models/item.dart';
import '../models/log_entry.dart';
import '../models/meridian.dart';
import '../models/realm.dart';
import 'inventory_utils.dart';

class BreakthroughBreakdown {
  const BreakthroughBreakdown({
    required this.baseChance,
    required this.meridianBonus,
    required this.daoHeartDelta,
    required this.pillBonus,
    required this.toxicityPenalty,
    required this.injuryPenalty,
    required this.crackedPenalty,
    required this.finalChance,
    required this.isMajor,
    required this.tribulationWaves,
  });

  final double baseChance;
  final double meridianBonus;
  final double daoHeartDelta;
  final double pillBonus;
  final double toxicityPenalty;
  final double injuryPenalty;
  final double crackedPenalty;
  final double finalChance;
  final bool isMajor;
  final int tribulationWaves;

  int get finalPercent => (finalChance * 100).round();
}

class BreakthroughResult {
  const BreakthroughResult({
    required this.state,
    required this.success,
    required this.roll,
    required this.chance,
    required this.title,
    required this.summary,
    required this.newRealmLabel,
  });

  final GameState state;
  final bool success;
  final double roll;
  final double chance;
  final String title;
  final String summary;
  final String? newRealmLabel;
}

class CultivationSystem {
  CultivationSystem._();

  /// Advances calendar time by [days], updating lifespan, natural decay, and injury timers.
  static GameState advanceDays(GameState state, int days, {bool resting = false}) {
    if (days <= 0) return state;
    final nextDay = state.day + days;
    final toxDecay = (resting ? 1.45 : 0.65) * days;
    final nextBuffDays = math.max(0, state.buffDaysRemaining - days);
    final nextInjury = math.max(0, state.injuryTurns - days);
    final heartRecover = resting ? 0.55 * days : 0.0;

    var updated = state.copyWith(
      day: nextDay,
      toxicity: state.toxicity - toxDecay,
      daoHeart: state.daoHeart + heartRecover,
      injuryTurns: nextInjury,
      buffDaysRemaining: nextBuffDays,
      tempAttackBuff: nextBuffDays == 0 ? 0 : state.tempAttackBuff,
      tempDefenseBuff: nextBuffDays == 0 ? 0 : state.tempDefenseBuff,
    );

    if (updated.ageYears >= updated.maxLifespanYears &&
        updated.ending == GameEnding.none) {
      updated = updated
          .copyWith(ending: GameEnding.lifespanExhausted)
          .addLog(
            LogCategory.cultivation,
            'Lifespan Exhausted',
            '${updated.name} reached the end of ${updated.maxLifespanYears} mortal years at ${updated.realmStage.displayName}.',
            severity: LogSeverity.danger,
          );
    }
    return updated;
  }

  /// Meditates at the current region to gather cultivation Qi, restore HP/Qi, and stabilize Dao Heart.
  static GameState meditate(GameState state, int days, math.Random rng) {
    if (state.ending != GameEnding.none || state.activeCombat != null) {
      return state;
    }
    final loc = LocationsAndEnemiesData.locationById(state.currentLocationId);
    final stage = state.realmStage;
    final meridianMult = 1.0 + state.meridianQiRegenBonus;
    final toxicityMult = (1.0 - (state.toxicity / 180.0)).clamp(0.45, 1.0);
    final heartMult = 0.82 + (state.daoHeart / 100.0) * 0.34;
    final injuryMult = state.injuryTurns > 0 ? 0.78 : 1.0;

    final rawGainPerDay = 9.0 *
        stage.qiGainMultiplier *
        loc.ambientQiMultiplier *
        meridianMult *
        toxicityMult *
        heartMult *
        injuryMult;

    final jitter = 0.90 + rng.nextDouble() * 0.22;
    final totalCultivation = math.max(4, (rawGainPerDay * days * jitter).round());
    final hpGain = (state.maxHp * 0.10 * days).round();
    final qiGain = (state.maxQi * 0.16 * days * meridianMult).round();

    var next = advanceDays(
      state.copyWith(
        cultivationQi: state.cultivationQi + totalCultivation,
        hp: state.hp + hpGain,
        qi: state.qi + qiGain,
        daoHeart: state.daoHeart + (days >= 7 ? 2.5 : 0.8),
      ),
      days,
      resting: true,
    );

    next = next.addLog(
      LogCategory.cultivation,
      'Secluded Meditation ($days d)',
      'Absorbed +$totalCultivation cultivation Qi in ${loc.name}. HP/Qi steadied and toxicity eased.',
      severity: LogSeverity.positive,
    );

    // Slight qi deviation chance only if meditating long with very high toxicity (>68)
    if (days >= 7 && next.toxicity >= 68 && rng.nextDouble() < 0.28) {
      final hpLoss = math.max(8, (next.maxHp * 0.14).round());
      final heartLoss = 8.0;
      next = next
          .copyWith(
            hp: math.max(1, next.hp - hpLoss),
            daoHeart: next.daoHeart - heartLoss,
          )
          .addLog(
            LogCategory.cultivation,
            'Minor Qi Deviation',
            'Impure pill residue surged through your dantian! Lost $hpLoss HP and 8 Dao Heart. Purge toxicity before deeper seclusion.',
            severity: LogSeverity.warning,
          );
    }

    return next;
  }

  /// Calculates transparent breakthrough success odds with every contributing modifier.
  static BreakthroughBreakdown calculateBreakthroughOdds(
    GameState state, {
    String? pillId,
    PillGrade? pillGrade,
  }) {
    final stage = state.realmStage;
    final base = stage.baseBreakthroughChance;
    final meridianBonus = state.meridianBreakthroughBonus;
    final daoHeartDelta = ((state.daoHeart - 55.0) / 100.0) * 0.24;

    var pillBonus = 0.0;
    if (pillId != null) {
      final def = HerbsAndPillsData.byId(pillId);
      if (def != null && def.breakthroughBonus > 0) {
        final gradeScale = (pillGrade ?? PillGrade.standard).effectScale;
        final tierDiff = stage.tierMismatchForPill(def.tier);
        pillBonus = (def.breakthroughBonus * gradeScale * tierDiff).clamp(0.04, 0.42);
      }
    }

    final toxicityPenalty = (state.toxicity / 100.0) * 0.28;
    final injuryPenalty = state.injuryTurns > 0 ? 0.14 : 0.0;
    final crackedPenalty = state.crackedMeridianCount * 0.07;

    final rawFinal = base +
        meridianBonus +
        daoHeartDelta +
        pillBonus -
        toxicityPenalty -
        injuryPenalty -
        crackedPenalty;

    return BreakthroughBreakdown(
      baseChance: base,
      meridianBonus: meridianBonus,
      daoHeartDelta: daoHeartDelta,
      pillBonus: pillBonus,
      toxicityPenalty: toxicityPenalty,
      injuryPenalty: injuryPenalty,
      crackedPenalty: crackedPenalty,
      finalChance: rawFinal.clamp(0.08, 0.96),
      isMajor: stage.isMajorBreakthrough,
      tribulationWaves: stage.tribulationWaves,
    );
  }

  /// Attempts a realm breakthrough, consuming optional catalyst pill and applying tribulation/backlash.
  static BreakthroughResult attemptBreakthrough(
    GameState state,
    math.Random rng, {
    String? pillId,
    PillGrade? pillGrade,
  }) {
    if (!state.canAttemptBreakthrough) {
      return BreakthroughResult(
        state: state,
        success: false,
        roll: 1.0,
        chance: 0.0,
        title: 'Insufficient Qi',
        summary: 'Gather ${state.realmStage.qiRequired} cultivation Qi before attempting a breakthrough.',
        newRealmLabel: null,
      );
    }

    var working = state;
    PillGrade? usedGrade;
    if (pillId != null) {
      final consumed = InventoryUtils.consumeOnePill(
        working.inventory,
        pillId,
        preferredGrade: pillGrade,
      );
      final grade = consumed.usedGrade;
      if (grade != null) {
        usedGrade = grade;
        final def = HerbsAndPillsData.byId(pillId);
        working = working.copyWith(
          inventory: consumed.inventory,
          toxicity: working.toxicity +
              ((def?.toxicityDelta ?? 6) * grade.toxicityScale),
          daoHeart: working.daoHeart + (def?.daoHeartGain ?? 0),
        );
      }
    }

    final odds = calculateBreakthroughOdds(
      state,
      pillId: usedGrade != null ? pillId : null,
      pillGrade: usedGrade,
    );
    final roll = state.sandboxMode ? 0.0 : rng.nextDouble();
    final success = state.sandboxMode || roll <= odds.finalChance;

    working = advanceDays(working, odds.isMajor ? 15 : 5);
    working = working.copyWith(
      breakthroughsAttempted: working.breakthroughsAttempted + 1,
    );

    if (success) {
      final reachedFinal = working.realmIndex >= RealmsData.all.length - 2;
      final nextIndex = (working.realmIndex + 1).clamp(0, RealmsData.all.length - 1);
      final carryover = (working.cultivationQi - working.realmStage.qiRequired) * 0.25;

      working = working.copyWith(
        realmIndex: nextIndex,
        cultivationQi: math.max(0, carryover.round()),
        breakthroughsSucceeded: working.breakthroughsSucceeded + 1,
        daoHeart: working.daoHeart + (odds.isMajor ? 12 : 4),
        injuryTurns: odds.isMajor ? 0 : working.injuryTurns,
        ending: reachedFinal ? GameEnding.ascended : GameEnding.none,
      );
      // Full vitality surge on realm advancement
      working = working.copyWith(
        hp: working.maxHp,
        qi: working.maxQi,
      );

      final realmName = working.realmStage.displayName;
      final extra = odds.isMajor
          ? ' Heavenly lightning dispersed and your lifespan surged to ${working.maxLifespanYears} years!'
          : '';
      final summary =
          'Breakthrough succeeded (${(roll * 100).round()}% vs ${odds.finalPercent}% chance). Ascended to $realmName.$extra';

      working = working.addLog(
        LogCategory.breakthrough,
        odds.isMajor ? 'Major Breakthrough!' : 'Realm Advanced',
        summary,
        severity: LogSeverity.triumph,
      );

      return BreakthroughResult(
        state: working,
        success: true,
        roll: roll,
        chance: odds.finalChance,
        title: odds.isMajor ? 'Heavens Yield!' : 'Breakthrough Success',
        summary: summary,
        newRealmLabel: realmName,
      );
    }

    // Backlash on failure
    final qiLoss = (working.realmStage.qiRequired * (odds.isMajor ? 0.34 : 0.22)).round();
    final hpLoss = (working.maxHp * (odds.isMajor ? 0.38 : 0.22)).round();
    final heartLoss = odds.isMajor ? 12.0 : 6.0;
    final injuryDays = odds.isMajor ? 22 : 10;

    var crackedName = '';
    final updatedMeridians = List<MeridianState>.from(working.meridians);
    if (odds.isMajor && rng.nextDouble() < 0.55) {
      final openIdx = updatedMeridians
          .indexWhere((m) => m.condition == MeridianCondition.open);
      if (openIdx >= 0) {
        final target = updatedMeridians[openIdx];
        updatedMeridians[openIdx] = target.copyWith(
          condition: MeridianCondition.cracked,
          purity: math.max(18, target.purity - 20),
        );
        crackedName = ' Vessel ${target.id.toUpperCase()} cracked under lightning recoil!';
      }
    }

    working = working.copyWith(
      cultivationQi: math.max(0, working.cultivationQi - qiLoss),
      hp: math.max(1, working.hp - hpLoss),
      qi: math.max(0, (working.qi * 0.45).round()),
      daoHeart: working.daoHeart - heartLoss,
      injuryTurns: working.injuryTurns + injuryDays,
      meridians: updatedMeridians,
    );

    final summary =
        'Backlash! (${(roll * 100).round()}% vs ${odds.finalPercent}% chance). Lost $qiLoss cultivation Qi, $hpLoss HP, and suffered $injuryDays days of injury.$crackedName';

    working = working.addLog(
      LogCategory.breakthrough,
      odds.isMajor ? 'Tribulation Backlash' : 'Breakthrough Failed',
      summary,
      severity: LogSeverity.danger,
    );

    return BreakthroughResult(
      state: working,
      success: false,
      roll: roll,
      chance: odds.finalChance,
      title: 'Breakthrough Failed',
      summary: summary,
      newRealmLabel: null,
    );
  }

  /// Uses a pill outside combat (cultivation, heal, cleanse, meridian mend, buff, longevity).
  static GameState consumePill(
    GameState state,
    String itemId, {
    PillGrade? preferredGrade,
  }) {
    final def = HerbsAndPillsData.byId(itemId);
    if (def == null || def.kind != ItemKind.pill) return state;

    final consumed = InventoryUtils.consumeOnePill(
      state.inventory,
      itemId,
      preferredGrade: preferredGrade,
    );
    final grade = consumed.usedGrade;
    if (grade == null) return state;

    final hpGain = (def.hpRestore * grade.effectScale).round();
    final qiGain = (def.qiRestore * grade.effectScale).round();
    final cultGain = (def.cultivationGain * grade.effectScale).round();
    final heartGain = def.daoHeartGain * grade.effectScale;
    final toxDelta = def.toxicityDelta >= 0
        ? def.toxicityDelta * grade.toxicityScale
        : def.toxicityDelta * grade.effectScale;
    final lifespanAdd = (def.lifespanGain * grade.effectScale).round();

    var meridians = state.meridians;
    var repairedMsg = '';
    if (def.meridianRepair) {
      final list = List<MeridianState>.from(meridians);
      final crackedIdx =
          list.indexWhere((m) => m.condition == MeridianCondition.cracked);
      if (crackedIdx >= 0) {
        list[crackedIdx] = list[crackedIdx].copyWith(
          condition: MeridianCondition.open,
          purity: math.min(100, list[crackedIdx].purity + 22 * grade.effectScale),
        );
        repairedMsg = ' Repaired cracked ${list[crackedIdx].id.toUpperCase()} meridian.';
      } else {
        for (var i = 0; i < list.length; i++) {
          if (list[i].isUsable) {
            list[i] = list[i].copyWith(purity: list[i].purity + 10);
          }
        }
        repairedMsg = ' Nourished all open meridians.';
      }
      meridians = list;
    }

    final parts = <String>[];
    if (hpGain > 0) parts.add('+$hpGain HP');
    if (qiGain > 0) parts.add('+$qiGain Qi');
    if (cultGain > 0) parts.add('+$cultGain Cult.');
    if (heartGain > 0) parts.add('+${heartGain.round()} Dao Heart');
    if (lifespanAdd > 0) parts.add('+$lifespanAdd yrs lifespan');
    if (def.attackBuff > 0) parts.add('+${(def.attackBuff * grade.effectScale).round()} ATK');
    if (toxDelta < 0) parts.add('${toxDelta.round()} Toxicity');
    if (toxDelta > 0) parts.add('+${toxDelta.round()} Toxicity');

    var next = state.copyWith(
      inventory: consumed.inventory,
      hp: state.hp + hpGain,
      qi: state.qi + qiGain,
      cultivationQi: state.cultivationQi + cultGain,
      daoHeart: state.daoHeart + heartGain,
      toxicity: state.toxicity + toxDelta,
      lifespanBonusYears: state.lifespanBonusYears + lifespanAdd,
      meridians: meridians,
      injuryTurns: def.meridianRepair ? math.max(0, state.injuryTurns - 8) : state.injuryTurns,
      tempAttackBuff: def.attackBuff > 0
          ? math.max(state.tempAttackBuff, (def.attackBuff * grade.effectScale).round())
          : state.tempAttackBuff,
      tempDefenseBuff: def.defenseBuff > 0
          ? math.max(state.tempDefenseBuff, (def.defenseBuff * grade.effectScale).round())
          : state.tempDefenseBuff,
      buffDaysRemaining: (def.attackBuff > 0 || def.defenseBuff > 0)
          ? math.max(state.buffDaysRemaining, 15)
          : state.buffDaysRemaining,
    );

    next = next.addLog(
      LogCategory.alchemy,
      'Consumed ${grade.label} ${def.name}',
      '${parts.join(', ')}.$repairedMsg',
      severity: LogSeverity.positive,
    );
    return next;
  }
}

extension _PillTierScaling on RealmStage {
  double tierMismatchForPill(int pillTier) {
    final realmTier = (index ~/ 4) + 1;
    final diff = realmTier - pillTier;
    if (diff <= 1) return 1.0;
    if (diff == 2) return 0.72;
    return 0.48;
  }
}
