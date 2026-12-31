/// Turn-based tactical combat engine with stances, intents, Wu Xing affinities, and statuses.
library;

import 'dart:math' as math;

import '../data/herbs_and_pills_data.dart';
import '../data/locations_and_enemies_data.dart';
import '../data/techniques_data.dart';
import '../models/combat.dart';
import '../models/game_state.dart';
import '../models/item.dart';
import '../models/log_entry.dart';
import '../models/technique.dart';
import 'cultivation_system.dart';
import 'inventory_utils.dart';

class CombatSystem {
  CombatSystem._();

  static GameState startEncounter(
    GameState state,
    String enemyId,
    String locationId,
    math.Random rng,
  ) {
    final enemy = LocationsAndEnemiesData.enemyById(enemyId);
    if (enemy == null || state.ending != GameEnding.none) return state;

    final firstIntent = _rollIntent(enemy.attack, enemy.signatureStatus, false, 1, rng);
    final combat = CombatState(
      enemyId: enemy.id,
      enemyName: enemy.name,
      enemyTitle: enemy.title,
      enemyElement: enemy.element,
      enemyHp: enemy.maxHp,
      enemyMaxHp: enemy.maxHp,
      enemyAttack: enemy.attack,
      enemyDefense: enemy.defense,
      enemySpeed: enemy.speed,
      enemyShield: 0,
      enemyStatuses: const [],
      enemyIntent: firstIntent,
      enemyCharged: false,
      playerShield: 0,
      playerStatuses: const [],
      cooldowns: const {},
      stance: CombatStance.balanced,
      turn: 1,
      locationId: locationId,
      isBoss: enemy.isBoss,
      recentActionBanner: '${enemy.name} steps into your path.',
    );

    return state
        .copyWith(activeCombat: combat, clearEncounter: true)
        .addLog(
          LogCategory.combat,
          enemy.isBoss ? 'Boss Engaged: ${enemy.name}' : 'Battle: ${enemy.name}',
          '${enemy.realmLabel} · ${enemy.element.label} element. Watch its intent telegraph and choose your stance wisely.',
          severity: enemy.isBoss ? LogSeverity.danger : LogSeverity.warning,
        );
  }

  static GameState setStance(GameState state, CombatStance stance) {
    final combat = state.activeCombat;
    if (combat == null) return state;
    return state.copyWith(
      activeCombat: combat.copyWith(
        stance: stance,
        recentActionBanner: 'Shifted to ${stance.label} stance.',
      ),
    );
  }

  static GameState basicStrike(GameState state, math.Random rng) {
    final combat = state.activeCombat;
    if (combat == null) return state;

    final might = _hasStatus(combat.playerStatuses, StatusEffectKind.might) ? 1.25 : 1.0;
    final elemMult = state.affinity.damageMultiplierAgainst(combat.enemyElement);
    final raw = state.attack * combat.stance.attackMult * might * elemMult;
    final dmg = _mitigate(raw, combat.enemyDefense.toDouble(), 0.0, rng,
        vulnerable: _hasStatus(combat.enemyStatuses, StatusEffectKind.vulnerable));

    final afterHit = _damageEnemy(combat, dmg);
    final qiRegen = math.max(8, (state.maxQi * 0.14 * combat.stance.qiRecoveryMult).round());
    final elemTag = elemMult > 1.05 ? ' (Super Effective!)' : (elemMult < 0.95 ? ' (Resisted)' : '');

    var next = state
        .copyWith(
          qi: state.qi + qiRegen,
          activeCombat: afterHit.copyWith(
            recentActionBanner: 'Spirit Strike dealt $dmg$elemTag · +$qiRegen Qi',
          ),
        )
        .addLog(
          LogCategory.combat,
          'Spirit Strike',
          'Dealt $dmg ${state.affinity.label} damage$elemTag and recovered $qiRegen Qi.',
        );

    return _finishPlayerTurn(next, rng);
  }

