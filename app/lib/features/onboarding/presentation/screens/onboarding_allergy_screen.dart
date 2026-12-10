import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../core/network/network_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_gradients.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/flex_duo_icons.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../profile/presentation/providers/profile_providers.dart';
import '../../domain/entities/onboarding_preferences.dart';
import '../providers/onboarding_providers.dart';
import '../widgets/onboarding_stepper.dart';

/// Layar Onboarding Langkah 2: Alergi makanan (`08-onboarding-2-alergi`).
final class OnboardingAllergyScreen extends ConsumerStatefulWidget {
  /// Membuat widget [OnboardingAllergyScreen].
  const OnboardingAllergyScreen({super.key});

  @override
  ConsumerState<OnboardingAllergyScreen> createState() => _OnboardingAllergyScreenState();
}

final class _OnboardingAllergyScreenState extends ConsumerState<OnboardingAllergyScreen> {
  final TextEditingController _customController = TextEditingController();
  final FocusNode _customFocusNode = FocusNode();

  bool _showCustomInput = false;
  CustomAllergyInputError? _customError;

  @override
  void dispose() {
    _customController.dispose();
    _customFocusNode.dispose();
    super.dispose();
  }

  void _handleBack() {
    if (context.canPop()) {
      context.pop();
      return;
    }
    context.go(AppRoutes.onboardingFocus);
  }

  void _continueToStyle() {
    if (ref.read(authSessionProvider) != null) {
      final draft = ref.read(onboardingDraftProvider);
      unawaited(
        ref
            .read(profileRepositoryProvider)
            .saveOnboardingProgress(
              allergyStatus: draft.allergyStatus.toProfileStatus(),
              allergies: draft.allAllergies,
              onboardingStep: 3,
            ),
      );
    }
    unawaited(context.push(AppRoutes.onboardingStyle));
  }

  void _submitCustomAllergy() {
    final error = ref
        .read(onboardingDraftProvider.notifier)
        .addCustomAllergy(_customController.text);
    if (error != null) {
      setState(() => _customError = error);
      return;
    }

    setState(() => _customError = null);
    _customController.clear();
  }

