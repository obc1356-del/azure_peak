/// Primary cultivation sanctuary: meditate, track Dao Heart / Toxicity, and break through realms.
library;

import 'package:material_ui/material_ui.dart';

import '../../data/locations_and_enemies_data.dart';
import '../../data/realms_data.dart';
import '../../models/game_state.dart';
import '../../systems/cultivation_system.dart';
import '../../theme/app_theme.dart';
import '../widgets/stat_bar.dart';

class CultivateView extends StatelessWidget {
  const CultivateView({
    super.key,
    required this.state,
    required this.onMeditate,
    required this.onOpenBreakthrough,
    required this.onCleanse,
    required this.onGoMeridians,
    required this.onGoAlchemy,
    required this.onGoExplore,
    required this.onNewGame,
  });

  final GameState state;
  final ValueChanged<int> onMeditate;
  final VoidCallback onOpenBreakthrough;
  final VoidCallback onCleanse;
  final VoidCallback onGoMeridians;
  final VoidCallback onGoAlchemy;
  final VoidCallback onGoExplore;
  final VoidCallback onNewGame;

  @override
  Widget build(BuildContext context) {
    final stage = state.realmStage;
    final nextStage = RealmsData.nextStage(state.realmIndex);
    final loc = LocationsAndEnemiesData.locationById(state.currentLocationId);
    final previewOdds = CultivationSystem.calculateBreakthroughOdds(state);
    final isFinal = state.realmIndex >= RealmsData.all.length - 1;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (state.ending != GameEnding.none) ...[
            _endingBanner(),
            const SizedBox(height: 12),
          ],

          // Realm Altar Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.goldSoft,
                          border: Border.all(
                            color: AppColors.gold.withValues(alpha: 0.7),
                            width: 1.8,
                          ),
                        ),
                        child: Text(
                          stage.major.glyph,
                          style: const TextStyle(
                            color: AppColors.gold,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              stage.displayName,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: AppColors.gold,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              isFinal
                                  ? 'Apex of mortal cultivation reached.'
                                  : 'Next: ${nextStage.displayName}  ·  ${stage.isMajorBreakthrough ? 'Major Tribulation' : 'Minor Advancement'}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: [
                                TagChip(
                                  label: '${loc.name} (Qi ×${loc.ambientQiMultiplier.toStringAsFixed(2)})',
                                  color: AppColors.qiBlue,
                                  dense: true,
                                ),
                                TagChip(
                                  label: '${state.remainingYears} yrs left',
                                  color: state.remainingYears < 25
                                      ? AppColors.cinnabar
                                      : AppColors.jade,
                                  dense: true,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  StatBar(
                    label: 'Cultivation Qi Reservoir',
                    value: state.cultivationQi,
                    max: stage.qiRequired,
                    color: AppColors.jade,
                    height: 10,
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        onPressed:
                            state.ending == GameEnding.none ? () => onMeditate(1) : null,
                        icon: const Icon(Icons.self_improvement, size: 18),
                        label: const Text('Meditate 1d'),
                      ),
                      FilledButton.tonalIcon(
                        onPressed:
                            state.ending == GameEnding.none ? () => onMeditate(7) : null,
                        icon: const Icon(Icons.timelapse, size: 18),
                        label: const Text('Seclude 7d'),
                      ),
                      OutlinedButton.icon(
                        onPressed:
                            state.ending == GameEnding.none ? () => onMeditate(30) : null,
                        icon: const Icon(Icons.nights_stay_outlined, size: 18),
                        label: const Text('Closed-Door 30d'),
                      ),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: state.canAttemptBreakthrough
                              ? AppColors.gold
                              : AppColors.bgCardElevated,
                          foregroundColor: state.canAttemptBreakthrough
                              ? const Color(0xFF1A1408)
                              : AppColors.textMuted,
                        ),
                        onPressed: state.canAttemptBreakthrough
                            ? onOpenBreakthrough
                            : null,
                        icon: const Icon(Icons.bolt, size: 18),
                        label: Text(
                          isFinal
                              ? 'Peak Reached'
                              : state.canAttemptBreakthrough
                                  ? 'Break Through (${previewOdds.finalPercent}%)'
                                  : 'Need ${stage.qiRequired - state.cultivationQi} Qi',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Inner Balance Card
          LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 620;
              final balance = _innerBalanceCard(previewOdds);
              final quickStats = _statsSummaryCard();
              if (wide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: balance),
                    const SizedBox(width: 12),
                    Expanded(child: quickStats),
                  ],
                );
              }
              return Column(
                children: [balance, const SizedBox(height: 12), quickStats],
              );
            },
          ),

          const SizedBox(height: 12),

          // Quick Navigation Shortcuts
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionHeader(
                    title: 'Cultivation Disciplines',
                    subtitle: 'Balance meridians, alchemy, and trials to survive higher realms',
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: onGoMeridians,
                        icon: const Icon(Icons.hub_outlined, size: 17),
                        label: Text(
                          'Meridians (${state.openMeridianCount}/8)',
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: onGoAlchemy,
                        icon: const Icon(Icons.local_fire_department_outlined,
                            size: 17),
                        label: Text('Alchemy (Rank ${state.alchemyLevel})'),
                      ),
                      OutlinedButton.icon(
                        onPressed: onGoExplore,
                        icon: const Icon(Icons.explore_outlined, size: 17),
                        label: const Text('Explore & Battle'),
                      ),
                      if (state.toxicity >= 15)
                        OutlinedButton.icon(
                          onPressed: onCleanse,
                          icon: const Icon(Icons.cleaning_services_outlined,
                              size: 17),
                          label: const Text('Purge Toxicity'),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _innerBalanceCard(BreakthroughBreakdown odds) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Inner Equilibrium',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            StatBar(
              label: 'Dao Heart (Composure)',
              value: state.daoHeart,
              max: 100,
              trailing: '${state.daoHeart.round()}%',
              color: state.daoHeart >= 55 ? AppColors.jade : AppColors.amber,
            ),
            const SizedBox(height: 10),
            StatBar(
              label: 'Pill Toxicity (Impurity)',
              value: state.toxicity,
              max: 100,
              trailing: '${state.toxicity.round()}%',
              color: state.toxicity < 35
                  ? AppColors.qiBlue
                  : (state.toxicity < 65 ? AppColors.amber : AppColors.cinnabar),
            ),
            const SizedBox(height: 10),
            Text(
              'Base breakthrough estimate: ${odds.finalPercent}%  ·  Meridian bonus +${(odds.meridianBonus * 100).round()}%',
              style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
            ),
            if (state.crackedMeridianCount > 0)
              Padding(
                padding: const EdgeInsets.only(top: 5),
                child: Text(
                  '${state.crackedMeridianCount} cracked meridian(s) penalize breakthroughs. Use a Meridian Mending Pill in Alchemy.',
                  style: const TextStyle(fontSize: 11.5, color: AppColors.cinnabar),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _statsSummaryCard() {
    Widget cell(String label, String value, Color color) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.bgDeep,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                        fontSize: 10.5, color: AppColors.textMuted)),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: color,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Combat & Vessel Stats',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                cell('ATK', '${state.attack}', AppColors.cinnabar),
                const SizedBox(width: 8),
                cell('DEF', '${state.defense}', AppColors.jade),
                const SizedBox(width: 8),
                cell('SPD', '${state.speed}', AppColors.qiBlue),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                cell('Power', '${state.combatPower}', AppColors.gold),
                const SizedBox(width: 8),
                cell('Wins', '${state.battlesWon}', AppColors.textPrimary),
                const SizedBox(width: 8),
                cell('Bosses', '${state.defeatedBossIds.length}/5',
                    AppColors.spiritViolet),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _endingBanner() {
    final ascended = state.ending == GameEnding.ascended;
    return Card(
      color: ascended ? AppColors.goldSoft : AppColors.cinnabarSoft,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              ascended ? 'Immortal Ascension Achieved!' : 'The Dao Fades...',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: ascended ? AppColors.gold : AppColors.cinnabar,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              ascended
                  ? '${state.name} crossed the Nine Heavens in ${state.ageYears} years with ${state.battlesWon} victories and ${state.pillsRefined} pills refined.'
                  : '${state.name} reached the end of mortal lifespan at ${state.realmStage.displayName}.',
              style: const TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 10),
            FilledButton(
              onPressed: onNewGame,
              child: const Text('Return to Title Screen'),
            ),
          ],
        ),
      ),
    );
  }
}