  static GameState useTechnique(
    GameState state,
    String techniqueId,
    math.Random rng,
  ) {
    final combat = state.activeCombat;
    final tech = TechniquesData.byId(techniqueId);
    if (combat == null || tech == null) return state;

    final cd = combat.cooldowns[tech.id] ?? 0;
    if (cd > 0) {
      return state.addLog(
        LogCategory.combat,
        'Technique Recovering',
        '${tech.name} needs $cd more turn(s).',
        severity: LogSeverity.warning,
      );
    }

    final blocked = _hasStatus(combat.playerStatuses, StatusEffectKind.qiBlock);
    final actualQiCost = blocked ? (tech.qiCost * 1.35).round() : tech.qiCost;
    if (state.qi < actualQiCost) {
      return state.addLog(
        LogCategory.combat,
        'Low Qi',
        '${tech.name} requires $actualQiCost Qi.',
        severity: LogSeverity.warning,
      );
    }

    var workingCombat = combat;
    var workingHp = state.hp;
    var workingQi = state.qi - actualQiCost;
    final notes = <String>[];

    // Damage component
    if (tech.powerRatio > 0) {
      final might = _hasStatus(combat.playerStatuses, StatusEffectKind.might) ? 1.25 : 1.0;
      final affinityBonus = tech.element == state.affinity ? 1.12 : 1.0;
      final elemMult = tech.element.damageMultiplierAgainst(combat.enemyElement);
      final raw = state.attack *
          tech.powerRatio *
          combat.stance.attackMult *
          might *
          affinityBonus *
          elemMult;
      final dmg = _mitigate(raw, combat.enemyDefense.toDouble(), tech.armorPierce, rng,
          vulnerable: _hasStatus(combat.enemyStatuses, StatusEffectKind.vulnerable));
      workingCombat = _damageEnemy(workingCombat, dmg);
      notes.add('$dmg ${tech.element.label} dmg');
      if (elemMult > 1.05) notes.add('Weakness!');
    }

    // Shield component
    if (tech.shieldRatio > 0) {
      final ward = (state.defense * 1.6 + state.maxHp * 0.14 * tech.shieldRatio).round();
      workingCombat = workingCombat.copyWith(
        playerShield: workingCombat.playerShield + ward,
      );
      notes.add('+$ward Ward');
    }

    // Heal component
    if (tech.healRatio > 0) {
      final heal = (state.maxHp * tech.healRatio * 0.45).round();
      workingHp = math.min(state.maxHp, workingHp + heal);
      notes.add('+$heal HP');
    }

    // Charge interrupt!
    if (tech.breaksCharge && workingCombat.enemyCharged) {
      workingCombat = workingCombat.copyWith(
        enemyCharged: false,
        enemyIntent: _rollIntent(
          workingCombat.enemyAttack,
          null,
          false,
          workingCombat.turn + 1,
          rng,
        ),
      );
      notes.add('Charge Interrupted!');
    }

    // Inflict enemy status
    if (tech.inflictStatus != null && tech.inflictTurns > 0) {
      workingCombat = workingCombat.copyWith(
        enemyStatuses: _applyStatus(
          workingCombat.enemyStatuses,
          StatusEffect(
            kind: tech.inflictStatus!,
            turns: tech.inflictTurns,
            magnitude: tech.inflictMagnitude > 0
                ? (tech.inflictMagnitude + state.realmIndex * 2)
                : 1,
          ),
        ),
      );
      notes.add(tech.inflictStatus!.label);
    }

    // Self status
    if (tech.selfStatus != null && tech.selfTurns > 0) {
      workingCombat = workingCombat.copyWith(
        playerStatuses: _applyStatus(
          workingCombat.playerStatuses,
          StatusEffect(
            kind: tech.selfStatus!,
            turns: tech.selfTurns,
            magnitude: tech.selfMagnitude > 0
                ? (tech.selfMagnitude + state.realmIndex * 2)
                : 1,
          ),
        ),
      );
      notes.add('Self: ${tech.selfStatus!.label}');
    }

    final cds = Map<String, int>.from(workingCombat.cooldowns);
    if (tech.cooldownTurns > 0) {
      cds[tech.id] = tech.cooldownTurns + 1; // decremented at turn end
    }

    final summary = notes.join(' · ');
    final next = state
        .copyWith(
          hp: workingHp,
          qi: workingQi,
          activeCombat: workingCombat.copyWith(
            cooldowns: cds,
            recentActionBanner: '${tech.name}: $summary',
          ),
        )
        .addLog(
          LogCategory.combat,
          tech.name,
          'Cast for $actualQiCost Qi → $summary.',
          severity: LogSeverity.positive,
        );

    return _finishPlayerTurn(next, rng);
  }

