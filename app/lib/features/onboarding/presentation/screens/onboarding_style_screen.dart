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
import '../../../home/presentation/providers/home_providers.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../../profile/presentation/providers/profile_providers.dart';
import '../widgets/onboarding_stepper.dart';

/// Layar Onboarding Langkah 3: Gaya Belajar & Jurnal (Desain 09:
/// `09-onboarding-3-gaya-belajar`).
///
/// Menampilkan bilah atas (`Kembali` & `Lewati`), indikator 3 langkah
/// (`Fokus` -> `Alergi` -> `Gaya`), pilihan gaya penjelasan Asisten AI,
/// sakelar `Aktifkan ringkasan di Beranda`, serta tombol `Mulai Gunakan seporsee`.
class OnboardingStyleScreen extends StatefulWidget {
  /// Membuat [OnboardingStyleScreen].
  const OnboardingStyleScreen({super.key});

  @override
  State<OnboardingStyleScreen> createState() => _OnboardingStyleScreenState();
}

class _OnboardingStyleScreenState extends State<OnboardingStyleScreen> {
  bool _isConciseStyle = true;
  bool _enableHomeSummary = true;
  bool _isSubmitting = false;

  Future<void> _completeOnboarding({required bool skipped}) async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);
    try {
      final container = ProviderScope.containerOf(context, listen: false);
      if (container.read(authSessionProvider) != null) {
        final repo = container.read(profileRepositoryProvider);
        await repo.saveOnboardingProgress(
          explanationStyle: skipped
              ? null
              : (_isConciseStyle ? ExplanationStyle.concise : ExplanationStyle.detailed),
          showHomeSummary: skipped ? null : _enableHomeSummary,
          onboardingStep: 4,
        );
        container
          ..invalidate(profileControllerProvider)
          ..invalidate(homeDashboardProvider);
      }
    } catch (_) {
      // Aman bila widget diuji terisolasi tanpa ProviderScope atau saat offline.
    }
    if (!mounted) return;
    setState(() => _isSubmitting = false);
    context.go(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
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
                            TextButton(
                              onPressed: () {
                                if (context.canPop()) {
                                  context.pop();
                                } else {
                                  context.go(AppRoutes.onboardingAllergies);
                                }
                              },
                              style: const ButtonStyle(
                                minimumSize: WidgetStatePropertyAll<Size>(Size(48, 48)),
                                padding: WidgetStatePropertyAll<EdgeInsetsGeometry>(
                                  EdgeInsets.symmetric(horizontal: 8),
                                ),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  FlexDuoIcon(
                                    kind: FlexDuoIconKind.chevronLeft,
                                    size: 22,
                                    strokeColor: AppColors.textInk,
                                  ),
                                  SizedBox(width: 2),
                                  Text(
                                    'Kembali',
                                    style: TextStyle(
                                      fontFamily: AppTypography.fontFamily,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textInk,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            TextButton(
                              onPressed: _isSubmitting
                                  ? null
                                  : () => unawaited(_completeOnboarding(skipped: true)),
                              style: const ButtonStyle(
                                minimumSize: WidgetStatePropertyAll<Size>(Size(48, 48)),
                                padding: WidgetStatePropertyAll<EdgeInsetsGeometry>(
                                  EdgeInsets.symmetric(horizontal: 12),
                                ),
                              ),
                              child: const Text(
                                'Lewati',
                                style: TextStyle(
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
                                    const OnboardingStepper(
                                      currentStep: 3,
                                      focusLabel: 'Fokus',
                                      allergyLabel: 'Alergi',
                                      styleLabel: 'Gaya',
                                    ),
                                    const SizedBox(height: 24),
                                    const Text(
                                      'Sesuaikan gaya asisten & jurnalmu',
                                      style: TextStyle(
                                        fontFamily: AppTypography.fontFamily,
                                        fontSize: 24,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.textInk,
                                        height: 1.24,
                                        letterSpacing: -0.3,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    const Text(
                                      'Pilih cara paling nyaman untuk membaca penjelasan gizi dan ringkasan harianmu.',
                                      style: TextStyle(
                                        fontFamily: AppTypography.fontFamily,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                        color: AppColors.textMuted,
                                        height: 1.45,
                                      ),
                                    ),
                                    const SizedBox(height: 22),
                                    const Text(
                                      'Gaya penjelasan Asisten AI',
                                      style: TextStyle(
                                        fontFamily: AppTypography.fontFamily,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textInk,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    _StyleOptionCard(
                                      title: 'Ringkas & mudah dipahami',
                                      subtitle: 'Poin praktis sehari-hari dalam bahasa santai.',
                                      isSelected: _isConciseStyle,
                                      onTap: () => setState(() => _isConciseStyle = true),
                                    ),
                                    const SizedBox(height: 12),
                                    _StyleOptionCard(
                                      title: 'Detail & lengkap',
                                      subtitle: 'Rincian zat gizi dan penjelasan lebih lengkap.',
                                      isSelected: !_isConciseStyle,
                                      onTap: () => setState(() => _isConciseStyle = false),
                                    ),
                                    const SizedBox(height: 22),
                                    const Text(
                                      'Jurnal makan harian',
                                      style: TextStyle(
                                        fontFamily: AppTypography.fontFamily,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textInk,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 18,
                                        vertical: 16,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.limeMist,
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                          color: AppColors.softCardBorder,
                                        ),
                                      ),
                                      child: Row(
                                        children: <Widget>[
                                          const Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: <Widget>[
                                                Text(
                                                  'Aktifkan ringkasan di Beranda',
                                                  style: TextStyle(
                                                    fontFamily: AppTypography.fontFamily,
                                                    fontSize: 14.5,
                                                    fontWeight: FontWeight.w700,
                                                    color: AppColors.textInk,
                                                  ),
                                                ),
                                                SizedBox(height: 4),
                                                Text(
                                                  'Tampilkan perkiraan kalori harian tanpa target ketat. Bisa dimatikan kapan saja.',
                                                  style: TextStyle(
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
                                          const SizedBox(width: 12),
                                          Switch(
                                            value: _enableHomeSummary,
                                            activeThumbColor: Colors.white,
                                            activeTrackColor: AppColors.primaryGreen,
                                            onChanged: (value) => setState(
                                              () => _enableHomeSummary = value,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 28),
                                    DecoratedBox(
                                      decoration: BoxDecoration(
                                        gradient: _isSubmitting ? null : AppGradients.forestCta,
                                        color: _isSubmitting ? AppColors.borderStrong : null,
                                        borderRadius: BorderRadius.circular(26),
                                        border: Border.all(
                                          color: _isSubmitting
                                              ? AppColors.borderStrong
                                              : AppColors.forestCtaBorder,
                                        ),
                                      ),
                                      child: FilledButton(
                                        onPressed: _isSubmitting
                                            ? null
                                            : () => unawaited(_completeOnboarding(skipped: false)),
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
                                        child: const Text(
                                          'Mulai Gunakan seporsee',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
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

class _StyleOptionCard extends StatelessWidget {
  const _StyleOptionCard({
    required this.title,
    required this.subtitle,
    required this.isSelected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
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
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 78),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Text(
                          title,
                          style: const TextStyle(
                            fontFamily: AppTypography.fontFamily,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textInk,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          style: const TextStyle(
                            fontFamily: AppTypography.fontFamily,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textMuted,
                            height: 1.35,
                          ),
                        ),
                      ],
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
    );
  }
}
