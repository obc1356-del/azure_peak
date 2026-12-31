/// Character sheet, technique loadout manager, inventory, and realm progression summary.
library;

import 'package:material_ui/material_ui.dart';

import '../../data/herbs_and_pills_data.dart';
import '../../data/realms_data.dart';
import '../../data/techniques_data.dart';
import '../../models/game_state.dart';
import '../../models/item.dart';
import '../../theme/app_theme.dart';
import '../widgets/stat_bar.dart';

class CharacterView extends StatelessWidget {
  const CharacterView({
    super.key,
    required this.state,
    required this.onToggleEquipTechnique,
    required this.onSellItem,
    required this.onReturnTitle,
    this.onOpenSandbox,
  });

  final GameState state;
  final ValueChanged<String> onToggleEquipTechnique;
  final void Function(String itemId, PillGrade? grade) onSellItem;
  final VoidCallback onReturnTitle;
  final VoidCallback? onOpenSandbox;

  @override
  Widget build(BuildContext context) {
    final elemColor = AppTheme.elementColor(state.affinity);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              state.name,
                              style: const TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              '${state.origin.title} · ${state.realmStage.displayName}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TagChip(
                        label: '${state.affinity.glyph} ${state.affinity.label}',
                        color: elemColor,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 14,
                    runSpacing: 8,
                    children: [
                      _stat('Max HP', '${state.maxHp}'),
                      _stat('Max Qi', '${state.maxQi}'),
                      _stat('Attack', '${state.attack}'),
                      _stat('Defense', '${state.defense}'),
                      _stat('Speed', '${state.speed}'),
                      _stat('Breakthroughs',
                          '${state.breakthroughsSucceeded}/${state.breakthroughsAttempted}'),
                      _stat('Battles Won', '${state.battlesWon}'),
                      _stat('Herbs Gathered', '${state.herbsForaged}'),
                      _stat('Pills Refined', '${state.pillsRefined}'),
                    ],
                  ),
                  const SizedBox(height: 12),
                  StatBar(
                    label: 'Realm Ladder Progress',
                    value: state.realmIndex + 1,
                    max: RealmsData.all.length,
                    trailing:
                        '${state.realmIndex + 1} / ${RealmsData.all.length}',
                    color: AppColors.gold,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Equipped Techniques
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionHeader(
                    title: 'Equipped Combat Techniques',
                    subtitle:
                        'Select up to 4 techniques (${state.equippedTechniqueIds.length}/4 active)',
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final id in state.learnedTechniqueIds) _techChip(id),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Full Inventory
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionHeader(
                    title: 'Spatial Pouch (Inventory)',
                    subtitle: 'Sell surplus herbs or pills for Spirit Stones',
                  ),
                  const SizedBox(height: 10),
                  if (state.inventory.isEmpty)
                    const Text(
                      'Your spatial pouch is empty.',
                      style: TextStyle(color: AppColors.textMuted),
                    )
                  else
                    for (final entry in state.inventory) _inventoryRow(entry),
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 8,
            runSpacing: 8,
            children: [
              if (onOpenSandbox != null)
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: state.sandboxMode
                        ? AppColors.gold
                        : AppColors.textSecondary,
                    side: BorderSide(
                      color: state.sandboxMode
                          ? AppColors.gold.withValues(alpha: 0.65)
                          : AppColors.border,
                    ),
                  ),
                  onPressed: onOpenSandbox,
                  icon: const Icon(Icons.tune_rounded, size: 17),
                  label: Text(
                    state.sandboxMode ? 'Sandbox (ON)' : 'Sandbox / Cheats',
                  ),
                ),
              OutlinedButton.icon(
                onPressed: onReturnTitle,
                icon: const Icon(Icons.logout_outlined, size: 17),
                label: const Text('Title Screen'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _stat(String label, String value) => SizedBox(
        width: 112,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
            ),
            Text(
              value,
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      );

  Widget _techChip(String id) {
    final tech = TechniquesData.byId(id);
    if (tech == null) return const SizedBox.shrink();
    final equipped = state.equippedTechniqueIds.contains(id);
    return FilterChip(
      selected: equipped,
      label: Text('${tech.element.glyph} ${tech.name} (${tech.qiCost} Qi)'),
      onSelected: (_) => onToggleEquipTechnique(id),
    );
  }

  Widget _inventoryRow(InventoryItem entry) {
    final def = HerbsAndPillsData.byId(entry.itemId);
    if (def == null) return const SizedBox.shrink();
    final grade = entry.grade;
    final title = grade == null ? def.name : '${grade.label} ${def.name}';
    final color = grade == null ? AppColors.textPrimary : AppTheme.gradeColor(grade);
    final sellPrice = grade == null
        ? def.sellPrice
        : (def.sellPrice * grade.effectScale).round();

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.bgDeep,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Text(
            def.element.glyph,
            style: TextStyle(
              color: AppTheme.elementColor(def.element),
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$title  ×${entry.quantity}',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                    color: color,
                  ),
                ),
                Text(
                  def.description,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: () => onSellItem(entry.itemId, entry.grade),
            child: Text('Sell +$sellPrice'),
          ),
        ],
      ),
    );
  }
}
