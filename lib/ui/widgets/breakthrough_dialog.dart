/// Modal dialog presenting exact breakthrough odds, catalyst selection, and outcome.
library;

import 'package:material_ui/material_ui.dart';

import '../../data/herbs_and_pills_data.dart';
import '../../data/realms_data.dart';
import '../../models/game_state.dart';
import '../../models/item.dart';
import '../../systems/cultivation_system.dart';
import '../../theme/app_theme.dart';
import 'stat_bar.dart';

class BreakthroughDialog extends StatefulWidget {
  const BreakthroughDialog({
    super.key,
    required this.state,
    required this.onAttempt,
  });

  final GameState state;
  final BreakthroughResult Function(String? pillId, PillGrade? grade) onAttempt;

  @override
  State<BreakthroughDialog> createState() => _BreakthroughDialogState();
}

class _BreakthroughDialogState extends State<BreakthroughDialog> {
  String? _selectedPillKey;
  BreakthroughResult? _result;

  InventoryItem? get _selectedPill {
    if (_selectedPillKey == null) return null;
    for (final p in widget.state.usableBreakthroughPills) {
      if (p.stackKey == _selectedPillKey) return p;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    if (result != null) {
      return AlertDialog(
        title: Row(
          children: [
            Icon(
              result.success ? Icons.auto_awesome : Icons.flash_on,
              color: result.success ? AppColors.gold : AppColors.cinnabar,
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(result.title)),
          ],
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (result.newRealmLabel != null) ...[
                TagChip(
                  label: 'New Realm: ${result.newRealmLabel}',
                  color: AppColors.gold,
                  icon: Icons.north_east,
                ),
                const SizedBox(height: 12),
              ],
              Text(
                result.summary,
                style: const TextStyle(fontSize: 13.5, height: 1.45),
              ),
              const SizedBox(height: 12),
              Text(
                'Roll ${(result.roll * 100).round()}%  ·  Target ≤ ${(result.chance * 100).round()}%',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(result),
            child: Text(result.success ? 'Embrace Power' : 'Recover'),
          ),
        ],
      );
    }

    final pill = _selectedPill;
    final odds = CultivationSystem.calculateBreakthroughOdds(
      widget.state,
      pillId: pill?.itemId,
      pillGrade: pill?.grade,
    );
    final nextStage = RealmsData.nextStage(widget.state.realmIndex);
    final pills = widget.state.usableBreakthroughPills;

    return AlertDialog(
      title: Row(
        children: [
          Icon(
            odds.isMajor ? Icons.thunderstorm_outlined : Icons.self_improvement,
            color: odds.isMajor ? AppColors.gold : AppColors.jade,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              odds.isMajor ? 'Major Tribulation Breakthrough' : 'Attempt Breakthrough',
            ),
          ),
        ],
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${widget.state.realmStage.displayName}  →  ${nextStage.displayName}',
                style: const TextStyle(
                  color: AppColors.gold,
                  fontWeight: FontWeight.w700,
                  fontSize: 13.5,
                ),
              ),
              const SizedBox(height: 12),
              StatBar(
                label: 'Estimated Success Chance',
                value: odds.finalPercent,
                max: 100,
                trailing: '${odds.finalPercent}%',
                color: odds.finalPercent >= 70
                    ? AppColors.jade
                    : (odds.finalPercent >= 45 ? AppColors.gold : AppColors.cinnabar),
                height: 11,
              ),
              const SizedBox(height: 12),
              _breakdownBox(odds),
              const SizedBox(height: 14),
              const Text(
                'Catalyst Pill (Optional)',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              if (pills.isEmpty)
                const Text(
                  'No breakthrough pills in bag. Refine Foundation / Golden Core pills in Alchemy to raise your odds.',
                  style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                )
              else
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    ChoiceChip(
                      label: const Text('None'),
                      selected: _selectedPillKey == null,
                      onSelected: (_) => setState(() => _selectedPillKey = null),
                    ),
                    for (final entry in pills)
                      ChoiceChip(
                        label: Text(
                          '${entry.grade?.label ?? 'Std'} ${HerbsAndPillsData.byId(entry.itemId)?.name ?? entry.itemId} (×${entry.quantity})',
                        ),
                        selected: _selectedPillKey == entry.stackKey,
                        onSelected: (_) =>
                            setState(() => _selectedPillKey = entry.stackKey),
                      ),
                  ],
                ),
              if (odds.isMajor) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.cinnabarSoft,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.cinnabar.withValues(alpha: 0.45),
                    ),
                  ),
                  child: const Text(
                    'Warning: Failure carries severe lightning backlash — large qi loss, injury, and risk of cracking an open meridian.',
                    style: TextStyle(fontSize: 12, color: AppColors.textPrimary),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: const Text('Wait'),
        ),
        FilledButton.icon(
          onPressed: () {
            final outcome = widget.onAttempt(pill?.itemId, pill?.grade);
            setState(() => _result = outcome);
          },
          icon: const Icon(Icons.bolt),
          label: Text('Break Through (${odds.finalPercent}%)'),
        ),
      ],
    );
  }

  Widget _breakdownBox(BreakthroughBreakdown odds) {
    Widget row(String label, String value, Color color) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 2.5),
          child: Row(
            children: [
              Expanded(
                child: Text(label,
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.textSecondary)),
              ),
              Text(
                value,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: color,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        );

    String fmtSigned(double v) =>
        '${v >= 0 ? '+' : ''}${(v * 100).round()}%';

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.bgDeep,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          row('Base Realm Chance', '${(odds.baseChance * 100).round()}%',
              AppColors.textPrimary),
          row('Meridian Harmony', fmtSigned(odds.meridianBonus), AppColors.jade),
          row(
            'Dao Heart Composure',
            fmtSigned(odds.daoHeartDelta),
            odds.daoHeartDelta >= 0 ? AppColors.jade : AppColors.cinnabar,
          ),
          if (odds.pillBonus > 0)
            row('Catalyst Pill', fmtSigned(odds.pillBonus), AppColors.gold),
          if (odds.toxicityPenalty > 0)
            row('Pill Toxicity', '-${(odds.toxicityPenalty * 100).round()}%',
                AppColors.amber),
          if (odds.injuryPenalty > 0)
            row('Injury Recoil', '-${(odds.injuryPenalty * 100).round()}%',
                AppColors.cinnabar),
          if (odds.crackedPenalty > 0)
            row('Cracked Meridians', '-${(odds.crackedPenalty * 100).round()}%',
                AppColors.cinnabar),
        ],
      ),
    );
  }
}
