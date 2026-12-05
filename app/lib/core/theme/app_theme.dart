import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_typography.dart';

/// Pengaturan [ThemeData] utama aplikasi seporsee untuk Android dan Web.
abstract final class AppTheme {
  /// Tema terang bawaan berpalet Warm Lime–Mint.
  static ThemeData get light {
    final colorScheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.primaryGreen,
          surface: AppColors.surface,
          error: AppColors.danger,
        ).copyWith(
          primary: AppColors.primaryGreen,
          onPrimary: AppColors.surface,
          secondary: AppColors.freshMint,
          onSecondary: AppColors.surface,
          surfaceContainerLowest: AppColors.canvas,
          surfaceContainerLow: AppColors.limeMist,
          surfaceContainer: AppColors.softMint,
          onSurface: AppColors.textInk,
          onSurfaceVariant: AppColors.textMuted,
          outline: AppColors.borderStrong,
          outlineVariant: AppColors.borderSubtle,
        );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      fontFamily: AppTypography.fontFamily,
      textTheme: AppTypography.buildTextTheme(),
      scaffoldBackgroundColor: AppColors.canvas,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.canvas,
        foregroundColor: AppColors.textInk,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.borderSubtle),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.borderSubtle,
        thickness: 1,
        space: 1,
      ),
    );
  }
}
