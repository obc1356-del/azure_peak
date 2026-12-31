/// World exploration screen: regions, foraging, battles, random encounters, market, and manuals.
library;

import 'package:material_ui/material_ui.dart';

import '../../data/herbs_and_pills_data.dart';
import '../../data/locations_and_enemies_data.dart';
import '../../data/techniques_data.dart';
import '../../models/combat.dart';
import '../../models/game_state.dart';
import '../../models/item.dart';
import '../../models/technique.dart';
import '../../theme/app_theme.dart';
import '../widgets/stat_bar.dart';

class ExploreView extends StatelessWidget {
  const ExploreView({
    super.key,
    required this.state,
    required this.onTravel,
    required this.onForage,
    required this.onSeekBattle,
    required this.onWander,
    required this.onResolveEncounter,
    required this.onBuyItem,
    required this.onLearnTechnique,
  });

  final GameState state;
  final ValueChanged<String> onTravel;
  final VoidCallback onForage;
  final ValueChanged<bool> onSeekBattle;
  final VoidCallback onWander;
  final ValueChanged<String> onResolveEncounter;
  final ValueChanged<String> onBuyItem;
  final ValueChanged<String> onLearnTechnique;

  @override
  Widget build(BuildContext context) {
    final loc = LocationsAndEnemiesData.locationById(state.currentLocationId);
    final encounter = state.activeEncounter;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (encounter != null) ...[
            _encounterCard(encounter),
            const SizedBox(height: 12),
          ],

          // Active Region Action Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.landscape_outlined,
                          color: AppColors.jade, size: 22),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          loc.name,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      TagChip(
                        label: 'Tier ${loc.tier}',
                        color: AppColors.gold,
                        dense: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    loc.description,
                    style: const TextStyle(
                        fontSize: 12.5, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        onPressed: onForage,
                        icon: const Icon(Icons.eco_outlined, size: 18),
                        label: Text('Forage Herbs (${loc.forageDays}d)'),
                      ),
                      FilledButton.tonalIcon(
                        onPressed: () => onSeekBattle(false),
                        icon: const Icon(Icons.sports_kabaddi_outlined, size: 18),
                        label: const Text('Seek Battle'),
                      ),
                      OutlinedButton.icon(
                        onPressed: onWander,
                        icon: const Icon(Icons.explore_outlined, size: 18),
                        label: const Text('Wander (3d)'),
                      ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.gold,
                          side: BorderSide(
                            color: AppColors.gold.withValues(alpha: 0.6),
                          ),
                        ),
                        onPressed: () => onSeekBattle(true),
                        icon: const Icon(Icons.local_fire_department_outlined,
                            size: 18),
                        label: Text(
                          state.defeatedBossIds.contains(loc.bossId)
                              ? 'Rematch Boss'
                              : 'Challenge Boss',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Regions List
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionHeader(
                    title: 'Cultivation Regions',
                    subtitle: 'Higher realms unlock denser ambient qi and rarer spirit herbs',
                  ),
                  const SizedBox(height: 10),
                  for (final region in LocationsAndEnemiesData.locations) ...[
                    _regionTile(region),
                    const SizedBox(height: 8),
                  ],
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Sect Pavilion & Market
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionHeader(
                    title: 'Technique Manuals',
                    subtitle: 'Expand your Five-Element combat arsenal',
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final tech in TechniquesData.all)
                        if (tech.price > 0) _manualTile(tech),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Divider(height: 1),
                  const SizedBox(height: 12),
                  const SectionHeader(
                    title: 'Spirit Market',
                    subtitle: 'Buy herbs or finished pills using Spirit Stones',
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final item in HerbsAndPillsData.items)
                        if (item.tier <= (state.realmIndex ~/ 4) + 2)
                          _marketTile(item),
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

  Widget _encounterCard(ActiveEncounter enc) {
    return Card(
      color: AppColors.bgCardElevated,
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.auto_stories_outlined,
                    color: AppColors.gold, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    enc.title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.gold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              enc.body,
              style: const TextStyle(fontSize: 13, height: 1.45),
            ),
            const SizedBox(height: 12),
            for (final choice in enc.choices) ...[
              InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => onResolveEncounter(choice.id),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  margin: const EdgeInsets.only(bottom: 7),
                  decoration: BoxDecoration(
                    color: AppColors.bgDeep,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.borderHighlight),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              choice.label,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                            Text(
                              choice.detail,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (choice.riskLabel != null)
                        TagChip(
                          label: choice.riskLabel!,
                          color: AppColors.amber,
                          dense: true,
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _regionTile(LocationDefinition region) {
    final current = region.id == state.currentLocationId;
    final unlocked = state.realmIndex >= region.minRealmIndex;
    final bossDefeated = state.defeatedBossIds.contains(region.bossId);

    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: current
            ? AppColors.jadeSoft.withValues(alpha: 0.6)
            : AppColors.bgDeep,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: current ? AppColors.jade : AppColors.border,
        ),
      ),
      child: Row(
        children: [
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
                      region.name,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: unlocked
                            ? AppColors.textPrimary
                            : AppColors.textMuted,
                      ),
                    ),
                    TagChip(
                      label: 'Qi ×${region.ambientQiMultiplier.toStringAsFixed(2)}',
                      color: AppColors.qiBlue,
                      dense: true,
                    ),
                    if (bossDefeated)
                      const TagChip(
                        label: 'Cleared',
                        color: AppColors.gold,
                        dense: true,
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  unlocked
                      ? region.subtitle
                      : 'Requires realm stage ${region.minRealmIndex + 1}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (current)
            const TagChip(label: 'Here', color: AppColors.jade, dense: true)
          else
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 36),
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              onPressed: unlocked ? () => onTravel(region.id) : null,
              child: const Text('Travel'),
            ),
        ],
      ),
    );
  }

  Widget _manualTile(TechniqueDefinition tech) {
    final learned = state.learnedTechniqueIds.contains(tech.id);
    final unlocked = state.realmIndex >= tech.minRealmIndex;
    final canBuy = !learned && unlocked && state.spiritStones >= tech.price;
    final elemColor = AppTheme.elementColor(tech.element);

    return Container(
      width: 245,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.bgDeep,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: learned ? AppColors.jade.withValues(alpha: 0.5) : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                tech.element.glyph,
                style: TextStyle(color: elemColor, fontWeight: FontWeight.w700),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  tech.name,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            tech.description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  learned ? 'Learned' : '${tech.price} Stones',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: learned ? AppColors.jade : AppColors.gold,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (!learned)
                FilledButton.tonal(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 32),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  onPressed: canBuy ? () => onLearnTechnique(tech.id) : null,
                  child: Text(unlocked ? 'Buy' : 'Locked'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _marketTile(ItemDefinition item) {
    final canBuy = state.spiritStones >= item.buyPrice;
    final elemColor = AppTheme.elementColor(item.element);
    return Container(
      width: 215,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.bgDeep,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Text(
            item.element.glyph,
            style: TextStyle(color: elemColor, fontWeight: FontWeight.w700),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                ),
                Text(
                  '${item.kind.label} · ${item.buyPrice} Stones',
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: 'Buy ${item.name}',
            onPressed: canBuy ? () => onBuyItem(item.id) : null,
            icon: Icon(
              Icons.add_shopping_cart_outlined,
              size: 18,
              color: canBuy ? AppColors.gold : AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
