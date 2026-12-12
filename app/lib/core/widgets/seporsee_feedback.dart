import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// Nada visual toast / notifikasi ringan seporsee yang selaras dengan tema terang Warm Lime–Mint.
enum SeporseeToastTone {
  /// Informasi netral bernuansa sage mint.
  info,

  /// Konfirmasi keberhasilan bernuansa hijau segar.
  success,

  /// Peringatan lembut bernuansa kuning hangat.
  warning,

  /// Galat atau kegagalan bernuansa merah koral lembut.
  error,
}

/// Menampilkan toast mengambang (*floating SnackBar*) bertema terang bersih
/// dengan ikon nada visual dan sudut membulat konsisten di seluruh aplikasi.
ScaffoldFeatureController<SnackBar, SnackBarClosedReason> showSeporseeToast(
  BuildContext context,
  String message, {
  SeporseeToastTone tone = SeporseeToastTone.info,
  SnackBarAction? action,
  Duration duration = const Duration(seconds: 3),
}) {
  final (Color accent, Color softBg, IconData icon) = switch (tone) {
    SeporseeToastTone.info => (
      AppColors.freshMint,
      AppColors.softMint,
      Icons.info_outline_rounded,
    ),
    SeporseeToastTone.success => (
      AppColors.legalLinkGreen,
      AppColors.softMint,
      Icons.check_circle_outline_rounded,
    ),
    SeporseeToastTone.warning => (
      AppColors.warning,
      const Color(0xFFFEF6E4),
      Icons.warning_amber_rounded,
    ),
    SeporseeToastTone.error => (
      AppColors.danger,
      AppColors.dangerSoft,
      Icons.error_outline_rounded,
    ),
  };

  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  return messenger.showSnackBar(
    SnackBar(
      duration: duration,
      behavior: SnackBarBehavior.floating,
      elevation: 4,
      backgroundColor: AppColors.surface,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: accent.withValues(alpha: 0.42),
          width: 1.2,
        ),
      ),
      action: action,
      content: Row(
        children: <Widget>[
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: softBg,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 17, color: accent),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontFamily: AppTypography.fontFamily,
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textInk,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
