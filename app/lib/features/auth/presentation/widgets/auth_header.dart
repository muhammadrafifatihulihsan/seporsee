import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/flex_duo_icons.dart';
import '../../../../core/widgets/seporsee_brand_mark.dart';

/// Bagian tajuk atas untuk layar autentikasi (`03-daftar-akun`).
///
/// Menampilkan tombol kembali melingkar, lockup merek horizontal resmi,
/// serta judul dan subjudul halaman di atas latar gradien lembut.
final class AuthHeader extends StatelessWidget {
  /// Membuat [AuthHeader] dengan tombol kembali dan salinan tajuk.
  const AuthHeader({
    super.key,
    required this.appName,
    required this.backTooltip,
    required this.title,
    required this.subtitle,
    required this.onBackPressed,
    this.compact = false,
  });

  /// Nama produk resmi untuk label semantik lockup merek.
  final String appName;

  /// Label aksesibel dan tooltip tombol kembali.
  final String backTooltip;

  /// Judul utama halaman autentikasi.
  final String title;

  /// Subjudul pengantar di bawah judul utama.
  final String subtitle;

  /// Aksi ketika tombol kembali ditekan.
  final VoidCallback onBackPressed;

  /// Mode padat agar seluruh formulir daftar muat tanpa gulir pada layar ponsel standar.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, compact ? 4 : 8, 24, compact ? 14 : 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    Semantics(
                      button: true,
                      label: backTooltip,
                      child: Tooltip(
                        message: backTooltip,
                        child: InkResponse(
                          onTap: onBackPressed,
                          radius: 24,
                          customBorder: const CircleBorder(),
                          child: SizedBox(
                            width: 48,
                            height: 48,
                            child: Center(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.borderSubtle,
                                  ),
                                ),
                                child: const SizedBox(
                                  width: 38,
                                  height: 38,
                                  child: Center(
                                    child: FlexDuoIcon(
                                      kind: FlexDuoIconKind.chevronLeft,
                                      size: 22,
                                      strokeColor: AppColors.textInk,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    SeporseeHorizontalLockup(
                      semanticLabel: appName,
                    ),
                  ],
                ),
                SizedBox(height: compact ? 6 : 12),
                Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        title,
                        style: TextStyle(
                          fontFamily: AppTypography.fontFamily,
                          fontSize: compact ? 27 : 31,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textInk,
                          height: 1.15,
                          letterSpacing: -0.5,
                        ),
                      ),
                      SizedBox(height: compact ? 3 : 6),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontFamily: AppTypography.fontFamily,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textMuted,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Lingkaran dekoratif botanis di sudut kanan atas latar header autentikasi.
final class AuthHeaderBackdropCircles extends StatelessWidget {
  /// Membuat dekorasi latar [AuthHeaderBackdropCircles].
  const AuthHeaderBackdropCircles({super.key});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ExcludeSemantics(
        child: ClipRect(
          child: Stack(
            children: <Widget>[
              Positioned(
                right: -46,
                top: -42,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.freshLime.withValues(alpha: 0.28),
                  ),
                  child: const SizedBox(width: 176, height: 176),
                ),
              ),
              Positioned(
                right: 16,
                top: 80,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.freshMintMid.withValues(alpha: 0.14),
                  ),
                  child: const SizedBox(width: 128, height: 128),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
