import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Konfigurasi tipografi resmi seporsee berbasis keluarga fon `Plus Jakarta Sans`.
abstract final class AppTypography {
  /// Nama keluarga fon yang didaftarkan pada `pubspec.yaml`.
  static const String fontFamily = 'Plus Jakarta Sans';

  /// Membangun skala [TextTheme] Material 3 dengan kontras keterbacaan tinggi.
  static TextTheme buildTextTheme() {
    const baseStyle = TextStyle(
      fontFamily: fontFamily,
      color: AppColors.textInk,
    );

    return TextTheme(
      headlineMedium: baseStyle.copyWith(
        fontSize: 26,
        fontWeight: FontWeight.w700,
        height: 1.2,
        letterSpacing: -0.4,
      ),
      titleLarge: baseStyle.copyWith(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        height: 1.25,
        letterSpacing: -0.2,
      ),
      titleMedium: baseStyle.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 1.35,
      ),
      bodyLarge: baseStyle.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        height: 1.5,
      ),
      bodyMedium: baseStyle.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.5,
        color: AppColors.textMuted,
      ),
      bodySmall: baseStyle.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        height: 1.4,
        color: AppColors.textMuted,
      ),
      labelLarge: baseStyle.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.2,
      ),
    );
  }
}
