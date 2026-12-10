import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_gradients.dart';
import '../../../../core/widgets/seporsee_brand_mark.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/entities/splash_startup_outcome.dart';
import '../providers/splash_providers.dart';

/// Layar pembuka resmi (`01-splash-screen`) aplikasi seporsee.
///
/// Menampilkan gradien latar mint lembut, ikon dan wordmark resmi `seporsee`,
/// slogan produk, serta indikator pemuatan minimalis di area aman bawah dengan
/// penanganan kondisi galat jaringan dan preferensi pengurangan gerak.
final class SplashScreen extends ConsumerStatefulWidget {
  /// Membuat widget [SplashScreen].
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

final class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  static const Duration _totalProgressDuration = Duration(milliseconds: 1100);
  static const Duration _initialFillDuration = Duration(milliseconds: 850);
  static const Duration _completionFillDuration = Duration(milliseconds: 280);
  static const Duration _minVisibleFillDuration = Duration(milliseconds: 820);

  late final AnimationController _progressController;
  late final Animation<double> _brandOpacity;

  bool _initialized = false;
  bool _isCompleting = false;
  bool _hasNavigated = false;

  @override
  void initState() {
    super.initState();
    _progressController = AnimationController(
      vsync: this,
      duration: _totalProgressDuration,
    );
    _brandOpacity = CurvedAnimation(
      parent: _progressController,
      curve: const Interval(0.0, 0.35, curve: Curves.easeOut),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) {
      return;
    }
    _initialized = true;
    _startLoadingProgress();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _handleStartupState(ref.read(splashStartupProvider));
    });
  }

  @override
  void dispose() {
    _progressController.dispose();
    super.dispose();
  }

  void _startLoadingProgress() {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (disableAnimations) {
      _progressController.value = 0.60;
      return;
    }

    _progressController.value = 0.0;
    unawaited(
      _progressController.animateTo(
        0.85,
        duration: _initialFillDuration,
        curve: Curves.easeOutCubic,
      ),
    );
  }

  void _handleStartupState(AsyncValue<SplashStartupOutcome> state) {
    if (!mounted || _hasNavigated) {
      return;
    }

    switch (state) {
      case AsyncData<SplashStartupOutcome>(:final value):
        switch (value) {
          case SplashStartupReady(:final destination):
            unawaited(_completeAndNavigate(destination));
          case SplashSessionExpired(:final fallbackDestination):
            unawaited(_completeAndNavigate(fallbackDestination));
          case SplashNetworkFailure():
            _progressController.stop();
        }
      case AsyncError():
        _progressController.stop();
      case AsyncLoading():
        break;
    }
  }

  Future<void> _completeAndNavigate(SplashDestination destination) async {
    if (_isCompleting || _hasNavigated || !mounted) {
      return;
    }
    _isCompleting = true;

    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (disableAnimations) {
      _progressController.value = 1.0;
    } else {
      final remainingDuration = _progressController.value < 0.72
          ? _minVisibleFillDuration
          : _completionFillDuration;
      await _progressController.animateTo(
        1.0,
        duration: remainingDuration,
        curve: Curves.easeInOutCubic,
      );
    }

    if (!mounted || _hasNavigated) {
      return;
    }
    _hasNavigated = true;
    context.go(_routeFor(destination));
  }

  String _routeFor(SplashDestination destination) {
    return switch (destination) {
      SplashDestination.gettingStarted => AppRoutes.gettingStarted,
      SplashDestination.login => AppRoutes.login,
      SplashDestination.onboardingFocus => AppRoutes.onboardingFocus,
      SplashDestination.onboardingAllergies => AppRoutes.onboardingAllergies,
      SplashDestination.onboardingStyle => AppRoutes.onboardingStyle,
      SplashDestination.home => AppRoutes.home,
    };
  }

  void _retryStartup() {
    _isCompleting = false;
    _hasNavigated = false;
    _startLoadingProgress();
    ref.invalidate(splashStartupProvider);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final startupState = ref.watch(splashStartupProvider);

    ref.listen<AsyncValue<SplashStartupOutcome>>(
      splashStartupProvider,
      (_, next) => _handleStartupState(next),
    );

    final failureMessage = switch (startupState) {
      AsyncData<SplashStartupOutcome>(
        value: SplashNetworkFailure(:final message),
      ) =>
        message,
      AsyncError() => l10n.splashNetworkErrorBody,
      _ => null,
    };

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
      ),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: AppGradients.splashAir,
        ),
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minWidth: constraints.maxWidth,
                      minHeight: constraints.maxHeight,
                    ),
                    child: IntrinsicHeight(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: <Widget>[
                          const Spacer(flex: 5),
                          const SizedBox(height: 24),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            child: AnimatedBuilder(
                              animation: _brandOpacity,
                              builder: (context, child) {
                                final opacity = disableAnimations
                                    ? 1.0
                                    : _brandOpacity.value.clamp(0.0, 1.0);
                                return Opacity(
                                  opacity: opacity,
                                  child: child,
                                );
                              },
                              child: _SplashBrandLockup(
                                appName: l10n.appName,
                                tagline: l10n.appTagline,
                              ),
                            ),
                          ),
                          const SizedBox(height: 32),
                          const Spacer(flex: 6),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(24, 0, 24, 36),
                            child: failureMessage != null
                                ? _SplashErrorSection(
                                    title: l10n.splashNetworkErrorTitle,
                                    message: failureMessage,
                                    retryLabel: l10n.splashRetryAction,
                                    onRetry: _retryStartup,
                                  )
                                : AnimatedBuilder(
                                    animation: _progressController,
                                    builder: (context, _) {
                                      return _SplashProgressBar(
                                        progress: _progressController.value,
                                        semanticsLabel: l10n.splashLoadingStatus,
                                      );
                                    },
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
      ),
    );
  }
}

