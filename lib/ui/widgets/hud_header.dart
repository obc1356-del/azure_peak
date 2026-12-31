/// Compact responsive cultivator status header for desktop & Samsung A17 mobile.
library;

import 'package:material_ui/material_ui.dart';

import '../../models/game_state.dart';
import '../../theme/app_theme.dart';
import 'stat_bar.dart';

class HudHeader extends StatelessWidget {
  const HudHeader({
    super.key,
    required this.state,
    required this.compact,
    required this.onQuickSave,
  });

  final GameState state;
  final bool compact;
  final VoidCallback onQuickSave;

  @override
  Widget build(BuildContext context) {
    final elemColor = AppTheme.elementColor(state.affinity);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 12 : 18,
        vertical: compact ? 10 : 12,
      ),
      decoration: const BoxDecoration(
        color: AppColors.bgSurface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: compact ? _buildCompact(elemColor) : _buildWide(elemColor),
    );
  }

  Widget _buildWide(Color elemColor) {
    return Row(
      children: [
        _realmEmblem(elemColor),
        const SizedBox(width: 14),
        Expanded(
          flex: 3,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      state.name,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  TagChip(
                    label: state.realmStage.displayName,
                    color: AppColors.gold,
                    dense: true,
                  ),
                  const SizedBox(width: 6),
                  TagChip(
                    label: '${state.affinity.glyph} ${state.affinity.label}',
                    color: elemColor,
                    dense: true,
                  ),
                  if (state.injuryTurns > 0) ...[
                    const SizedBox(width: 6),
                    TagChip(
                      label: 'Injured (${state.injuryTurns}d)',
                      color: AppColors.cinnabar,
                      dense: true,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 3),
              Text(
                '${state.calendarDate}  ·  Age ${state.ageYears}/${state.maxLifespanYears} yrs  ·  Power ${state.combatPower}',
                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          flex: 2,
          child: StatBar(
            label: 'HP',
            value: state.hp,
            max: state.maxHp,
            color: AppColors.cinnabar,
            height: 7,
            compact: true,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          flex: 2,
          child: StatBar(
            label: 'Qi',
            value: state.qi,
            max: state.maxQi,
            color: AppColors.qiBlue,
            height: 7,
            compact: true,
          ),
        ),
        const SizedBox(width: 16),
        _stonesChip(),
        const SizedBox(width: 10),
        IconButton.outlined(
          tooltip: 'Quick Save',
          onPressed: onQuickSave,
          icon: const Icon(Icons.save_outlined, size: 19),
        ),
      ],
    );
  }

  Widget _buildCompact(Color elemColor) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            _realmEmblem(elemColor, size: 34),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          state.name,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      TagChip(
                        label: state.realmStage.shortName,
                        color: AppColors.gold,
                        dense: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Y${(state.day ~/ 360) + 1} M${((state.day % 360) ~/ 30) + 1} D${(state.day % 30) + 1} · Age ${state.ageYears}/${state.maxLifespanYears}',
                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            _stonesChip(dense: true),
            const SizedBox(width: 4),
            IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: 'Quick Save',
              onPressed: onQuickSave,
              icon: const Icon(Icons.save_outlined, size: 20, color: AppColors.jade),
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
                height: 6,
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
                height: 6,
                compact: true,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _realmEmblem(Color elemColor, {double size = 40}) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.goldSoft,
        border: Border.all(color: AppColors.gold.withValues(alpha: 0.7), width: 1.5),
      ),
      child: Text(
        state.realmStage.major.glyph.characters.first,
        style: TextStyle(
          color: AppColors.gold,
          fontSize: size * 0.44,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _stonesChip({bool dense = false}) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: dense ? 8 : 10, vertical: dense ? 4 : 6),
      decoration: BoxDecoration(
        color: AppColors.goldSoft,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.gold.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.diamond_outlined, size: dense ? 13 : 15, color: AppColors.gold),
          const SizedBox(width: 4),
          Text(
            '${state.spiritStones}',
            style: TextStyle(
              color: AppColors.gold,
              fontSize: dense ? 11.5 : 13,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
