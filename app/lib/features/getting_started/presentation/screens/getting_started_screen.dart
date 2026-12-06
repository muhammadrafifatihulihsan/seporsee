import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_gradients.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/seporsee_brand_mark.dart';
import '../../../../l10n/generated/app_localizations.dart';

/// Lokasi berkas aset ilustrasi layar pembuka (`02-getting-started`).
abstract final class GettingStartedAssets {
  /// Ilustrasi editorial *full-bleed* pembuka layar Getting Started (`768x1376`).
  static const String heroIllustration = 'assets/illustrations/getting-started-hero.png';
}

/// Layar pembuka editorial (`02-getting-started`) setelah layar splash.
///
/// Menampilkan ilustrasi botanis *full-bleed*, lockup merek horizontal resmi,
/// tajuk pengenalan seporsee, serta tombol aksi tunggal **Mulai Sekarang**.
final class GettingStartedScreen extends StatelessWidget {
  /// Membuat widget [GettingStartedScreen] dengan callback opsional [onStartPressed].
  const GettingStartedScreen({
    super.key,
    this.onStartPressed,
  });

  /// Callback kustom saat tombol **Mulai Sekarang** ditekan.
  ///
  /// Jika tidak diisi, tombol akan menavigasi ke rute lanjutan bawaan aplikasi.
  final VoidCallback? onStartPressed;

  void _handleStart(BuildContext context) {
    if (onStartPressed != null) {
      onStartPressed!();
      return;
    }

    // TODO(getting-started): arahkan ke layar daftar/masuk (03-05) saat alur
    // autentikasi tersedia.
    context.go(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
      ),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: AppGradients.heroAir,
        ),
        child: LayoutBuilder(
          builder: (context, screenConstraints) {
            final isCompactPortrait =
                screenConstraints.maxWidth <= 600 &&
                screenConstraints.maxHeight >= screenConstraints.maxWidth;

            return Stack(
              fit: StackFit.expand,
              children: <Widget>[
                Positioned.fill(
                  child: isCompactPortrait
                      ? Image.asset(
                          GettingStartedAssets.heroIllustration,
                          fit: BoxFit.cover,
                          alignment: Alignment.center,
                          filterQuality: FilterQuality.medium,
                          excludeFromSemantics: true,
                        )
                      : Align(
                          alignment: Alignment.bottomCenter,
                          child: Image.asset(
                            GettingStartedAssets.heroIllustration,
                            fit: BoxFit.contain,
                            alignment: Alignment.bottomCenter,
                            filterQuality: FilterQuality.medium,
                            excludeFromSemantics: true,
                          ),
                        ),
                ),
                Scaffold(
                  backgroundColor: Colors.transparent,
                  body: SafeArea(
                    child: LayoutBuilder(
                      builder: (context, viewportConstraints) {
                        return SingleChildScrollView(
                          child: Align(
                            alignment: Alignment.topCenter,
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                maxWidth: 520,
                                minHeight: viewportConstraints.maxHeight,
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: <Widget>[
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      28,
                                      18,
                                      28,
                                      0,
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: <Widget>[
                                        SeporseeHorizontalLockup(
                                          semanticLabel: l10n.appName,
                                        ),
                                        const SizedBox(height: 16),
                                        Text(
                                          l10n.gettingStartedHeadline,
                                          style: const TextStyle(
                                            fontFamily: AppTypography.fontFamily,
                                            fontSize: 31,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.textInk,
                                            height: 36 / 31,
                                            letterSpacing: -0.5,
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        ConstrainedBox(
                                          constraints: const BoxConstraints(
                                            maxWidth: 334,
                                          ),
                                          child: Text(
                                            l10n.gettingStartedSubtitle,
                                            style: const TextStyle(
                                              fontFamily: AppTypography.fontFamily,
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w500,
                                              color: AppColors.textMuted,
                                              height: 19 / 13.5,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      28,
                                      32,
                                      28,
                                      38,
                                    ),
                                    child: Center(
                                      child: OutlinedButton(
                                        onPressed: () => _handleStart(context),
                                        style: ButtonStyle(
                                          backgroundColor: const WidgetStatePropertyAll<Color>(
                                            AppColors.surface,
                                          ),
                                          foregroundColor: const WidgetStatePropertyAll<Color>(
                                            AppColors.textInk,
                                          ),
                                          overlayColor: WidgetStateProperty.resolveWith<Color?>((
                                            states,
                                          ) {
                                            if (states.contains(
                                              WidgetState.pressed,
                                            )) {
                                              return AppColors.softMint;
                                            }
                                            if (states.contains(
                                                  WidgetState.hovered,
                                                ) ||
                                                states.contains(
                                                  WidgetState.focused,
                                                )) {
                                              return AppColors.primaryGreen.withValues(alpha: 0.08);
                                            }
                                            return null;
                                          }),
                                          side: WidgetStateProperty.resolveWith<BorderSide>((
                                            states,
                                          ) {
                                            if (states.contains(
                                              WidgetState.focused,
                                            )) {
                                              return const BorderSide(
                                                color: AppColors.primaryGreen,
                                                width: 2,
                                              );
                                            }
                                            return const BorderSide(
                                              color: AppColors.gettingStartedCtaBorder,
                                              width: 1,
                                            );
                                          }),
                                          shape: const WidgetStatePropertyAll<OutlinedBorder>(
                                            StadiumBorder(),
                                          ),
                                          minimumSize: const WidgetStatePropertyAll<Size>(
                                            Size(224, 54),
                                          ),
                                          padding: const WidgetStatePropertyAll<EdgeInsetsGeometry>(
                                            EdgeInsets.symmetric(
                                              horizontal: 28,
                                              vertical: 14,
                                            ),
                                          ),
                                          elevation: const WidgetStatePropertyAll<double>(0),
                                        ),
                                        child: Text(
                                          l10n.gettingStartedCta,
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            fontFamily: AppTypography.fontFamily,
                                            fontSize: 15.5,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textInk,
                                            height: 1.2,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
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
