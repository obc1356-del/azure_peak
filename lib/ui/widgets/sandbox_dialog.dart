/// Minimalistic Sandbox & Cheat Menu dialog tuned for Desktop and Samsung Galaxy A17.
library;

import 'package:material_ui/material_ui.dart';

import '../../data/realms_data.dart';
import '../../models/game_state.dart';
import '../../theme/app_theme.dart';
import 'stat_bar.dart';

class SandboxDialog extends StatelessWidget {
  const SandboxDialog({
    super.key,
    required this.state,
    required this.onToggleSandbox,
    required this.onAddStones,
    required this.onRestoreVitals,
    required this.onFillCultivation,
    required this.onPurgeDebuffs,
    required this.onInstantBreakthrough,
    required this.onSetRealm,
    required this.onHarmonizeMeridians,
    required this.onGrantItems,
    required this.onUnlockTechniques,
    required this.onWinBattle,
  });

  final GameState state;
  final VoidCallback onToggleSandbox;
  final ValueChanged<int> onAddStones;
  final VoidCallback onRestoreVitals;
  final VoidCallback onFillCultivation;
  final VoidCallback onPurgeDebuffs;
  final VoidCallback onInstantBreakthrough;
  final ValueChanged<int> onSetRealm;
  final VoidCallback onHarmonizeMeridians;
  final VoidCallback onGrantItems;
  final VoidCallback onUnlockTechniques;
  final VoidCallback onWinBattle;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.tune_rounded, color: AppColors.gold, size: 21),
          const SizedBox(width: 8),
          const Expanded(child: Text('Sandbox / Dao Decree')),
          if (state.sandboxMode)
            const TagChip(label: 'ON', color: AppColors.gold, dense: true),
        ],
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Sandbox Mode',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
                subtitle: const Text(
                  'Infinite Qi + no breakthrough or alchemy backlash.',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
                activeThumbColor: AppColors.gold,
                value: state.sandboxMode,
                onChanged: (_) => onToggleSandbox(),
              ),
              const Divider(height: 16),
              const Text(
                'Resources',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => onAddStones(500),
                    icon: const Icon(Icons.diamond_outlined, size: 16),
                    label: const Text('+500 Stones'),
                  ),
                  OutlinedButton.icon(
                    onPressed: onRestoreVitals,
                    icon: const Icon(Icons.favorite_outline, size: 16),
                    label: const Text('Full HP / Qi'),
                  ),
                  OutlinedButton.icon(
                    onPressed: onFillCultivation,
                    icon: const Icon(Icons.battery_charging_full, size: 16),
                    label: const Text('Fill Cult. Qi'),
                  ),
                  OutlinedButton.icon(
                    onPressed: onPurgeDebuffs,
                    icon: const Icon(Icons.spa_outlined, size: 16),
                    label: const Text('Purge & Calm'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Text(
                'Progression',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.tonalIcon(
                    onPressed: onInstantBreakthrough,
                    icon: const Icon(Icons.bolt, size: 16),
                    label: const Text('Instant Breakthrough'),
                  ),
                  OutlinedButton.icon(
                    onPressed: onHarmonizeMeridians,
                    icon: const Icon(Icons.hub_outlined, size: 16),
                    label: const Text('Harmonize 8 Vessels'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<int>(
                initialValue: state.realmIndex,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Set Realm Stage',
                  border: OutlineInputBorder(),
                  contentPadding:
                      EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
                items: [
                  for (final stage in RealmsData.all)
                    DropdownMenuItem<int>(
                      value: stage.index,
                      child: Text(
                        '${stage.index + 1}. ${stage.displayName}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (val) {
                  if (val != null) onSetRealm(val);
                },
              ),
              const SizedBox(height: 14),
              const Text(
                'Items & Combat',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: onGrantItems,
                    icon: const Icon(Icons.inventory_2_outlined, size: 16),
                    label: const Text('+5 All Herbs/Pills'),
                  ),
                  OutlinedButton.icon(
                    onPressed: onUnlockTechniques,
                    icon: const Icon(Icons.auto_stories_outlined, size: 16),
                    label: const Text('All Techniques'),
                  ),
                  if (state.activeCombat != null)
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.gold,
                        foregroundColor: const Color(0xFF1A1408),
                      ),
                      onPressed: () {
                        onWinBattle();
                        Navigator.of(context).pop();
                      },
                      icon: const Icon(Icons.emoji_events_outlined, size: 16),
                      label: const Text('Win Battle'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
    );
  }
}
