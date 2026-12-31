/// Ink-wash mountain landing screen with New Cultivator creation & Continue support.
library;

import 'package:material_ui/material_ui.dart';

import '../../models/game_state.dart';
import '../../theme/app_theme.dart';
import '../widgets/stat_bar.dart';

class TitleScreen extends StatefulWidget {
  const TitleScreen({
    super.key,
    required this.latestSave,
    required this.onContinue,
    required this.onStartNew,
    required this.onOpenLoad,
  });

  final GameState? latestSave;
  final VoidCallback onContinue;
  final void Function(String name, OriginBackground origin) onStartNew;
  final VoidCallback onOpenLoad;

  @override
  State<TitleScreen> createState() => _TitleScreenState();
}

class _TitleScreenState extends State<TitleScreen> {
  final TextEditingController _nameController =
      TextEditingController(text: 'Lin Feng');
  OriginBackground _origin = OriginBackground.herbGatherer;
  bool _creatingNew = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final save = widget.latestSave;

    return Scaffold(
      backgroundColor: AppColors.bgDeep,
      body: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(painter: _MountainWashPainter()),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Center(
                        child: Text(
                          '青峰道途',
                          style: TextStyle(
                            fontSize: 34,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 8,
                            color: AppColors.gold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Center(
                        child: Text(
                          'AZURE PEAK',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 5,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Center(
                        child: Text(
                          'Dao of Nine Heavens · Xianxia Cultivation RPG',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      if (!_creatingNew) ...[
                        if (save != null) ...[
                          Card(
                            color: AppColors.bgCard.withValues(alpha: 0.92),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(Icons.auto_awesome,
                                          color: AppColors.gold, size: 18),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          save.name,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 16,
                                          ),
                                        ),
                                      ),
                                      TagChip(
                                        label: save.realmStage.displayName,
                                        color: AppColors.gold,
                                        dense: true,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    '${save.calendarDate} · ${save.spiritStones} Spirit Stones · ${save.battlesWon} Victories',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  FilledButton.icon(
                                    style: FilledButton.styleFrom(
                                      minimumSize: const Size.fromHeight(48),
                                    ),
                                    onPressed: widget.onContinue,
                                    icon: const Icon(Icons.play_arrow),
                                    label: const Text('Continue Cultivation'),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(48),
                            backgroundColor:
                                save == null ? AppColors.jade : AppColors.bgCardElevated,
                            foregroundColor: save == null
                                ? const Color(0xFF091612)
                                : AppColors.textPrimary,
                          ),
                          onPressed: () => setState(() => _creatingNew = true),
                          icon: const Icon(Icons.person_add_alt_1_outlined),
                          label: const Text('Begin New Dao'),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(46),
                          ),
                          onPressed: widget.onOpenLoad,
                          icon: const Icon(Icons.folder_open_outlined),
                          label: const Text('Load Jade Slip'),
                        ),
                      ] else ...[
                        Card(
                          color: AppColors.bgCard.withValues(alpha: 0.95),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const Text(
                                  'Forge Your Cultivator',
                                  style: TextStyle(
                                    fontSize: 16.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                TextField(
                                  controller: _nameController,
                                  maxLength: 22,
                                  decoration: const InputDecoration(
                                    labelText: 'Daoist Name',
                                    border: OutlineInputBorder(),
                                    counterText: '',
                                  ),
                                ),
                                const SizedBox(height: 14),
                                const Text(
                                  'Origin Background',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                for (final o in OriginBackground.values) ...[
                                  _originCard(o),
                                  const SizedBox(height: 8),
                                ],
                                const SizedBox(height: 8),
                                Wrap(
                                  alignment: WrapAlignment.spaceBetween,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    TextButton(
                                      onPressed: () =>
                                          setState(() => _creatingNew = false),
                                      child: const Text('Back'),
                                    ),
                                    FilledButton.icon(
                                      onPressed: () => widget.onStartNew(
                                        _nameController.text,
                                        _origin,
                                      ),
                                      icon: const Icon(Icons.auto_awesome, size: 18),
                                      label: const Text('Begin Journey'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _originCard(OriginBackground o) {
    final selected = _origin == o;
    final elemColor = AppTheme.elementColor(o.affinity);
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => setState(() => _origin = o),
      child: Container(
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.jadeSoft.withValues(alpha: 0.72)
              : AppColors.bgDeep,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? AppColors.jade : AppColors.border,
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: elemColor.withValues(alpha: 0.16),
                border: Border.all(color: elemColor.withValues(alpha: 0.55)),
              ),
              child: Text(
                o.affinity.glyph,
                style: TextStyle(color: elemColor, fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    o.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
                  ),
                  Text(
                    o.description,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MountainWashPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Sky ink gradient
    final bg = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF101923),
          Color(0xFF0D141B),
          Color(0xFF0B1015),
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), bg);

    // Subtle moon halo
    final moonCenter = Offset(w * 0.72, h * 0.22);
    canvas.drawCircle(
      moonCenter,
      90,
      Paint()
        ..color = AppColors.gold.withValues(alpha: 0.06)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 40),
    );
    canvas.drawCircle(
      moonCenter,
      36,
      Paint()..color = AppColors.gold.withValues(alpha: 0.14),
    );

    // Distant ridge
    final far = Path()
      ..moveTo(0, h * 0.72)
      ..lineTo(w * 0.18, h * 0.56)
      ..lineTo(w * 0.36, h * 0.66)
      ..lineTo(w * 0.58, h * 0.46)
      ..lineTo(w * 0.79, h * 0.60)
      ..lineTo(w, h * 0.50)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(far, Paint()..color = const Color(0xFF14212B));

    // Mid jade-mist ridge
    final mid = Path()
      ..moveTo(0, h * 0.82)
      ..lineTo(w * 0.24, h * 0.67)
      ..lineTo(w * 0.46, h * 0.76)
      ..lineTo(w * 0.70, h * 0.62)
      ..lineTo(w, h * 0.73)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(mid, Paint()..color = const Color(0xFF111C24));

    // Near silhouette
    final near = Path()
      ..moveTo(0, h * 0.90)
      ..quadraticBezierTo(w * 0.25, h * 0.80, w * 0.52, h * 0.88)
      ..quadraticBezierTo(w * 0.78, h * 0.95, w, h * 0.84)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(near, Paint()..color = const Color(0xFF0A0F14));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
