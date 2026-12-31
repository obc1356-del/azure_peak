/// Ink-wash, jade, and aged-gold visual theme tuned for desktop & AMOLED mobile.
library;

import 'package:material_ui/material_ui.dart';

import '../models/item.dart';
import '../models/log_entry.dart';
import '../models/realm.dart';

class AppColors {
  AppColors._();

  static const Color bgDeep = Color(0xFF0D1217);
  static const Color bgSurface = Color(0xFF141C24);
  static const Color bgCard = Color(0xFF1A242E);
  static const Color bgCardElevated = Color(0xFF212E3B);
  static const Color border = Color(0xFF2A3947);
  static const Color borderHighlight = Color(0xFF3F5966);

  static const Color textPrimary = Color(0xFFEAE3D5);
  static const Color textSecondary = Color(0xFF9EAAB3);
  static const Color textMuted = Color(0xFF6E7C88);

  static const Color jade = Color(0xFF3BB58C);
  static const Color jadeSoft = Color(0xFF1E3E35);
  static const Color gold = Color(0xFFD9AE5F);
  static const Color goldSoft = Color(0xFF3B301B);
  static const Color cinnabar = Color(0xFFD45B4D);
  static const Color cinnabarSoft = Color(0xFF42221E);
  static const Color qiBlue = Color(0xFF56A8D8);
  static const Color qiBlueSoft = Color(0xFF1B3447);
  static const Color spiritViolet = Color(0xFFA085D6);
  static const Color amber = Color(0xFFE09145);
}

class AppTheme {
  AppTheme._();

  static ThemeData darkTheme() {
    const scheme = ColorScheme.dark(
      primary: AppColors.jade,
      onPrimary: Color(0xFF091612),
      secondary: AppColors.gold,
      onSecondary: Color(0xFF1A1408),
      tertiary: AppColors.qiBlue,
      error: AppColors.cinnabar,
      onError: Color(0xFFFFFFFF),
      surface: AppColors.bgSurface,
      onSurface: AppColors.textPrimary,
      surfaceContainerHighest: AppColors.bgCardElevated,
      outline: AppColors.border,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.bgDeep,
      cardTheme: CardThemeData(
        color: AppColors.bgCard,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.border, width: 1),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.border,
        thickness: 1,
        space: 1,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.bgSurface,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        centerTitle: false,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.bgSurface,
        indicatorColor: AppColors.jadeSoft,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? AppColors.jade : AppColors.textSecondary,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 22,
            color: selected ? AppColors.jade : AppColors.textSecondary,
          );
        }),
      ),
      navigationRailTheme: const NavigationRailThemeData(
        backgroundColor: AppColors.bgSurface,
        indicatorColor: AppColors.jadeSoft,
        selectedIconTheme: IconThemeData(color: AppColors.jade),
        unselectedIconTheme: IconThemeData(color: AppColors.textSecondary),
        selectedLabelTextStyle: TextStyle(
          color: AppColors.jade,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
        unselectedLabelTextStyle: TextStyle(
          color: AppColors.textSecondary,
          fontWeight: FontWeight.w500,
          fontSize: 12,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 44),
          foregroundColor: AppColors.textPrimary,
          side: const BorderSide(color: AppColors.borderHighlight),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
        ),
      ),
      textTheme: const TextTheme(
        headlineSmall: TextStyle(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
        ),
        titleLarge: TextStyle(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w700,
          fontSize: 19,
        ),
        titleMedium: TextStyle(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w600,
          fontSize: 15.5,
        ),
        bodyMedium: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 13.5,
          height: 1.4,
        ),
        bodySmall: TextStyle(
          color: AppColors.textSecondary,
          fontSize: 12,
          height: 1.35,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.bgSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.borderHighlight),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.bgCardElevated,
        contentTextStyle: const TextStyle(color: AppColors.textPrimary),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: AppColors.borderHighlight),
        ),
      ),
    );
  }

  static Color elementColor(ElementType element) => switch (element) {
        ElementType.wood => const Color(0xFF4CC38A),
        ElementType.fire => const Color(0xFFE06C52),
        ElementType.earth => const Color(0xFFD6AC5C),
        ElementType.metal => const Color(0xFFC2CED8),
        ElementType.water => const Color(0xFF56A8D8),
        ElementType.neutral => const Color(0xFFA892DC),
      };

  static Color gradeColor(PillGrade grade) => switch (grade) {
        PillGrade.impure => AppColors.textMuted,
        PillGrade.standard => AppColors.textPrimary,
        PillGrade.fine => AppColors.jade,
        PillGrade.supreme => AppColors.gold,
      };

  static Color logSeverityColor(LogSeverity severity) => switch (severity) {
        LogSeverity.info => AppColors.textSecondary,
        LogSeverity.positive => AppColors.jade,
        LogSeverity.warning => AppColors.amber,
        LogSeverity.danger => AppColors.cinnabar,
        LogSeverity.triumph => AppColors.gold,
      };

  static Color logCategoryColor(LogCategory cat) => switch (cat) {
        LogCategory.cultivation => AppColors.qiBlue,
        LogCategory.breakthrough => AppColors.gold,
        LogCategory.meridian => AppColors.jade,
        LogCategory.alchemy => AppColors.amber,
        LogCategory.combat => AppColors.cinnabar,
        LogCategory.world => AppColors.spiritViolet,
        LogCategory.loot => const Color(0xFF6DD39C),
        LogCategory.system => AppColors.textSecondary,
      };
}
