import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../core/network/network_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../home/presentation/providers/home_providers.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../../profile/presentation/providers/profile_providers.dart';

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
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.center,
            colors: <Color>[
              AppColors.softCardStart,
              AppColors.canvas,
            ],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 16, 10),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        TextButton.icon(
                          onPressed: () {
                            if (context.canPop()) {
                              context.pop();
                            } else {
                              context.go(AppRoutes.onboardingAllergies);
                            }
                          },
                          icon: const Icon(
                            Icons.chevron_left,
                            color: AppColors.textInk,
                            size: 24,
                          ),
                          label: Text(
                            'Kembali',
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              color: AppColors.textInk,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: _isSubmitting
                              ? null
                              : () => unawaited(_completeOnboarding(skipped: true)),
                          child: Text(
                            'Lewati',
                            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              color: AppColors.actionGreen,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(28),
                    ),
                  ),
                  child: SafeArea(
                    top: false,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 420),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              const _OnboardingStepIndicator(),
                              const SizedBox(height: 22),
                              Text(
                                'Sesuaikan gaya asisten & jurnalmu',
                                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                  fontSize: 24,
                                  color: AppColors.textInk,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Pilih cara paling nyaman untuk membaca penjelasan gizi dan ringkasan harianmu.',
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(color: AppColors.textMuted),
                              ),
                              const SizedBox(height: 22),
                              Text(
                                'Gaya penjelasan Asisten AI',
                                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                  color: AppColors.textInk,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 10),
                              _StyleOptionCard(
                                title: 'Ringkas & mudah dipahami',
                                subtitle: 'Poin praktis sehari-hari dalam bahasa santai.',
                                isSelected: _isConciseStyle,
                                onTap: () => setState(() => _isConciseStyle = true),
                              ),
                              const SizedBox(height: 10),
                              _StyleOptionCard(
                                title: 'Detail & lengkap',
                                subtitle: 'Rincian zat gizi dan penjelasan lebih lengkap.',
                                isSelected: !_isConciseStyle,
                                onTap: () => setState(() => _isConciseStyle = false),
                              ),
                              const SizedBox(height: 22),
                              Text(
                                'Jurnal makan harian',
                                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                  color: AppColors.textInk,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: AppColors.limeMist,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: AppColors.softCardBorder,
                                  ),
                                ),
                                child: Row(
                                  children: <Widget>[
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: <Widget>[
                                          Text(
                                            'Aktifkan ringkasan di Beranda',
                                            style: Theme.of(context).textTheme.titleMedium
                                                ?.copyWith(
                                                  color: AppColors.textInk,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            'Tampilkan perkiraan kalori harian tanpa target ketat. Bisa dimatikan kapan saja.',
                                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                              color: AppColors.textMuted,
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
                              FilledButton(
                                onPressed: _isSubmitting
                                    ? null
                                    : () => unawaited(_completeOnboarding(skipped: false)),
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.primaryGreen,
                                  foregroundColor: Colors.white,
                                  minimumSize: const Size.fromHeight(52),
                                  shape: const StadiumBorder(),
                                  textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                child: const Text('Mulai Gunakan seporsee'),
                              ),
                            ],
                          ),
                        ),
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
  }
}

class _OnboardingStepIndicator extends StatelessWidget {
  const _OnboardingStepIndicator();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        _StepCircle(
          label: 'Fokus',
          isActive: false,
          child: const Icon(
            Icons.check,
            size: 16,
            color: AppColors.primaryGreen,
          ),
        ),
        const Expanded(
          child: Padding(
            padding: EdgeInsets.only(bottom: 18),
            child: Divider(thickness: 2, color: AppColors.freshMint),
          ),
        ),
        _StepCircle(
          label: 'Alergi',
          isActive: false,
          child: const Icon(
            Icons.check,
            size: 16,
            color: AppColors.primaryGreen,
          ),
        ),
        const Expanded(
          child: Padding(
            padding: EdgeInsets.only(bottom: 18),
            child: Divider(thickness: 2, color: AppColors.freshMint),
          ),
        ),
        _StepCircle(
          label: 'Gaya',
          isActive: true,
          child: Text(
            '3',
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: AppColors.textInk,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _StepCircle extends StatelessWidget {
  const _StepCircle({
    required this.label,
    required this.isActive,
    required this.child,
  });

  final String label;
  final bool isActive;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: isActive ? AppColors.lightMintCta.withValues(alpha: 0.65) : AppColors.softMint,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.freshMint, width: 1.5),
          ),
          child: Center(child: child),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: isActive ? AppColors.textInk : AppColors.textMuted,
            fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ],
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
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.softMint : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppColors.freshMint : AppColors.borderSubtle,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: AppColors.textInk,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.lightMintCta.withValues(alpha: 0.7)
                    : AppColors.canvas,
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? AppColors.freshMint : AppColors.borderStrong,
                ),
              ),
              child: isSelected
                  ? const Icon(
                      Icons.check,
                      size: 16,
                      color: AppColors.textInk,
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
