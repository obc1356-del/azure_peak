/// Qi & Eight-Meridian management view combining interactive diagram & vessel actions.
library;

import 'package:material_ui/material_ui.dart';

import '../../data/meridians_data.dart';
import '../../models/game_state.dart';
import '../../models/meridian.dart';
import '../../theme/app_theme.dart';
import '../widgets/meridian_canvas.dart';
import '../widgets/stat_bar.dart';

class MeridiansView extends StatefulWidget {
  const MeridiansView({
    super.key,
    required this.state,
    required this.onUnblock,
    required this.onCirculate,
    required this.onCleanse,
  });

  final GameState state;
  final ValueChanged<String> onUnblock;
  final ValueChanged<String> onCirculate;
  final VoidCallback onCleanse;

  @override
  State<MeridiansView> createState() => _MeridiansViewState();
}

class _MeridiansViewState extends State<MeridiansView> {
  String _selectedId = MeridiansData.all.first.id;

  @override
  Widget build(BuildContext context) {
    final def = MeridiansData.byId(_selectedId) ?? MeridiansData.all.first;
    final mState = widget.state.meridianById(def.id);
    final pairDef = MeridiansData.byId(def.pairId);
    final elemColor = AppTheme.elementColor(def.element);

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 680;
        final diagramCard = Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionHeader(
                  title: 'Eight Extraordinary Vessels',
                  subtitle:
                      '${widget.state.openMeridianCount}/8 Open · ${widget.state.harmonizedMeridianCount} Harmonized',
                  trailing: OutlinedButton.icon(
                    onPressed: widget.onCleanse,
                    icon: const Icon(Icons.spa_outlined, size: 16),
                    label: const Text('Purge'),
                  ),
                ),
                const SizedBox(height: 10),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 360),
                  child: Center(
                    child: MeridianCanvas(
                      state: widget.state,
                      selectedId: _selectedId,
                      onSelect: (id) => setState(() => _selectedId = id),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const Wrap(
                  spacing: 10,
                  runSpacing: 4,
                  alignment: WrapAlignment.center,
                  children: [
                    TagChip(label: 'Gold: Harmonized', color: AppColors.gold, dense: true),
                    TagChip(label: 'Jade: Open', color: AppColors.jade, dense: true),
                    TagChip(label: 'Amber: Blocked', color: AppColors.amber, dense: true),
                    TagChip(label: 'Red: Cracked', color: AppColors.cinnabar, dense: true),
                  ],
                ),
              ],
            ),
          ),
        );

        final detailCard = _buildInspector(def, mState, pairDef, elemColor);

        return SingleChildScrollView(
          padding: const EdgeInsets.all(14),
          child: wide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 5, child: diagramCard),
                    const SizedBox(width: 12),
                    Expanded(flex: 5, child: detailCard),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    diagramCard,
                    const SizedBox(height: 12),
                    detailCard,
                  ],
                ),
        );
      },
    );
  }

  Widget _buildInspector(
    MeridianDefinition def,
    MeridianState mState,
    MeridianDefinition? pairDef,
    Color elemColor,
  ) {
    final circulateCost = 18 + mState.flowLevel * 12;
    final canRealm = widget.state.realmIndex >= def.minRealmIndex;
    final canOpen = !mState.isUsable &&
        canRealm &&
        widget.state.qi >= def.unblockCostQi &&
        widget.state.spiritStones >= def.unblockCostStones;
    final canCirculate = mState.isUsable && widget.state.qi >= circulateCost;
    final statusColor = switch (mState.condition) {
      MeridianCondition.harmonized => AppColors.gold,
      MeridianCondition.open => AppColors.jade,
      MeridianCondition.cracked => AppColors.cinnabar,
      MeridianCondition.blocked => AppColors.amber,
      MeridianCondition.sealed => AppColors.textMuted,
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  def.element.glyph,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: elemColor,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${def.name} — ${def.title}',
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Pair: ${pairDef?.name ?? def.pairId}  ·  ${def.element.label}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                TagChip(
                  label: mState.condition.label,
                  color: statusColor,
                  dense: true,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              def.description,
              style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            StatBar(
              label: 'Channel Purity',
              value: mState.purity,
              max: 100,
              trailing: '${mState.purity.round()}%',
              color: mState.purity >= 80
                  ? AppColors.gold
                  : (mState.purity >= 55 ? AppColors.jade : AppColors.amber),
            ),
            const SizedBox(height: 8),
            StatBar(
              label: 'Flow Refinement',
              value: mState.flowLevel,
              max: 5,
              trailing: 'Lv. ${mState.flowLevel} / 5',
              color: AppColors.qiBlue,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (def.maxHpBonus > 0)
                  TagChip(label: '+${def.maxHpBonus} HP base', color: AppColors.cinnabar, dense: true),
                if (def.maxQiBonus > 0)
                  TagChip(label: '+${def.maxQiBonus} Qi base', color: AppColors.qiBlue, dense: true),
                if (def.attackBonus > 0)
                  TagChip(label: '+${def.attackBonus} ATK base', color: AppColors.amber, dense: true),
                if (def.defenseBonus > 0)
                  TagChip(label: '+${def.defenseBonus} DEF base', color: AppColors.jade, dense: true),
                TagChip(
                  label: '+${(def.breakthroughBonus * 100).toStringAsFixed(1)}% Break.',
                  color: AppColors.gold,
                  dense: true,
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (!mState.isUsable) ...[
              Text(
                canRealm
                    ? 'Unlock cost: ${def.unblockCostQi} Qi · ${def.unblockCostStones} Spirit Stones (3 days)'
                    : 'Requires realm stage ${def.minRealmIndex + 1} or higher to open.',
                style: TextStyle(
                  fontSize: 12,
                  color: canRealm ? AppColors.textSecondary : AppColors.cinnabar,
                ),
              ),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: canOpen ? () => widget.onUnblock(def.id) : null,
                icon: const Icon(Icons.lock_open_outlined, size: 18),
                label: Text('Open ${def.name} Vessel'),
              ),
            ] else ...[
              Text(
                'Raise both paired vessels to ≥80% purity to unlock Harmonized resonance (+25% bonus).',
                style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
              ),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed:
                    canCirculate ? () => widget.onCirculate(def.id) : null,
                icon: const Icon(Icons.waves, size: 18),
                label: Text('Circulate Qi ($circulateCost Qi · 2d)'),
              ),
            ],
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 10),
            const Text(
              'All Vessels',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final item in MeridiansData.all)
                  ChoiceChip(
                    label: Text(item.name),
                    selected: _selectedId == item.id,
                    onSelected: (_) => setState(() => _selectedId = item.id),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