  String? _resolveCustomError(AppLocalizations l10n) {
    return switch (_customError) {
      CustomAllergyInputError.empty => l10n.onboardingAllergyCustomEmptyError,
      CustomAllergyInputError.tooLong => l10n.onboardingAllergyCustomTooLongError,
      CustomAllergyInputError.duplicate => l10n.onboardingAllergyCustomDuplicateError,
      null => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final draft = ref.watch(onboardingDraftProvider);
    final showCustomSection = _showCustomInput || draft.customAllergies.isNotEmpty;
    final customErrorText = _resolveCustomError(l10n);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: AppColors.surface,
      ),
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: Stack(
          children: <Widget>[
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: AppGradients.heroAir,
                ),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                SafeArea(
                  bottom: false,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            Flexible(
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: TextButton(
                                  key: const Key('onboarding_allergy_back_button'),
                                  onPressed: _handleBack,
                                  style: const ButtonStyle(
                                    minimumSize: WidgetStatePropertyAll<Size>(
                                      Size(48, 48),
                                    ),
                                    padding: WidgetStatePropertyAll<EdgeInsetsGeometry>(
                                      EdgeInsets.symmetric(horizontal: 8),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: <Widget>[
                                      const FlexDuoIcon(
                                        kind: FlexDuoIconKind.chevronLeft,
                                        size: 22,
                                        strokeColor: AppColors.textInk,
                                      ),
                                      const SizedBox(width: 2),
                                      Flexible(
                                        child: Text(
                                          l10n.backButtonTooltip,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontFamily: AppTypography.fontFamily,
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.textInk,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            Flexible(
                              child: Align(
                                alignment: Alignment.centerRight,
                                child: TextButton(
                                  key: const Key('onboarding_allergy_skip_button'),
                                  onPressed: _continueToStyle,
                                  style: const ButtonStyle(
                                    minimumSize: WidgetStatePropertyAll<Size>(
                                      Size(48, 48),
                                    ),
                                    padding: WidgetStatePropertyAll<EdgeInsetsGeometry>(
                                      EdgeInsets.symmetric(horizontal: 12),
                                    ),
                                  ),
                                  child: Text(
                                    l10n.onboardingSkipAction,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontFamily: AppTypography.fontFamily,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.legalLinkGreen,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: DecoratedBox(
                    decoration: const BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(32),
                      ),
                      border: Border(
                        top: BorderSide(color: AppColors.borderSubtle),
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(32),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Expanded(
                            child: SingleChildScrollView(
                              child: Center(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(maxWidth: 480),
                                  child: Padding(
                                    padding: const EdgeInsets.fromLTRB(24, 22, 24, 16),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.stretch,
                                      children: <Widget>[
                                        OnboardingStepper(
                                          currentStep: 2,
                                          focusLabel: l10n.onboardingStepFocus,
                                          allergyLabel: l10n.onboardingStepAllergy,
                                          styleLabel: l10n.onboardingStepStyle,
                                        ),
                                        const SizedBox(height: 24),
                                        Semantics(
                                          header: true,
                                          child: Text(
                                            l10n.onboardingAllergyTitle,
                                            style: const TextStyle(
                                              fontFamily: AppTypography.fontFamily,
                                              fontSize: 25,
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.textInk,
                                              height: 1.2,
                                              letterSpacing: -0.4,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          l10n.onboardingAllergySubtitle,
                                          style: const TextStyle(
                                            fontFamily: AppTypography.fontFamily,
                                            fontSize: 14,
                                            fontWeight: FontWeight.w500,
                                            color: AppColors.textMuted,
                                            height: 1.45,
                                          ),
                                        ),
                                        const SizedBox(height: 20),
                                        Text(
                                          l10n.onboardingAllergyChipsHeading,
                                          style: const TextStyle(
                                            fontFamily: AppTypography.fontFamily,
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textInk,
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        Wrap(
                                          spacing: 8,
                                          runSpacing: 10,
                                          children: <Widget>[
                                            _AllergyChoiceChip(
                                              chipKey: const Key('allergy_chip_none'),
                                              label: l10n.onboardingAllergyNone,
                                              isSelected:
                                                  draft.allergyStatus ==
                                                  OnboardingAllergyStatus.noneReported,
                                              variant: _AllergyChipVariant.neutralPositive,
                                              onTap: () {
                                                ref
                                                    .read(onboardingDraftProvider.notifier)
                                                    .selectNoAllergies();
                                                setState(() => _customError = null);
                                              },
                                            ),
                                            for (final preset in OnboardingPresetAllergens.presets)
                                              _AllergyChoiceChip(
                                                label: preset,
                                                isSelected: draft.selectedPresetAllergies.contains(
                                                  preset,
                                                ),
                                                variant: _AllergyChipVariant.allergen,
                                                onTap: () {
                                                  ref
                                                      .read(onboardingDraftProvider.notifier)
                                                      .togglePresetAllergy(preset);
                                                  setState(() => _customError = null);
                                                },
                                              ),
                                            _AllergyChoiceChip(
                                              chipKey: const Key('allergy_chip_other'),
                                              label: l10n.onboardingAllergyOther,
                                              isSelected: showCustomSection,
                                              variant: _AllergyChipVariant.neutralPositive,
                                              onTap: () {
                                                setState(() {
                                                  _showCustomInput = !_showCustomInput;
                                                  _customError = null;
                                                });
                                                if (_showCustomInput) {
                                                  _customFocusNode.requestFocus();
                                                }
                                              },
                                            ),
                                          ],
                                        ),
                                        if (showCustomSection) ...<Widget>[
                                          const SizedBox(height: 20),
                                          Text(
                                            l10n.onboardingAllergyCustomLabel,
                                            style: const TextStyle(
                                              fontFamily: AppTypography.fontFamily,
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.legalLinkGreen,
                                            ),
                                          ),
                                          const SizedBox(height: 10),
                                          DecoratedBox(
                                            decoration: BoxDecoration(
                                              color: AppColors.canvas,
                                              borderRadius: BorderRadius.circular(24),
                                              border: Border.all(
                                                color: customErrorText != null
                                                    ? AppColors.danger
                                                    : AppColors.freshMint,
                                                width: 1.4,
                                              ),
                                            ),
                                            child: Padding(
                                              padding: const EdgeInsets.fromLTRB(
                                                16,
                                                4,
                                                6,
                                                4,
                                              ),
                                              child: Row(
                                                children: <Widget>[
                                                  Expanded(
                                                    child: TextField(
                                                      key: const Key(
                                                        'allergy_custom_input_field',
                                                      ),
                                                      controller: _customController,
                                                      focusNode: _customFocusNode,
                                                      textInputAction: TextInputAction.done,
                                                      textCapitalization:
                                                          TextCapitalization.sentences,
                                                      style: const TextStyle(
                                                        fontFamily: AppTypography.fontFamily,
                                                        fontSize: 13,
                                                        fontWeight: FontWeight.w500,
                                                        color: AppColors.textInk,
                                                      ),
                                                      decoration: InputDecoration(
                                                        hintText: l10n.onboardingAllergyCustomHint,
                                                        hintStyle: const TextStyle(
                                                          fontFamily: AppTypography.fontFamily,
                                                          fontSize: 13,
                                                          fontWeight: FontWeight.w500,
                                                          color: AppColors.textMuted,
                                                        ),
                                                        border: InputBorder.none,
                                                        enabledBorder: InputBorder.none,
                                                        focusedBorder: InputBorder.none,
                                                        isDense: true,
                                                        contentPadding: const EdgeInsets.symmetric(
                                                          vertical: 10,
                                                        ),
                                                      ),
                                                      onChanged: (_) {
                                                        if (_customError != null) {
                                                          setState(() => _customError = null);
                                                        }
                                                      },
                                                      onSubmitted: (_) => _submitCustomAllergy(),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 8),
                                                  DecoratedBox(
                                                    decoration: BoxDecoration(
                                                      gradient: AppGradients.warmLimeMintCta,
                                                      borderRadius: BorderRadius.circular(20),
                                                      border: Border.all(
                                                        color: AppColors.freshMint.withValues(
                                                          alpha: 0.45,
                                                        ),
                                                      ),
                                                    ),
                                                    child: FilledButton(
                                                      key: const Key(
                                                        'allergy_custom_add_button',
                                                      ),
                                                      onPressed: _submitCustomAllergy,
                                                      style: const ButtonStyle(
                                                        backgroundColor:
                                                            WidgetStatePropertyAll<Color>(
                                                              Colors.transparent,
                                                            ),
                                                        shadowColor: WidgetStatePropertyAll<Color>(
                                                          Colors.transparent,
                                                        ),
                                                        foregroundColor:
                                                            WidgetStatePropertyAll<Color>(
                                                              AppColors.textInk,
                                                            ),
                                                        minimumSize: WidgetStatePropertyAll<Size>(
                                                          Size(48, 36),
                                                        ),
                                                        padding:
                                                            WidgetStatePropertyAll<
                                                              EdgeInsetsGeometry
                                                            >(
                                                              EdgeInsets.symmetric(
                                                                horizontal: 14,
                                                                vertical: 8,
                                                              ),
                                                            ),
                                                        shape:
                                                            WidgetStatePropertyAll<OutlinedBorder>(
                                                              StadiumBorder(),
                                                            ),
                                                      ),
                                                      child: Text(
                                                        l10n.onboardingAllergyCustomAdd,
                                                        style: const TextStyle(
                                                          fontFamily: AppTypography.fontFamily,
                                                          fontSize: 12.5,
                                                          fontWeight: FontWeight.w800,
                                                          color: AppColors.textInk,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                          if (customErrorText != null) ...<Widget>[
                                            const SizedBox(height: 6),
                                            Text(
                                              customErrorText,
                                              style: const TextStyle(
                                                fontFamily: AppTypography.fontFamily,
                                                fontSize: 12,
                                                fontWeight: FontWeight.w500,
                                                color: AppColors.danger,
                                              ),
                                            ),
                                          ],
                                          if (draft.customAllergies.isNotEmpty) ...<Widget>[
                                            const SizedBox(height: 12),
                                            Wrap(
                                              spacing: 8,
                                              runSpacing: 8,
                                              children: <Widget>[
                                                for (final allergen in draft.customAllergies)
                                                  _RemovableAllergyBadge(
                                                    label: allergen,
                                                    removeTooltip: l10n
                                                        .onboardingAllergyRemoveTooltip(allergen),
                                                    onRemove: () => ref
                                                        .read(onboardingDraftProvider.notifier)
                                                        .removeCustomAllergy(allergen),
                                                  ),
                                              ],
                                            ),
                                          ],
                                        ],
                                        const SizedBox(height: 22),
                                        DecoratedBox(
                                          decoration: BoxDecoration(
                                            color: AppColors.limeMist,
                                            borderRadius: BorderRadius.circular(16),
                                            border: Border.all(
                                              color: AppColors.otpNoteBorder,
                                            ),
                                          ),
                                          child: Padding(
                                            padding: const EdgeInsets.all(14),
                                            child: Row(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: <Widget>[
                                                const FlexDuoIcon(
                                                  kind: FlexDuoIconKind.info,
                                                  size: 22,
                                                  strokeColor: AppColors.legalLinkGreen,
                                                ),
                                                const SizedBox(width: 10),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                    children: <Widget>[
                                                      Text(
                                                        l10n.onboardingAllergySafetyTitle,
                                                        style: const TextStyle(
                                                          fontFamily: AppTypography.fontFamily,
                                                          fontSize: 13,
                                                          fontWeight: FontWeight.w700,
                                                          color: AppColors.textInk,
                                                        ),
                                                      ),
                                                      const SizedBox(height: 4),
                                                      Text(
                                                        l10n.onboardingAllergySafetyBody,
                                                        style: const TextStyle(
                                                          fontFamily: AppTypography.fontFamily,
                                                          fontSize: 12.5,
                                                          fontWeight: FontWeight.w500,
                                                          color: AppColors.textMuted,
                                                          height: 1.4,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          SafeArea(
                            top: false,
                            child: Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 480),
                                child: Padding(
                                  padding: const EdgeInsets.fromLTRB(24, 10, 24, 20),
                                  child: OnboardingPrimaryButton(
                                    buttonKey: const Key('onboarding_allergy_next_button'),
                                    label: l10n.onboardingNextAction,
                                    onPressed: _continueToStyle,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

enum _AllergyChipVariant { allergen, neutralPositive }

final class _AllergyChoiceChip extends StatelessWidget {
  const _AllergyChoiceChip({
    this.chipKey,
    required this.label,
    required this.isSelected,
    required this.variant,
    required this.onTap,
  });

  final Key? chipKey;
  final String label;
  final bool isSelected;
  final _AllergyChipVariant variant;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color backgroundColor;
    final Color borderColor;
    final Color textColor;
    final double borderWidth;

    if (!isSelected) {
      backgroundColor = AppColors.surface;
      borderColor = AppColors.stepperInactiveBorder;
      textColor = AppColors.textInk;
      borderWidth = 1.2;
    } else if (variant == _AllergyChipVariant.allergen) {
      backgroundColor = AppColors.dangerSoft;
      borderColor = AppColors.dangerBorder;
      textColor = AppColors.dangerInk;
      borderWidth = 1.2;
    } else {
      backgroundColor = AppColors.softMint;
      borderColor = AppColors.freshMint;
      textColor = AppColors.legalLinkGreen;
      borderWidth = 1.4;
    }

    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: Material(
        color: backgroundColor,
        shape: StadiumBorder(
          side: BorderSide(
            color: borderColor,
            width: borderWidth,
          ),
        ),
        child: InkWell(
          key: chipKey,
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 38),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 9,
              ),
              child: Text(
                label,
                style: TextStyle(
                  fontFamily: AppTypography.fontFamily,
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: textColor,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final class _RemovableAllergyBadge extends StatelessWidget {
  const _RemovableAllergyBadge({
    required this.label,
    required this.removeTooltip,
    required this.onRemove,
  });

  final String label;
  final String removeTooltip;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.dangerSoft,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.dangerBorder,
          width: 1.2,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(left: 14, top: 8, bottom: 8),
            child: Text(
              label,
              style: const TextStyle(
                fontFamily: AppTypography.fontFamily,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.dangerInk,
              ),
            ),
          ),
          Tooltip(
            message: removeTooltip,
            child: InkResponse(
              onTap: onRemove,
              radius: 18,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                child: Icon(
                  Icons.close,
                  size: 15,
                  color: AppColors.dangerInk,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