  static GameState defendAndBreathe(GameState state, math.Random rng) {
    final combat = state.activeCombat;
    if (combat == null) return state;

    final ward = (state.defense * 1.45 + state.maxHp * 0.12).round();
    final qiGain = math.max(14, (state.maxQi * 0.28 * combat.stance.qiRecoveryMult).round());

    final next = state
        .copyWith(
          qi: state.qi + qiGain,
          activeCombat: combat.copyWith(
            playerShield: combat.playerShield + ward,
            recentActionBanner: 'Jade Guard: +$ward Ward · +$qiGain Qi',
          ),
        )
        .addLog(
          LogCategory.combat,
          'Jade Guard',
          'Braced for impact (+$ward Ward) and drew +$qiGain Qi into your dantian.',
          severity: LogSeverity.info,
        );
    return _finishPlayerTurn(next, rng);
  }

  static GameState useCombatPill(
    GameState state,
    String itemId,
    math.Random rng, {
    PillGrade? preferredGrade,
  }) {
    final combat = state.activeCombat;
    final def = HerbsAndPillsData.byId(itemId);
    if (combat == null || def == null || !def.combatUsable) return state;

    final consumed = InventoryUtils.consumeOnePill(
      state.inventory,
      itemId,
      preferredGrade: preferredGrade,
    );
    final grade = consumed.usedGrade;
    if (grade == null) return state;

    final hpGain = (def.hpRestore * grade.effectScale).round();
    final qiGain = (def.qiRestore * grade.effectScale).round();
    final toxAdd = def.toxicityDelta * grade.toxicityScale;
    var statuses = combat.playerStatuses;
    if (def.attackBuff > 0) {
      statuses = _applyStatus(
        statuses,
        const StatusEffect(kind: StatusEffectKind.might, turns: 3, magnitude: 1),
      );
    }

    final next = state
        .copyWith(
          inventory: consumed.inventory,
          hp: state.hp + hpGain,
          qi: state.qi + qiGain,
          toxicity: state.toxicity + toxAdd,
          activeCombat: combat.copyWith(
            playerStatuses: statuses,
            recentActionBanner: 'Used ${grade.label} ${def.name}!',
          ),
        )
        .addLog(
          LogCategory.combat,
          'Took ${grade.label} ${def.name}',
          '${hpGain > 0 ? '+$hpGain HP ' : ''}${qiGain > 0 ? '+$qiGain Qi ' : ''}${def.attackBuff > 0 ? 'Qi Surge! ' : ''}',
          severity: LogSeverity.positive,
        );

    return _finishPlayerTurn(next, rng);
  }

  static GameState attemptFlee(GameState state, math.Random rng) {
    final combat = state.activeCombat;
    if (combat == null) return state;

    final speedDelta = (state.speed - combat.enemySpeed) * 0.025;
    final chance = (combat.isBoss ? 0.42 : 0.68) + speedDelta;
    if (rng.nextDouble() <= chance.clamp(0.25, 0.92)) {
      return CultivationSystem.advanceDays(
        state.copyWith(clearCombat: true),
        2,
      ).addLog(
        LogCategory.combat,
        'Withdrew Safely',
        'You slipped away from ${combat.enemyName} using spirit steps.',
        severity: LogSeverity.info,
      );
    }

    final next = state
        .copyWith(
          activeCombat: combat.copyWith(
            recentActionBanner: 'Escape blocked! ${combat.enemyName} presses the attack.',
          ),
        )
        .addLog(
          LogCategory.combat,
          'Escape Failed',
          '${combat.enemyName} sealed your retreat path!',
          severity: LogSeverity.warning,
        );
    return _finishPlayerTurn(next, rng);
  }

