import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Kumpulan token gradien resmi sistem desain seporsee.
abstract final class AppGradients {
  /// Gradien latar udara mint lembut untuk layar splash (`01-splash-screen`).
  static const LinearGradient splashAir = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: <double>[0.0, 0.62, 1.0],
    colors: <Color>[
      AppColors.splashAirTop,
      AppColors.splashAirMid,
      AppColors.surface,
    ],
  );

  /// Gradien latar editorial lime-ke-mint untuk layar `02-getting-started`.
  static const LinearGradient heroAir = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    stops: <double>[0.0, 0.48, 1.0],
    colors: <Color>[
      AppColors.heroAirStart,
      AppColors.heroAirMid,
      AppColors.canvas,
    ],
  );

  /// Gradien identitas logo resmi dari lime hangat ke sage mint dan emerald.
  static const LinearGradient freshMint = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    stops: <double>[0.0, 0.48, 1.0],
    colors: <Color>[
      AppColors.freshLime,
      AppColors.freshMintMid,
      AppColors.freshMint,
    ],
  );

  /// Gradien mint terang untuk elemen pengisi indikator pemuatan dan aksi sekunder.
  static const LinearGradient lightMintCta = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[
      AppColors.lightMintCtaStart,
      AppColors.lightMintCtaEnd,
    ],
  );

  /// Gradien latar atas lembut untuk layar autentikasi (`03-daftar-akun`).
  static const LinearGradient authHeaderAir = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    stops: <double>[0.0, 0.52, 1.0],
    colors: <Color>[
      AppColors.authHeaderStart,
      AppColors.authHeaderMid,
      AppColors.authHeaderEnd,
    ],
  );

  /// Gradien tombol aksi utama hutan botanis (`#1E624B -> #124333`).
  static const LinearGradient forestCta = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[
      AppColors.primaryGreen,
      AppColors.primaryDark,
    ],
  );

  /// Gradien kartu catatan informasi lime-mint lembut pada verifikasi OTP (`#F6F9E5 -> #E4F3EA`).
  static const LinearGradient softLimeMintCard = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[
      AppColors.softLimeCardStart,
      AppColors.softLimeCardEnd,
    ],
  );

  /// Gradien kartu hero Beranda (`#458062 -> #336B50 -> #24543D`).
  static const LinearGradient botanicalHeroCard = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    stops: <double>[0.0, 0.55, 1.0],
    colors: <Color>[
      AppColors.botanicalHeroStart,
      AppColors.botanicalHeroMid,
      AppColors.botanicalDepth,
    ],
  );

  /// Gradien tombol aksen hangat lime-mint (`#D9EC9E -> #9BE0B0 -> #6DD09E`).
  static const LinearGradient warmLimeMintCta = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    stops: <double>[0.0, 0.52, 1.0],
    colors: <Color>[
      AppColors.warmLimeCtaStart,
      AppColors.warmLimeCtaMid,
      AppColors.warmLimeCtaEnd,
    ],
  );
}
