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
import '../../../../core/widgets/seporsee_brand_mark.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../profile/presentation/providers/profile_providers.dart';
import '../../domain/entities/onboarding_preferences.dart';
import '../providers/onboarding_providers.dart';
import '../widgets/onboarding_stepper.dart';

/// Layar Onboarding Langkah 1: Pemilihan fokus gizi (`07-onboarding-1-fokus`).
final class OnboardingFocusScreen extends ConsumerWidget {
  /// Membuat widget [OnboardingFocusScreen].
  const OnboardingFocusScreen({super.key});

  Future<void> _continueToAllergies(BuildContext context, WidgetRef ref) async {
    if (ref.read(authSessionProvider) != null) {
      final focuses = ref
          .read(onboardingDraftProvider)
          .selectedFocuses
          .map((item) => item.toNutritionFocus())
          .toList(growable: false);
      unawaited(
        ref
            .read(profileRepositoryProvider)
            .saveOnboardingProgress(focuses: focuses, onboardingStep: 2),
      );
    }
    if (!context.mounted) return;
    unawaited(context.push(AppRoutes.onboardingAllergies));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final draft = ref.watch(onboardingDraftProvider);

    final options = <({OnboardingFocusOption option, String title, String subtitle})>[
      (
        option: OnboardingFocusOption.dailyNutrition,
        title: l10n.onboardingFocusDailyTitle,
        subtitle: l10n.onboardingFocusDailySubtitle,
      ),
      (
        option: OnboardingFocusOption.packagedLabels,
        title: l10n.onboardingFocusLabelTitle,
        subtitle: l10n.onboardingFocusLabelSubtitle,
      ),
      (
        option: OnboardingFocusOption.localIndonesianFood,
        title: l10n.onboardingFocusLocalTitle,
        subtitle: l10n.onboardingFocusLocalSubtitle,
      ),
      (
        option: OnboardingFocusOption.dailyMealJournal,
        title: l10n.onboardingFocusJournalTitle,
        subtitle: l10n.onboardingFocusJournalSubtitle,
      ),
    ];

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
                        padding: const EdgeInsets.fromLTRB(20, 8, 12, 10),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            Expanded(
                              child: Row(
                                children: <Widget>[
                                  const SeporseeAppIcon(size: 30),
                                  const SizedBox(width: 10),
                                  Flexible(
                                    child: Text(
                                      l10n.onboardingStepCounter(1, 3),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontFamily: AppTypography.fontFamily,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            TextButton(
                              key: const Key('onboarding_focus_skip_button'),
                              onPressed: () => unawaited(_continueToAllergies(context, ref)),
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
                                style: const TextStyle(
                                  fontFamily: AppTypography.fontFamily,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.legalLinkGreen,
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
                      child: SingleChildScrollView(
                        child: SafeArea(
                          top: false,
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 480),
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: <Widget>[
                                    OnboardingStepper(
                                      currentStep: 1,
                                      focusLabel: l10n.onboardingStepFocus,
                                      allergyLabel: l10n.onboardingStepAllergy,
                                      styleLabel: l10n.onboardingStepStyle,
                                    ),
                                    const SizedBox(height: 24),
                                    Semantics(
                                      header: true,
                                      child: Text(
                                        l10n.onboardingFocusTitle,
                                        style: const TextStyle(
                                          fontFamily: AppTypography.fontFamily,
                                          fontSize: 23.5,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.textInk,
                                          height: 1.24,
                                          letterSpacing: -0.3,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      l10n.onboardingFocusSubtitle,
                                      style: const TextStyle(
                                        fontFamily: AppTypography.fontFamily,
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w500,
                                        color: AppColors.textMuted,
                                        height: 1.4,
                                      ),
                                    ),
                                    const SizedBox(height: 22),
                                    for (var i = 0; i < options.length; i++) ...<Widget>[
                                      _FocusOptionCard(
                                        cardKey: Key(
                                          'onboarding_focus_option_${options[i].option.name}',
                                        ),
                                        title: options[i].title,
                                        subtitle: options[i].subtitle,
                                        isSelected: draft.selectedFocuses.contains(
                                          options[i].option,
                                        ),
                                        onTap: () => ref
                                            .read(onboardingDraftProvider.notifier)
                                            .toggleFocus(options[i].option),
                                      ),
                                      if (i < options.length - 1) const SizedBox(height: 14),
                                    ],
                                    const SizedBox(height: 28),
                                    DecoratedBox(
                                      decoration: BoxDecoration(
                                        gradient: AppGradients.forestCta,
                                        borderRadius: BorderRadius.circular(26),
                                        border: Border.all(
                                          color: AppColors.forestCtaBorder,
                                        ),
                                      ),
                                      child: FilledButton(
                                        key: const Key('onboarding_focus_next_button'),
                                        onPressed: () =>
                                            unawaited(_continueToAllergies(context, ref)),
                                        style: const ButtonStyle(
                                          backgroundColor: WidgetStatePropertyAll<Color>(
                                            Colors.transparent,
                                          ),
                                          shadowColor: WidgetStatePropertyAll<Color>(
                                            Colors.transparent,
                                          ),
                                          foregroundColor: WidgetStatePropertyAll<Color>(
                                            AppColors.surface,
                                          ),
                                          minimumSize: WidgetStatePropertyAll<Size>(
                                            Size.fromHeight(52),
                                          ),
                                          shape: WidgetStatePropertyAll<OutlinedBorder>(
                                            StadiumBorder(),
                                          ),
                                          padding: WidgetStatePropertyAll<EdgeInsetsGeometry>(
                                            EdgeInsets.symmetric(
                                              horizontal: 24,
                                              vertical: 14,
                                            ),
                                          ),
                                        ),
                                        child: Text(
                                          l10n.onboardingNextAction,
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            fontFamily: AppTypography.fontFamily,
                                            fontSize: 15.5,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.surface,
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

final class _FocusOptionCard extends StatelessWidget {
  const _FocusOptionCard({
    required this.cardKey,
    required this.title,
    required this.subtitle,
    required this.isSelected,
    required this.onTap,
  });

  final Key cardKey;
  final String title;
  final String subtitle;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      checked: isSelected,
      label: '$title. $subtitle',
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: Ink(
          decoration: BoxDecoration(
            gradient: isSelected ? AppGradients.softLimeMintCard : null,
            color: isSelected ? null : AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isSelected ? AppColors.freshMint : AppColors.borderSubtle,
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: InkWell(
            key: cardKey,
            onTap: onTap,
            borderRadius: BorderRadius.circular(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 78),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: ExcludeSemantics(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            Text(
                              title,
                              style: const TextStyle(
                                fontFamily: AppTypography.fontFamily,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textInk,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              subtitle,
                              style: const TextStyle(
                                fontFamily: AppTypography.fontFamily,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textMuted,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: isSelected ? AppGradients.lightMintCta : null,
                        color: isSelected ? null : AppColors.authSegmentTrack,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected ? AppColors.freshMint : AppColors.stepperInactiveBorder,
                          width: isSelected ? 1 : 1.2,
                        ),
                      ),
                      child: SizedBox(
                        width: 24,
                        height: 24,
                        child: isSelected
                            ? const Icon(
                                Icons.check,
                                size: 15,
                                color: AppColors.textInk,
                              )
                            : null,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