  static GameState _finishPlayerTurn(GameState state, math.Random rng) {
    var combat = state.activeCombat;
    if (combat == null) return state;

    // 1. Check immediate victory
    if (combat.enemyHp <= 0) {
      return _resolveVictory(state, combat, rng);
    }

    // 2. Tick enemy DoT statuses
    var dotLog = <String>[];
    var enemyHp = combat.enemyHp;
    final remainingEnemyStatuses = <StatusEffect>[];
    for (final s in combat.enemyStatuses) {
      if (s.kind == StatusEffectKind.burn || s.kind == StatusEffectKind.bleed) {
        enemyHp = math.max(0, enemyHp - s.magnitude);
        dotLog.add('${s.kind.label} -${s.magnitude}');
      }
      final next = s.tick();
      if (next.turns > 0) remainingEnemyStatuses.add(next);
    }
    combat = combat.copyWith(
      enemyHp: enemyHp,
      enemyStatuses: remainingEnemyStatuses,
    );

    if (combat.enemyHp <= 0) {
      return _resolveVictory(
        state.addLog(
          LogCategory.combat,
          'Status Damage',
          '${combat.enemyName} succumbed to ${dotLog.join(', ')}.',
        ),
        combat,
        rng,
      );
    }

    // 3. Execute enemy intent
    var playerHp = state.hp;
    var playerQi = state.qi;
    var playerShield = combat.playerShield;
    var enemyShield = combat.enemyShield;
    var enemyCharged = combat.enemyCharged;
    var playerStatuses = List<StatusEffect>.from(combat.playerStatuses);
    final intent = combat.enemyIntent;

    String enemyMsg;
    LogSeverity severity = LogSeverity.warning;

    switch (intent.kind) {
      case EnemyIntentKind.ward:
        final gain = math.max(12, (combat.enemyMaxHp * 0.14).round());
        enemyShield += gain;
        enemyMsg = '${combat.enemyName} fortified a ward (+$gain).';
        severity = LogSeverity.info;
        break;
      case EnemyIntentKind.charge:
        enemyCharged = true;
        enemyMsg = '${combat.enemyName} gathers deadly qi for next turn! Guard or interrupt!';
        severity = LogSeverity.warning;
        break;
      case EnemyIntentKind.strike:
      case EnemyIntentKind.heavyStrike:
      case EnemyIntentKind.afflict:
      case EnemyIntentKind.drain:
        final baseRaw = intent.estimatedDamage.toDouble();
        final elemMult = combat.enemyElement.damageMultiplierAgainst(state.affinity);
        final dmg = _mitigate(
          baseRaw * elemMult,
          state.defense * combat.stance.defenseMult,
          intent.kind == EnemyIntentKind.heavyStrike ? 0.25 : 0.0,
          rng,
          vulnerable: _hasStatus(playerStatuses, StatusEffectKind.vulnerable),
        );
        final absorbed = math.min(playerShield, dmg);
        playerShield -= absorbed;
        final hpDmg = dmg - absorbed;
        playerHp = math.max(0, playerHp - hpDmg);
        enemyCharged = false;

        final extras = <String>[];
        if (absorbed > 0) extras.add('$absorbed warded');
        if (intent.kind == EnemyIntentKind.drain) {
          final siphon = math.min(playerQi, math.max(8, (state.maxQi * 0.16).round()));
          playerQi -= siphon;
          extras.add('-$siphon Qi');
        }
        if (intent.inflictStatus != null) {
          playerStatuses = _applyStatus(
            playerStatuses,
            StatusEffect(kind: intent.inflictStatus!, turns: 2, magnitude: math.max(5, (combat.enemyAttack * 0.22).round())),
          );
          extras.add(intent.inflictStatus!.label);
        }
        enemyMsg = '${combat.enemyName} used ${intent.label}: -$hpDmg HP${extras.isEmpty ? '' : ' (${extras.join(', ')})'}.';
        severity = hpDmg > 0 ? LogSeverity.danger : LogSeverity.info;
        break;
    }

    // 4. Tick player statuses (regen / burn / bleed)
    final remainingPlayerStatuses = <StatusEffect>[];
    for (final s in playerStatuses) {
      if (s.kind == StatusEffectKind.regen) {
        playerHp = math.min(state.maxHp, playerHp + s.magnitude);
      } else if (s.kind == StatusEffectKind.burn || s.kind == StatusEffectKind.bleed) {
        playerHp = math.max(0, playerHp - s.magnitude);
      }
      final next = s.tick();
      if (next.turns > 0) remainingPlayerStatuses.add(next);
    }

    // 5. Decrement cooldowns & decay partial shields
    final nextCds = <String, int>{};
    for (final e in combat.cooldowns.entries) {
      if (e.value > 1) nextCds[e.key] = e.value - 1;
    }

    // Check player defeat
    if (playerHp <= 0) {
      return _resolveDefeat(state, combat, enemyMsg);
    }

    final nextTurn = combat.turn + 1;
    final enemyDef = LocationsAndEnemiesData.enemyById(combat.enemyId);
    final nextIntent = _rollIntent(
      combat.enemyAttack,
      enemyDef?.signatureStatus,
      enemyCharged,
      nextTurn,
      rng,
    );

    final updatedCombat = combat.copyWith(
      enemyShield: (enemyShield * 0.65).round(),
      enemyCharged: enemyCharged,
      enemyIntent: nextIntent,
      playerShield: (playerShield * 0.65).round(),
      playerStatuses: remainingPlayerStatuses,
      cooldowns: nextCds,
      turn: nextTurn,
      recentActionBanner: enemyMsg,
    );

    return state
        .copyWith(
          hp: playerHp,
          qi: playerQi,
          activeCombat: updatedCombat,
        )
        .addLog(
          LogCategory.combat,
          'Turn ${combat.turn} · Enemy',
          enemyMsg,
          severity: severity,
        );
  }

