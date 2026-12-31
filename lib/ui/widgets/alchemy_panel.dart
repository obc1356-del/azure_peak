/// Spirit-herb refining & pill alchemy workshop with flame control & catalyst odds preview.
library;

import 'package:material_ui/material_ui.dart';

import '../../data/herbs_and_pills_data.dart';
import '../../models/game_state.dart';
import '../../models/item.dart';
import '../../systems/alchemy_system.dart';
import '../../theme/app_theme.dart';
import 'stat_bar.dart';

class AlchemyPanel extends StatefulWidget {
  const AlchemyPanel({
    super.key,
    required this.state,
    required this.onRefine,
    required this.onConsumePill,
  });

  final GameState state;
  final void Function(String recipeId, FlameMode flame, String? catalystId)
      onRefine;
  final void Function(String itemId, PillGrade? grade) onConsumePill;

  @override
  State<AlchemyPanel> createState() => _AlchemyPanelState();
}

class _AlchemyPanelState extends State<AlchemyPanel> {
  String _selectedRecipeId = HerbsAndPillsData.recipes.first.id;
  FlameMode _flameMode = FlameMode.balanced;
  String? _catalystHerbId;

  @override
  Widget build(BuildContext context) {
    final recipe = HerbsAndPillsData.recipeById(_selectedRecipeId) ??
        HerbsAndPillsData.recipes.first;
    final odds = AlchemySystem.previewOdds(
      widget.state,
      recipe,
      flameMode: _flameMode,
      catalystHerbId: _catalystHerbId,
    );
    final canCraft = widget.state.hasIngredients(recipe.ingredients) &&
        widget.state.qi >= recipe.qiCost;
    final herbs = widget.state.inventory.where((i) {
      final d = HerbsAndPillsData.byId(i.itemId);
      return d != null && d.kind == ItemKind.herb && i.quantity > 0;
    }).toList();
    final pills = widget.state.inventory.where((i) {
      final d = HerbsAndPillsData.byId(i.itemId);
      return d != null && d.kind == ItemKind.pill && i.quantity > 0;
    }).toList();

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 700;
        final furnaceCard = _buildFurnaceCard(recipe, odds, canCraft, herbs);
        final recipeList = _buildRecipeList();
        final pillBag = _buildPillBag(pills);

        return SingleChildScrollView(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Alchemy Mastery Header
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      const Icon(Icons.local_fire_department_outlined,
                          color: AppColors.amber, size: 28),
                      const SizedBox(width: 12),
                      Expanded(
                        child: StatBar(
                          label: 'Alchemy Rank ${widget.state.alchemyLevel} · Refined ${widget.state.pillsRefined} pills',
                          value: widget.state.alchemyXp,
                          max: widget.state.nextAlchemyLevelXp,
                          color: AppColors.amber,
                          height: 8,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (wide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 5, child: recipeList),
                    const SizedBox(width: 12),
                    Expanded(flex: 6, child: furnaceCard),
                  ],
                )
              else ...[
                furnaceCard,
                const SizedBox(height: 12),
                recipeList,
              ],
              const SizedBox(height: 14),
              pillBag,
            ],
          ),
        );
      },
    );
  }

  Widget _buildRecipeList() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionHeader(
              title: 'Pill Formulas',
              subtitle: 'Select a recipe to prepare in your cauldron',
            ),
            const SizedBox(height: 10),
            for (final r in HerbsAndPillsData.recipes) ...[
              _recipeRow(r),
              const SizedBox(height: 6),
            ],
          ],
        ),
      ),
    );
  }

  Widget _recipeRow(AlchemyRecipe r) {
    final selected = r.id == _selectedRecipeId;
    final hasMats = widget.state.hasIngredients(r.ingredients);
    final elemColor = AppTheme.elementColor(r.element);

    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => setState(() {
        _selectedRecipeId = r.id;
        _flameMode = r.optimalFlame;
      }),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.jadeSoft.withValues(alpha: 0.7)
              : AppColors.bgDeep,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? AppColors.jade : AppColors.border,
          ),
        ),
        child: Row(
          children: [
            Text(
              r.element.glyph,
              style: TextStyle(
                color: elemColor,
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    r.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                  Text(
                    'Tier ${r.tier} · ${r.qiCost} Qi · Best: ${r.optimalFlame.label}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            TagChip(
              label: hasMats ? 'Ready' : 'Need Herbs',
              color: hasMats ? AppColors.jade : AppColors.textMuted,
              dense: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFurnaceCard(
    AlchemyRecipe recipe,
    AlchemyOdds odds,
    bool canCraft,
    List<InventoryItem> herbs,
  ) {
    final elemColor = AppTheme.elementColor(recipe.element);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                _CauldronGauge(flameMode: _flameMode, color: elemColor),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        recipe.name,
                        style: const TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        recipe.description,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Text(
              'Required Spirit Herbs',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final e in recipe.ingredients.entries)
                  TagChip(
                    label:
                        '${HerbsAndPillsData.byId(e.key)?.name ?? e.key} ${widget.state.getItemQuantity(e.key)}/${e.value}',
                    color: widget.state.getItemQuantity(e.key) >= e.value
                        ? AppColors.jade
                        : AppColors.cinnabar,
                    dense: true,
                  ),
                TagChip(
                  label: 'Qi ${widget.state.qi}/${recipe.qiCost}',
                  color: widget.state.qi >= recipe.qiCost
                      ? AppColors.qiBlue
                      : AppColors.cinnabar,
                  dense: true,
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Text(
              'Flame Control',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final mode in FlameMode.values)
                  ChoiceChip(
                    label: Text(
                      mode == recipe.optimalFlame
                          ? '${mode.label} ★'
                          : mode.label,
                    ),
                    selected: _flameMode == mode,
                    onSelected: (_) => setState(() => _flameMode = mode),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              _flameMode.description,
              style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
            ),
            const SizedBox(height: 12),
            const Text(
              'Optional Catalyst Herb (Boosts odds & synergy)',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                ChoiceChip(
                  label: const Text('None'),
                  selected: _catalystHerbId == null,
                  onSelected: (_) => setState(() => _catalystHerbId = null),
                ),
                for (final h in herbs)
                  ChoiceChip(
                    label: Text(
                      '${HerbsAndPillsData.byId(h.itemId)?.name ?? h.itemId} (${h.quantity})',
                    ),
                    selected: _catalystHerbId == h.itemId,
                    onSelected: (_) => setState(() => _catalystHerbId = h.itemId),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: StatBar(
                    label: 'Success',
                    value: odds.successPercent,
                    max: 100,
                    trailing: '${odds.successPercent}%',
                    color: AppColors.jade,
                    compact: true,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: StatBar(
                    label: 'Supreme',
                    value: odds.supremePercent,
                    max: 100,
                    trailing: '${odds.supremePercent}%',
                    color: AppColors.gold,
                    compact: true,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: StatBar(
                    label: 'Backlash',
                    value: odds.backlashPercent,
                    max: 100,
                    trailing: '${odds.backlashPercent}%',
                    color: AppColors.cinnabar,
                    compact: true,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: canCraft
                  ? () {
                      final cat = _catalystHerbId != null &&
                              widget.state.getItemQuantity(_catalystHerbId!) > 0
                          ? _catalystHerbId
                          : null;
                      widget.onRefine(recipe.id, _flameMode, cat);
                      if (cat != null &&
                          widget.state.getItemQuantity(cat) <= 1) {
                        setState(() => _catalystHerbId = null);
                      }
                    }
                  : null,
              icon: const Icon(Icons.auto_fix_high),
              label: const Text('Refine Pill (2 days)'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPillBag(List<InventoryItem> pills) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionHeader(
              title: 'Elixir Pouch',
              subtitle: 'Consume refined pills directly to cultivate, heal, purge toxicity, or mend vessels',
            ),
            const SizedBox(height: 10),
            if (pills.isEmpty)
              const Text(
                'No refined pills in your pouch yet.',
                style: TextStyle(fontSize: 12.5, color: AppColors.textMuted),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final entry in pills)
                    _pillChip(entry),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _pillChip(InventoryItem entry) {
    final def = HerbsAndPillsData.byId(entry.itemId);
    if (def == null) return const SizedBox.shrink();
    final grade = entry.grade ?? PillGrade.standard;
    final gradeColor = AppTheme.gradeColor(grade);
    final canUseDirect = def.breakthroughBonus == 0 || def.cultivationGain > 0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.bgDeep,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: gradeColor.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${grade.label} ${def.name} ×${entry.quantity}',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: gradeColor,
                  ),
                ),
                Text(
                  def.description,
                  style: const TextStyle(fontSize: 10.5, color: AppColors.textMuted),
                ),
              ],
            ),
          ),
          if (canUseDirect) ...[
            const SizedBox(width: 10),
            FilledButton.tonal(
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 34),
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
              onPressed: () => widget.onConsumePill(entry.itemId, entry.grade),
              child: const Text('Take'),
            ),
          ],
        ],
      ),
    );
  }
}

class _CauldronGauge extends StatelessWidget {
  const _CauldronGauge({required this.flameMode, required this.color});

  final FlameMode flameMode;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final heatColor = switch (flameMode) {
      FlameMode.gentle => AppColors.qiBlue,
      FlameMode.balanced => AppColors.amber,
      FlameMode.fierce => AppColors.cinnabar,
    };
    return SizedBox(
      width: 58,
      height: 58,
      child: CustomPaint(
        painter: _CauldronPainter(heatColor: heatColor, accent: color),
      ),
    );
  }
}

class _CauldronPainter extends CustomPainter {
  _CauldronPainter({required this.heatColor, required this.accent});

  final Color heatColor;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final glow = Paint()
      ..color = heatColor.withValues(alpha: 0.25)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawCircle(Offset(w * 0.5, h * 0.72), w * 0.28, glow);

    final body = Paint()
      ..color = AppColors.bgCardElevated
      ..style = PaintingStyle.fill;
    final stroke = Paint()
      ..color = accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;

    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.18, h * 0.28, w * 0.64, h * 0.44),
      Radius.circular(w * 0.20),
    );
    canvas.drawRRect(rect, body);
    canvas.drawRRect(rect, stroke);

    // Lid rim
    canvas.drawLine(
      Offset(w * 0.24, h * 0.26),
      Offset(w * 0.76, h * 0.26),
      stroke..strokeWidth = 2.5,
    );

    // Flame triangle below cauldron
    final flame = Path()
      ..moveTo(w * 0.36, h * 0.86)
      ..quadraticBezierTo(w * 0.50, h * 0.68, w * 0.64, h * 0.86)
      ..close();
    canvas.drawPath(flame, Paint()..color = heatColor);
  }

  @override
  bool shouldRepaint(covariant _CauldronPainter oldDelegate) =>
      oldDelegate.heatColor != heatColor || oldDelegate.accent != accent;
}
