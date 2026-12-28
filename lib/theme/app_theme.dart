import 'package:flutter/material.dart';

/// Color & typography tokens aligned with sister web site
/// 「いのちをつなぐ献血ナビ」(https://kenketsu-navi.pages.dev)
/// and approved Stitch design system (assets/3017362172527691412).
class AppColors {
  AppColors._();

  // Primary (400mL Whole Blood)
  static const Color primary = Color(0xFFE11D48);
  static const Color primaryDark = Color(0xFFBE123C);
  static const Color primarySoft = Color(0xFFFFF1F2);
  static const Color primaryTint = Color(0xFFFFE4E6);
  static const Color primaryBorder = Color(0xFFFECDD3);

  // 200mL Whole Blood
  static const Color coral = Color(0xFFFB7185);
  static const Color coralSoft = Color(0xFFFFF1F2);

  // Plasma (血漿成分)
  static const Color plasma = Color(0xFF38BDF8);
  static const Color plasmaDark = Color(0xFF0284C7);
  static const Color plasmaSoft = Color(0xFFF0F9FF);
  static const Color plasmaTint = Color(0xFFE0F2FE);
  static const Color plasmaBorder = Color(0xFFBAE6FD);

  // Platelet (血小板成分)
  static const Color platelet = Color(0xFFFBBF24);
  static const Color plateletDark = Color(0xFFD97706);
  static const Color plateletSoft = Color(0xFFFFFBEB);
  static const Color plateletTint = Color(0xFFFEF3C7);

  // Neutrals
  static const Color background = Color(0xFFF8FAFC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textMuted = Color(0xFF64748B);
  static const Color border = Color(0xFFE2E8F0);
  static const Color borderSubtle = Color(0xFFF1F5F9);
  static const Color dotInactive = Color(0xFFE2E8F0);
  static const Color success = Color(0xFF10B981);
}

class AppTheme {
  AppTheme._();

  static ThemeData buildLight() {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      primary: AppColors.primary,
      secondary: AppColors.plasma,
      tertiary: AppColors.platelet,
      surface: AppColors.surface,
      brightness: Brightness.light,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.background,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.borderSubtle, width: 1),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.borderSubtle,
        thickness: 1,
      ),
    );
  }
}
