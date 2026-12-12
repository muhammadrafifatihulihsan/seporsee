import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_gradients.dart';
import '../../../../core/theme/app_typography.dart';

/// Indikator tiga langkah onboarding (`Fokus`, `Alergi`, `Gaya`) sesuai desain
/// `07`–`09` dengan garis penghubung penuh di antara lingkaran nomor langkah.
final class OnboardingStepper extends StatelessWidget {
  /// Membuat widget [OnboardingStepper] dengan langkah aktif [currentStep] (`1`–`3`).
  const OnboardingStepper({
    super.key,
    required this.currentStep,
    required this.focusLabel,
    required this.allergyLabel,
    required this.styleLabel,
  }) : assert(currentStep >= 1 && currentStep <= 3);

  /// Nomor langkah yang sedang aktif (`1`, `2`, atau `3`).
  final int currentStep;

  /// Label untuk langkah pertama (`Fokus`).
  final String focusLabel;

  /// Label untuk langkah kedua (`Alergi`).
  final String allergyLabel;

  /// Label untuk langkah ketiga (`Gaya`).
  final String styleLabel;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Stack(
        alignment: Alignment.topCenter,
        children: <Widget>[
          // Garis penghubung horizontal penuh dari pusat lingkaran 1 -> 2 -> 3
          Positioned(
            top: 15,
            left: 29,
            right: 29,
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Container(
                    height: 2,
                    color: currentStep > 1 ? AppColors.freshMint : const Color(0xFFD6E5DC),
                  ),
                ),
                Expanded(
                  child: Container(
                    height: 2,
                    color: currentStep > 2 ? AppColors.freshMint : const Color(0xFFD6E5DC),
                  ),
                ),
              ],
            ),
          ),
          // 3 simpul langkah sejajar presisi (kiri, tepat tengah, kanan)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              _StepperNode(
                stepNumber: 1,
                currentStep: currentStep,
                label: focusLabel,
              ),
              _StepperNode(
                stepNumber: 2,
                currentStep: currentStep,
                label: allergyLabel,
              ),
              _StepperNode(
                stepNumber: 3,
                currentStep: currentStep,
                label: styleLabel,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

final class _StepperNode extends StatelessWidget {
  const _StepperNode({
    required this.stepNumber,
    required this.currentStep,
    required this.label,
  });

  final int stepNumber;
  final int currentStep;
  final String label;

  @override
  Widget build(BuildContext context) {
    final isCompleted = stepNumber < currentStep;
    final isActive = stepNumber == currentStep;

    final BoxDecoration circleDecoration;
    if (isCompleted) {
      circleDecoration = BoxDecoration(
        color: AppColors.softMint,
        shape: BoxShape.circle,
        border: Border.all(
          color: AppColors.freshMint,
          width: 1.5,
        ),
      );
    } else if (isActive) {
      circleDecoration = BoxDecoration(
        gradient: AppGradients.warmLimeMintCta,
        shape: BoxShape.circle,
        border: Border.all(
          color: AppColors.freshMint,
          width: 1.5,
        ),
      );
    } else {
      circleDecoration = BoxDecoration(
        color: AppColors.canvas,
        shape: BoxShape.circle,
        border: Border.all(
          color: AppColors.stepperInactiveBorder,
          width: 1.2,
        ),
      );
    }

    return SizedBox(
      width: 58,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          DecoratedBox(
            decoration: circleDecoration,
            child: SizedBox(
              width: 32,
              height: 32,
              child: Center(
                child: isCompleted
                    ? const Icon(
                        Icons.check_rounded,
                        size: 17,
                        color: AppColors.legalLinkGreen,
                      )
                    : Text(
                        '$stepNumber',
                        style: TextStyle(
                          fontFamily: AppTypography.fontFamily,
                          fontSize: 13,
                          fontWeight: isActive ? FontWeight.w800 : FontWeight.w700,
                          color: isActive ? AppColors.textInk : AppColors.textMuted,
                          height: 1.0,
                        ),
                      ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: AppTypography.fontFamily,
              fontSize: 12,
              fontWeight: isActive
                  ? FontWeight.w700
                  : (isCompleted ? FontWeight.w600 : FontWeight.w500),
              color: isActive ? AppColors.textInk : AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

/// Tombol aksi primer onboarding bergaya tema terang (*Warm Lime–Mint*) agar
/// selaras dengan identitas terang seporsee.
final class OnboardingPrimaryButton extends StatelessWidget {
  /// Membuat [OnboardingPrimaryButton] dengan [label] dan aksi [onPressed].
  const OnboardingPrimaryButton({
    super.key,
    this.buttonKey,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
  });

  /// Key opsional pada tombol untuk pengujian antarmuka.
  final Key? buttonKey;

  /// Teks tombol utama (`Lanjut` atau `Mulai Gunakan seporsee`).
  final String label;

  /// Aksi saat tombol ditekan (`null` menandakan nonaktif/sedang memproses).
  final VoidCallback? onPressed;

  /// Menampilkan indikator muat ringkas saat penyimpanan sedang berlangsung.
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !isLoading;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: enabled ? AppGradients.warmLimeMintCta : null,
        color: enabled ? null : const Color(0xFFE3ECE7),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: enabled ? AppColors.freshMint.withValues(alpha: 0.48) : AppColors.borderSubtle,
          width: 1.2,
        ),
        boxShadow: enabled
            ? <BoxShadow>[
                BoxShadow(
                  color: AppColors.freshMint.withValues(alpha: 0.22),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: FilledButton(
        key: buttonKey,
        onPressed: isLoading ? null : onPressed,
        style: ButtonStyle(
          backgroundColor: const WidgetStatePropertyAll<Color>(Colors.transparent),
          shadowColor: const WidgetStatePropertyAll<Color>(Colors.transparent),
          foregroundColor: WidgetStatePropertyAll<Color>(
            enabled ? AppColors.textInk : AppColors.textMuted,
          ),
          minimumSize: const WidgetStatePropertyAll<Size>(Size.fromHeight(54)),
          shape: const WidgetStatePropertyAll<OutlinedBorder>(StadiumBorder()),
          padding: const WidgetStatePropertyAll<EdgeInsetsGeometry>(
            EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          ),
        ),
        child: isLoading
            ? const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: AppColors.actionGreen,
                    ),
                  ),
                  SizedBox(width: 10),
                  Text(
                    'Menyiapkan Beranda...',
                    style: TextStyle(
                      fontFamily: AppTypography.fontFamily,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textInk,
                    ),
                  ),
                ],
              )
            : Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: AppTypography.fontFamily,
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  color: enabled ? AppColors.textInk : AppColors.textMuted,
                ),
              ),
      ),
    );
  }
}
