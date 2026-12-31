/// Turn-based tactical combat arena widget with enemy intents, stances, techniques, and pills.
library;

import 'package:material_ui/material_ui.dart';

import '../../data/herbs_and_pills_data.dart';
import '../../data/techniques_data.dart';
import '../../models/combat.dart';
import '../../models/game_state.dart';
import '../../models/item.dart';
import '../../models/technique.dart';
import '../../theme/app_theme.dart';
import 'stat_bar.dart';

class CombatArena extends StatelessWidget {
  const CombatArena({
    super.key,
    required this.state,
    required this.onSetStance,
    required this.onBasicStrike,
    required this.onUseTechnique,
    required this.onDefend,
    required this.onUsePill,
    required this.onFlee,
    this.onSandboxWin,
  });

  final GameState state;
  final ValueChanged<CombatStance> onSetStance;
  final VoidCallback onBasicStrike;
  final ValueChanged<String> onUseTechnique;
  final VoidCallback onDefend;
  final void Function(String itemId, PillGrade? grade) onUsePill;
  final VoidCallback onFlee;
  final VoidCallback? onSandboxWin;

  @override
  Widget build(BuildContext context) {
    final combat = state.activeCombat!;
    final enemyElemColor = AppTheme.elementColor(combat.enemyElement);
    final playerElemColor = AppTheme.elementColor(state.affinity);
    final advantage = state.affinity.overcomes(combat.enemyElement);
    final disadvantage = combat.enemyElement.overcomes(state.affinity);
    final pills = state.combatPills;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Enemy Banner
          Card(
            color: AppColors.bgCard,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: enemyElemColor.withValues(alpha: 0.16),
                          border: Border.all(
                            color: combat.isBoss ? AppColors.gold : enemyElemColor,
                            width: 2,
                          ),
                        ),
                        child: Text(
                          combat.enemyElement.glyph,
                          style: TextStyle(
                            color: enemyElemColor,
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  combat.enemyName,
                                  style: const TextStyle(
                                    fontSize: 16.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                if (combat.isBoss)
                                  const TagChip(
                                    label: 'BOSS',
                                    color: AppColors.gold,
                                    dense: true,
                                  ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${combat.enemyTitle} · ${combat.enemyElement.label} · Turn ${combat.turn}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      _intentBadge(combat),
                    ],
                  ),
                  const SizedBox(height: 12),
                  StatBar(
                    label: combat.enemyShield > 0
                        ? 'Enemy HP (Ward +${combat.enemyShield})'
                        : 'Enemy HP',
                    value: combat.enemyHp,
                    max: combat.enemyMaxHp,
                    color: AppColors.cinnabar,
                    height: 10,
                  ),
                  if (combat.enemyStatuses.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        for (final s in combat.enemyStatuses)
                          TagChip(
                            label: '${s.kind.label} (${s.turns}t)',
                            color: AppColors.amber,
                            dense: true,
                          ),
                      ],
                    ),
                  ],
                  if (advantage || disadvantage) ...[
                    const SizedBox(height: 8),
                    TagChip(
                      label: advantage
                          ? 'Your ${state.affinity.label} overcomes ${combat.enemyElement.label} (+30%)'
                          : 'Your ${state.affinity.label} is countered by ${combat.enemyElement.label} (-22%)',
                      color: advantage ? AppColors.jade : AppColors.amber,
                      dense: true,
                    ),
                  ],
                ],
              ),
            ),
          ),

          const SizedBox(height: 10),

          // Turn Banner
          if (combat.recentActionBanner.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: AppColors.bgSurface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.borderHighlight),
              ),
              child: Text(
                combat.recentActionBanner,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),

          const SizedBox(height: 10),

          // Player Status & Stance Selector
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        '${state.name} (${state.affinity.glyph})',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: playerElemColor,
                          fontSize: 14.5,
                        ),
                      ),
                      const Spacer(),
                      if (combat.playerShield > 0)
                        TagChip(
                          label: 'Ward +${combat.playerShield}',
                          color: AppColors.jade,
                          icon: Icons.shield_outlined,
                          dense: true,
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: StatBar(
                          label: 'HP',
                          value: state.hp,
                          max: state.maxHp,
                          color: AppColors.cinnabar,
                          height: 8,
                          compact: true,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: StatBar(
                          label: 'Qi',
                          value: state.qi,
                          max: state.maxQi,
                          color: AppColors.qiBlue,
                          height: 8,
                          compact: true,
                        ),
                      ),
                    ],
                  ),
                  if (combat.playerStatuses.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        for (final s in combat.playerStatuses)
                          TagChip(
                            label: '${s.kind.label} (${s.turns}t)',
                            color: s.kind.isDebuff
                                ? AppColors.cinnabar
                                : AppColors.jade,
                            dense: true,
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 12),
                  const Text(
                    'Combat Stance',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final stance in CombatStance.values)
                        ChoiceChip(
                          label: Text(stance.label),
                          tooltip: stance.description,
                          selected: combat.stance == stance,
                          onSelected: (_) => onSetStance(stance),
                        ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: Text(
                      combat.stance.description,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Primary Tactical Actions
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: onBasicStrike,
                icon: const Icon(Icons.flash_on_outlined, size: 18),
                label: const Text('Spirit Strike (+Qi)'),
              ),
              OutlinedButton.icon(
                onPressed: onDefend,
                icon: const Icon(Icons.shield_outlined, size: 18),
                label: const Text('Jade Guard (+Ward/Qi)'),
              ),
              OutlinedButton.icon(
                onPressed: onFlee,
                icon: const Icon(Icons.directions_run, size: 18),
                label: const Text('Withdraw'),
              ),
              if (state.sandboxMode && onSandboxWin != null)
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.gold,
                    side: BorderSide(
                      color: AppColors.gold.withValues(alpha: 0.65),
                    ),
                  ),
                  onPressed: onSandboxWin,
                  icon: const Icon(Icons.emoji_events_outlined, size: 17),
                  label: const Text('Win (Sandbox)'),
                ),
            ],
          ),

          const SizedBox(height: 14),
          const Text(
            'Qi Techniques',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),

          LayoutBuilder(
            builder: (context, constraints) {
              final cols = constraints.maxWidth >= 560 ? 2 : 1;
              final itemWidth = (constraints.maxWidth - (cols - 1) * 10) / cols;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final id in state.equippedTechniqueIds)
                    SizedBox(
                      width: itemWidth,
                      child: _techniqueCard(id, combat),
                    ),
                ],
              );
            },
          ),

          if (pills.isNotEmpty) ...[
            const SizedBox(height: 14),
            const Text(
              'Quick Pills',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final entry in pills)
                  OutlinedButton.icon(
                    onPressed: () => onUsePill(entry.itemId, entry.grade),
                    icon: const Icon(Icons.medication_outlined, size: 16),
                    label: Text(
                      '${entry.grade?.label ?? 'Std'} ${HerbsAndPillsData.byId(entry.itemId)?.name ?? entry.itemId} (×${entry.quantity})',
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _intentBadge(CombatState combat) {
    final intent = combat.enemyIntent;
    final color = switch (intent.kind) {
      EnemyIntentKind.heavyStrike => AppColors.cinnabar,
      EnemyIntentKind.charge => AppColors.gold,
      EnemyIntentKind.ward => AppColors.qiBlue,
      EnemyIntentKind.afflict || EnemyIntentKind.drain => AppColors.spiritViolet,
      EnemyIntentKind.strike => AppColors.amber,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.55)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            'NEXT',
            style: TextStyle(
              fontSize: 9.5,
              letterSpacing: 0.8,
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            intent.estimatedDamage > 0
                ? '${intent.label} ~${intent.estimatedDamage}'
                : intent.label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _techniqueCard(String techId, CombatState combat) {
    final TechniqueDefinition? tech = TechniquesData.byId(techId);
    if (tech == null) return const SizedBox.shrink();
    final cd = combat.cooldowns[tech.id] ?? 0;
    final elemColor = AppTheme.elementColor(tech.element);
    final blocked =
        combat.playerStatuses.any((s) => s.kind == StatusEffectKind.qiBlock);
    final qiCost = blocked ? (tech.qiCost * 1.35).round() : tech.qiCost;
    final canUse = cd == 0 && state.qi >= qiCost;
    final counter = tech.element.overcomes(combat.enemyElement);

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: canUse ? () => onUseTechnique(tech.id) : null,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: canUse ? AppColors.bgCard : AppColors.bgSurface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: canUse
                ? (counter ? AppColors.jade : elemColor.withValues(alpha: 0.55))
                : AppColors.border,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  tech.element.glyph,
                  style: TextStyle(
                    color: canUse ? elemColor : AppColors.textMuted,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    tech.name,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: canUse
                          ? AppColors.textPrimary
                          : AppColors.textMuted,
                    ),
                  ),
                ),
                Text(
                  cd > 0 ? 'CD $cd' : '$qiCost Qi',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: cd > 0
                        ? AppColors.amber
                        : (state.qi >= qiCost
                            ? AppColors.qiBlue
                            : AppColors.cinnabar),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              tech.description,
              style: const TextStyle(
                fontSize: 11.5,
                color: AppColors.textSecondary,
                height: 1.3,
              ),
            ),
            if (counter || tech.breaksCharge) ...[
              const SizedBox(height: 6),
              Wrap(
                spacing: 5,
                children: [
                  if (counter)
                    const TagChip(
                      label: 'Weakness ×1.3',
                      color: AppColors.jade,
                      dense: true,
                    ),
                  if (tech.breaksCharge)
                    const TagChip(
                      label: 'Interrupts',
                      color: AppColors.gold,
                      dense: true,
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