  static GameState _resolveVictory(
    GameState state,
    CombatState combat,
    math.Random rng,
  ) {
    final enemy = LocationsAndEnemiesData.enemyById(combat.enemyId);
    final stones = enemy?.stoneReward ?? 20;
    final cult = enemy?.cultivationReward ?? 30;
    var inv = state.inventory;
    final lootNames = <String>[];

    if (enemy != null) {
      for (final drop in enemy.lootTable.entries) {
        if (rng.nextDouble() <= drop.value) {
          final def = HerbsAndPillsData.byId(drop.key);
          inv = InventoryUtils.addItem(
            inv,
            drop.key,
            1,
            grade: def?.kind == ItemKind.pill ? PillGrade.standard : null,
          );
          if (def != null) lootNames.add(def.name);
        }
      }
    }

    final bosses = List<String>.from(state.defeatedBossIds);
    if (combat.isBoss && !bosses.contains(combat.enemyId)) {
      bosses.add(combat.enemyId);
    }

    var next = CultivationSystem.advanceDays(
      state.copyWith(
        spiritStones: state.spiritStones + stones,
        cultivationQi: state.cultivationQi + cult,
        inventory: inv,
        battlesWon: state.battlesWon + 1,
        defeatedBossIds: bosses,
        daoHeart: state.daoHeart + (combat.isBoss ? 8 : 1.5),
        clearCombat: true,
      ),
      combat.isBoss ? 4 : 2,
    );

    final lootText = lootNames.isEmpty ? '' : ' Loot: ${lootNames.join(', ')}.';
    return next.addLog(
      LogCategory.loot,
      'Victory over ${combat.enemyName}!',
      '+$stones Spirit Stones, +$cult cultivation Qi.$lootText',
      severity: LogSeverity.triumph,
    );
  }

