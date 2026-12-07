import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Палитра сайта (healthly-web/components/landing/theme.ts, сверена с Figma).
class AppColors {
  static const bgPrimary = Color(0xFFF7F7F2); // тёплый кремовый фон
  static const bgCard = Color(0xFFFFFFFF);
  static const bgSecondary = Color(0xFFEEF0E9); // приглушённый шалфей
  static const bgMint = Color(0xFFE4ECE5); // светло-мятный фон карточек
  static const bgPanel = Color(0xFFF1F4EF);
  static const bgDark = Color(0xFF465A4A); // глубокий зелёный: главная кнопка
  static const textPrimary = Color(0xFF2A302B);
  static const textSecondary = Color(0xFF6C736C);
  static const textMuted = Color(0xFF9AA19A);
  static const accentGreen = Color(0xFF737F69); // оливковая кнопка
  static const accentGreenHover = Color(0xFF5F6B57);
  static const accentSoft = Color(0xFFB9C4B5);
  static const accentMint = Color(0xFFDCE7D8); // бейдж «Within range»
  static const accentMintText = Color(0xFF3D5340);
  static const borderLight = Color(0xFFE3E6DD);

  // Отклонения и критические значения (в макетах их нет — приглушённые тёплые тона в стиле палитры)
  static const abnormal = Color(0xFFB5543C);
  static const abnormalBg = Color(0xFFF6E3DC);
  static const critical = Color(0xFFB3261E);
  static const criticalBg = Color(0xFFFBE4E2);
}

class AppTheme {
  /// Заголовки с засечками, как на лендинге (Cormorant Garamond).
  static TextStyle serif(double size, {FontWeight weight = FontWeight.w500, Color color = AppColors.textPrimary}) =>
      GoogleFonts.cormorantGaramond(fontSize: size, fontWeight: weight, color: color, height: 1.1);

  /// Надпись капсом над заголовком («A HEALTHIER VERSION OF YOU»).
  static TextStyle eyebrow({Color color = AppColors.textSecondary}) =>
      GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 1.6, color: color);

  static ThemeData light() {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.accentGreen,
        primary: AppColors.accentGreen,
        secondary: AppColors.bgDark,
        surface: AppColors.bgPrimary,
        error: AppColors.critical,
      ),
      scaffoldBackgroundColor: AppColors.bgPrimary,
    );

    final text = GoogleFonts.interTextTheme(base.textTheme).apply(
      bodyColor: AppColors.textPrimary,
      displayColor: AppColors.textPrimary,
    );

    final fieldBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColors.borderLight),
    );

    return base.copyWith(
      textTheme: text,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.bgPrimary,
        surfaceTintColor: Colors.transparent,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.inter(fontSize: 17, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.bgCard,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        hintStyle: GoogleFonts.inter(color: AppColors.textMuted, fontSize: 15),
        border: fieldBorder,
        enabledBorder: fieldBorder,
        focusedBorder: fieldBorder.copyWith(borderSide: const BorderSide(color: AppColors.accentGreen, width: 1.4)),
        errorBorder: fieldBorder.copyWith(borderSide: const BorderSide(color: AppColors.critical)),
        focusedErrorBorder: fieldBorder.copyWith(borderSide: const BorderSide(color: AppColors.critical, width: 1.4)),
        errorStyle: GoogleFonts.inter(color: AppColors.critical, fontSize: 12),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
        side: const BorderSide(color: AppColors.accentSoft, width: 1.5),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.textPrimary,
        contentTextStyle: GoogleFonts.inter(color: Colors.white, fontSize: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.bgCard,
        indicatorColor: AppColors.accentMint,
        surfaceTintColor: Colors.transparent,
        labelTextStyle: WidgetStatePropertyAll(
          GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textPrimary),
        ),
      ),
      dividerTheme: const DividerThemeData(color: AppColors.borderLight, thickness: 1, space: 1),
    );
  }
}
