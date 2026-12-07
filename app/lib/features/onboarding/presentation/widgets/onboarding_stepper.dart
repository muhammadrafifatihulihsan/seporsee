import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_gradients.dart';
import '../../../../core/theme/app_typography.dart';

/// Indikator tiga langkah onboarding (`Fokus`, `Alergi`, `Gaya`).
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
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _StepperNode(
          stepNumber: 1,
          currentStep: currentStep,
          label: focusLabel,
        ),
        _StepperConnector(isCompleted: currentStep > 1),
        _StepperNode(
          stepNumber: 2,
          currentStep: currentStep,
          label: allergyLabel,
        ),
        _StepperConnector(isCompleted: currentStep > 2),
        _StepperNode(
          stepNumber: 3,
          currentStep: currentStep,
          label: styleLabel,
        ),
      ],
    );
  }
}

final class _StepperConnector extends StatelessWidget {
  const _StepperConnector({required this.isCompleted});

  final bool isCompleted;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.only(top: 13, left: 2, right: 2),
        child: Divider(
          thickness: 2,
          height: 2,
          color: isCompleted ? AppColors.freshMint : AppColors.stepperInactiveBorder,
        ),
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
          width: 1.2,
        ),
      );
    } else if (isActive) {
      circleDecoration = BoxDecoration(
        gradient: AppGradients.lightMintCta,
        shape: BoxShape.circle,
        border: Border.all(
          color: AppColors.freshMint,
          width: 1.2,
        ),
      );
    } else {
      circleDecoration = BoxDecoration(
        color: AppColors.authSegmentTrack,
        shape: BoxShape.circle,
        border: Border.all(
          color: AppColors.stepperInactiveBorder,
          width: 1.2,
        ),
      );
    }

    return Flexible(
      flex: 2,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          DecoratedBox(
            decoration: circleDecoration,
            child: SizedBox(
              width: 28,
              height: 28,
              child: Center(
                child: isCompleted
                    ? const Icon(
                        Icons.check,
                        size: 15,
                        color: AppColors.legalLinkGreen,
                      )
                    : Text(
                        '$stepNumber',
                        style: TextStyle(
                          fontFamily: AppTypography.fontFamily,
                          fontSize: 12,
                          fontWeight: isActive ? FontWeight.w800 : FontWeight.w700,
                          color: isActive ? AppColors.textInk : AppColors.textMuted,
                        ),
                      ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              style: TextStyle(
                fontFamily: AppTypography.fontFamily,
                fontSize: 11.5,
                fontWeight: isActive
                    ? FontWeight.w700
                    : (isCompleted ? FontWeight.w600 : FontWeight.w500),
                color: isActive ? AppColors.textInk : AppColors.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

