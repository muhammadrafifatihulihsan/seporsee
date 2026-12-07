import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/assistant/presentation/screens/assistant_screen.dart';
import '../../features/history/presentation/screens/history_screen.dart';
import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/onboarding/presentation/screens/onboarding_style_screen.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import '../../features/scan/presentation/screens/scan_camera_screen.dart';
import '../../features/scan/presentation/screens/scan_estimation_result_screen.dart';
import '../../features/scan/presentation/screens/scan_nutrition_label_screen.dart';
import '../../features/scan/presentation/screens/scan_portion_confirm_screen.dart';

/// Menyimpan konstanta jalur rute deklaratif aplikasi seporsee.
abstract final class AppRoutes {
  /// Jalur layar Onboarding Gaya Belajar (Desain 09).
  static const String onboardingStyle = '/onboarding/style';

  /// Jalur layar Beranda (Desain 10).
  static const String home = '/';

  /// Jalur layar Asisten Gizi AI (Desain 11).
  static const String assistant = '/assistant';

  /// Jalur layar Riwayat Jurnal (Desain 16).
  static const String history = '/history';

  /// Jalur layar Profil Saya (Desain 17).
  static const String profile = '/profile';

  /// Jalur layar Kamera Pindai (Desain 12).
  static const String scan = '/scan';

  /// Jalur layar Konfirmasi Porsi (Desain 13).
  static const String scanConfirm = '/scan/confirm';

  /// Jalur layar Hasil Estimasi (Desain 14).
  static const String scanResult = '/scan/result';

  /// Jalur layar Label Gizi Kemasan (Desain 15).
  static const String scanLabel = '/scan/label';
}

/// Provider untuk instans [GoRouter] utama aplikasi.
final Provider<GoRouter> appRouterProvider = Provider<GoRouter>(
  (ref) => GoRouter(
    initialLocation: AppRoutes.home,
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.onboardingStyle,
        name: 'onboarding-style',
        builder: (context, state) => const OnboardingStyleScreen(),
      ),
      GoRoute(
        path: AppRoutes.home,
        name: 'home',
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.assistant,
        name: 'assistant',
        builder: (context, state) => const AssistantScreen(),
      ),
      GoRoute(
        path: AppRoutes.history,
        name: 'history',
        builder: (context, state) => const HistoryScreen(),
      ),
      GoRoute(
        path: AppRoutes.profile,
        name: 'profile',
        builder: (context, state) => const ProfileScreen(),
      ),
      GoRoute(
        path: AppRoutes.scan,
        name: 'scan',
        builder: (context, state) => const ScanCameraScreen(),
      ),
      GoRoute(
        path: AppRoutes.scanConfirm,
        name: 'scan-confirm',
        builder: (context, state) => const ScanPortionConfirmScreen(),
      ),
      GoRoute(
        path: AppRoutes.scanResult,
        name: 'scan-result',
        builder: (context, state) => const ScanEstimationResultScreen(),
      ),
      GoRoute(
        path: AppRoutes.scanLabel,
        name: 'scan-label',
        builder: (context, state) => const ScanNutritionLabelScreen(),
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                'Halaman tidak ditemukan',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                'Periksa kembali alamat halaman atau kembali ke beranda awal.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => context.go(AppRoutes.home),
                child: const Text('Kembali ke beranda'),
              ),
            ],
          ),
        ),
      ),
    ),
  ),
);