final class _SplashBrandLockup extends StatelessWidget {
  const _SplashBrandLockup({
    required this.appName,
    required this.tagline,
  });

  final String appName;
  final String tagline;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Semantics(
          header: true,
          label: appName,
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              SeporseeAppIcon(size: 96),
              SizedBox(height: 22),
              SeporseeWordmark(width: 164),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text(
          tagline,
          textAlign: TextAlign.center,
          style: textTheme.bodyLarge?.copyWith(
            fontSize: 15.5,
            fontWeight: FontWeight.w600,
            color: AppColors.textMuted,
            height: 1.35,
          ),
        ),
      ],
    );
  }
}

final class _SplashProgressBar extends StatelessWidget {
  const _SplashProgressBar({
    required this.progress,
    required this.semanticsLabel,
  });

  static const double _width = 140;
  static const double _height = 6;

  final double progress;
  final String semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final clamped = progress.clamp(0.0, 1.0);

    return Semantics(
      label: semanticsLabel,
      value: '${(clamped * 100).round()}%',
      child: ExcludeSemantics(
        child: SizedBox(
          width: _width,
          height: _height,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.splashTrack,
              borderRadius: BorderRadius.circular(3),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: Align(
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: clamped,
                  heightFactor: 1.0,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: AppGradients.lightMintCta,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final class _SplashErrorSection extends StatelessWidget {
  const _SplashErrorSection({
    required this.title,
    required this.message,
    required this.retryLabel,
    required this.onRetry,
  });

  final String title;
  final String message;
  final String retryLabel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      liveRegion: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              title,
              textAlign: TextAlign.center,
              style: textTheme.titleMedium?.copyWith(
                color: AppColors.danger,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: onRetry,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primaryGreen,
                foregroundColor: AppColors.surface,
                minimumSize: const Size(160, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(retryLabel),
            ),
          ],
        ),
      ),
    );
  }
}
