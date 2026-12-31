/// Interactive Eight-Meridian energy circuit diagram using CustomPainter.
library;

import 'package:material_ui/material_ui.dart';

import '../../data/meridians_data.dart';
import '../../models/game_state.dart';
import '../../models/meridian.dart';
import '../../theme/app_theme.dart';

class MeridianCanvas extends StatelessWidget {
  const MeridianCanvas({
    super.key,
    required this.state,
    required this.selectedId,
    required this.onSelect,
  });

  final GameState state;
  final String selectedId;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 0.92,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.bgDeep,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            final h = constraints.maxHeight;
            return Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _MeridianSchematicPainter(
                      state: state,
                      selectedId: selectedId,
                    ),
                  ),
                ),
                for (final def in MeridiansData.all)
                  Positioned(
                    left: def.nx * w - 26,
                    top: def.ny * h - 26,
                    width: 52,
                    height: 52,
                    child: _MeridianNodeButton(
                      def: def,
                      mState: state.meridianById(def.id),
                      selected: selectedId == def.id,
                      onTap: () => onSelect(def.id),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _MeridianNodeButton extends StatelessWidget {
  const _MeridianNodeButton({
    required this.def,
    required this.mState,
    required this.selected,
    required this.onTap,
  });

  final MeridianDefinition def;
  final MeridianState mState;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = switch (mState.condition) {
      MeridianCondition.harmonized => AppColors.gold,
      MeridianCondition.open => AppColors.jade,
      MeridianCondition.cracked => AppColors.cinnabar,
      MeridianCondition.blocked => AppColors.amber,
      MeridianCondition.sealed => AppColors.textMuted,
    };

    return Tooltip(
      message: '${def.name} · ${mState.condition.label}',
      child: InkResponse(
        radius: 26,
        onTap: onTap,
        child: Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: selected ? 44 : 38,
            height: selected ? 44 : 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: mState.isUsable
                  ? color.withValues(alpha: 0.24)
                  : AppColors.bgCard,
              border: Border.all(
                color: selected ? AppColors.textPrimary : color,
                width: selected ? 2.4 : 1.7,
              ),
              boxShadow: mState.isUsable
                  ? [
                      BoxShadow(
                        color: color.withValues(alpha: selected ? 0.50 : 0.28),
                        blurRadius: selected ? 14 : 8,
                      ),
                    ]
                  : null,
            ),
            alignment: Alignment.center,
            child: Text(
              def.name.length > 3 ? def.name.substring(0, 3) : def.name,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: mState.isUsable ? color : AppColors.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MeridianSchematicPainter extends CustomPainter {
  _MeridianSchematicPainter({
    required this.state,
    required this.selectedId,
  });

  final GameState state;
  final String selectedId;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Subtle concentric dantian rings
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = AppColors.border.withValues(alpha: 0.45);
    final dantian = Offset(w * 0.50, h * 0.56);
    canvas.drawCircle(dantian, w * 0.14, ringPaint);
    canvas.drawCircle(dantian, w * 0.28, ringPaint);

    // Subtle stylized seated cultivator silhouette
    final bodyPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = AppColors.borderHighlight.withValues(alpha: 0.5);
    // Head
    canvas.drawCircle(Offset(w * 0.50, h * 0.14), w * 0.085, bodyPaint);
    // Torso / lotus shoulders path
    final body = Path()
      ..moveTo(w * 0.43, h * 0.23)
      ..quadraticBezierTo(w * 0.22, h * 0.30, w * 0.19, h * 0.54)
      ..quadraticBezierTo(w * 0.14, h * 0.72, w * 0.23, h * 0.84)
      ..quadraticBezierTo(w * 0.50, h * 0.92, w * 0.77, h * 0.84)
      ..quadraticBezierTo(w * 0.86, h * 0.72, w * 0.81, h * 0.54)
      ..quadraticBezierTo(w * 0.78, h * 0.30, w * 0.57, h * 0.23);
    canvas.drawPath(body, bodyPaint);

    // Structural meridian channels
    final edges = [
      ('du', 'chong'),
      ('chong', 'ren'),
      ('ren', 'dai'),
      ('chong', 'yinwei'),
      ('chong', 'yangwei'),
      ('ren', 'yinqiao'),
      ('ren', 'yangqiao'),
      ('dai', 'yinqiao'),
      ('dai', 'yangqiao'),
      ('yinwei', 'yinqiao'),
      ('yangwei', 'yangqiao'),
    ];

    for (final (aId, bId) in edges) {
      final a = MeridiansData.byId(aId);
      final b = MeridiansData.byId(bId);
      if (a == null || b == null) continue;
      final aState = state.meridianById(aId);
      final bState = state.meridianById(bId);
      final bothOpen = aState.isUsable && bState.isUsable;
      final harmonized = aState.condition == MeridianCondition.harmonized &&
          bState.condition == MeridianCondition.harmonized;

      final linePaint = Paint()
        ..strokeWidth = harmonized ? 3.2 : (bothOpen ? 2.4 : 1.2)
        ..color = harmonized
            ? AppColors.gold.withValues(alpha: 0.78)
            : bothOpen
                ? AppColors.jade.withValues(alpha: 0.65)
                : AppColors.border.withValues(alpha: 0.7);
      canvas.drawLine(
        Offset(a.nx * w, a.ny * h),
        Offset(b.nx * w, b.ny * h),
        linePaint,
      );
    }

    // Paired harmonic dashed arc indicator on selected node's partner
    final selectedDef = MeridiansData.byId(selectedId);
    if (selectedDef != null) {
      final pair = MeridiansData.byId(selectedDef.pairId);
      if (pair != null) {
        final pairPaint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = AppColors.qiBlue.withValues(alpha: 0.6);
        canvas.drawLine(
          Offset(selectedDef.nx * w, selectedDef.ny * h),
          Offset(pair.nx * w, pair.ny * h),
          pairPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _MeridianSchematicPainter oldDelegate) =>
      oldDelegate.state.meridians != state.meridians ||
      oldDelegate.selectedId != selectedId;
}