  static GameState _resolveDefeat(
    GameState state,
    CombatState combat,
    String lastBlow,
  ) {
    final lostStones = (state.spiritStones * 0.20).round();
    final safeHp = math.max(15, (state.maxHp * 0.30).round());

    var next = CultivationSystem.advanceDays(
      state.copyWith(
        hp: safeHp,
        qi: (state.maxQi * 0.30).round(),
        spiritStones: math.max(0, state.spiritStones - lostStones),
        daoHeart: state.daoHeart - 10,
        injuryTurns: state.injuryTurns + 14,
        clearCombat: true,
      ),
      10,
      resting: true,
    );

    return next.addLog(
      LogCategory.combat,
      'Defeated — Narrow Escape',
      '$lastBlow You barely escaped back to camp, losing $lostStones Spirit Stones and suffering 14 days of injury.',
      severity: LogSeverity.danger,
    );
  }

  static EnemyIntent _rollIntent(
    int atk,
    StatusEffectKind? sig,
    bool alreadyCharged,
    int turn,
    math.Random rng,
  ) {
    if (alreadyCharged) {
      return EnemyIntent(
        kind: EnemyIntentKind.heavyStrike,
        estimatedDamage: (atk * 1.95).round(),
        label: 'Unleashed Art',
        inflictStatus: sig,
      );
    }

    final roll = rng.nextDouble();
    if (turn > 1 && roll < 0.22) {
      return EnemyIntent(
        kind: EnemyIntentKind.charge,
        estimatedDamage: 0,
        label: 'Gathering Qi',
      );
    }
    if (roll < 0.40) {
      return EnemyIntent(
        kind: EnemyIntentKind.ward,
        estimatedDamage: 0,
        label: 'Guard Stance',
      );
    }
    if (sig != null && roll < 0.62) {
      return EnemyIntent(
        kind: sig == StatusEffectKind.qiBlock
            ? EnemyIntentKind.drain
            : EnemyIntentKind.afflict,
        estimatedDamage: (atk * 0.92).round(),
        label: '${sig.label} Strike',
        inflictStatus: sig,
      );
    }
    return EnemyIntent(
      kind: EnemyIntentKind.strike,
      estimatedDamage: (atk * 1.05).round(),
      label: 'Strike',
    );
  }

  static CombatState _damageEnemy(CombatState combat, int dmg) {
    final absorbed = math.min(combat.enemyShield, dmg);
    final rem = dmg - absorbed;
    return combat.copyWith(
      enemyShield: combat.enemyShield - absorbed,
      enemyHp: math.max(0, combat.enemyHp - rem),
    );
  }

  static int _mitigate(
    double raw,
    double defense,
    double pierce,
    math.Random rng, {
    bool vulnerable = false,
  }) {
    final effDef = defense * (1.0 - pierce.clamp(0.0, 0.85));
    final factor = 1.0 + (vulnerable ? 0.25 : 0.0);
    final variance = 0.92 + rng.nextDouble() * 0.16;
    final dmg = (raw * factor * (100.0 / (100.0 + effDef * 2.2)) * variance);
    return math.max(3, dmg.round());
  }

  static bool _hasStatus(List<StatusEffect> list, StatusEffectKind kind) =>
      list.any((s) => s.kind == kind && s.turns > 0);

  static List<StatusEffect> _applyStatus(
    List<StatusEffect> list,
    StatusEffect incoming,
  ) {
    final next = List<StatusEffect>.from(list);
    final idx = next.indexWhere((s) => s.kind == incoming.kind);
    if (idx >= 0) {
      next[idx] = StatusEffect(
        kind: incoming.kind,
        turns: math.max(next[idx].turns, incoming.turns),
        magnitude: math.max(next[idx].magnitude, incoming.magnitude),
      );
    } else {
      next.add(incoming);
    }
    return next;
  }
}
