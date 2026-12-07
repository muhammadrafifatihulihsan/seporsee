import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/domain/validators/auth_form_validator.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/register_screen.dart';
import '../../features/auth/presentation/screens/verify_email_otp_screen.dart';
import '../../features/getting_started/presentation/screens/getting_started_screen.dart';
import '../../features/home/presentation/screens/home_placeholder_screen.dart';
import '../../features/splash/presentation/screens/splash_screen.dart';

/// Menyimpan konstanta jalur rute deklaratif aplikasi seporsee.
abstract final class AppRoutes {
  /// Jalur layar pembuka (`01-splash-screen`).
  static const String splash = '/';

  /// Jalur layar pembuka editorial (`02-getting-started`).
  static const String gettingStarted = '/getting-started';

  /// Jalur pendaftaran akun baru (`03-daftar-akun`).
  static const String register = '/register';

  /// Jalur masuk akun terdaftar (`05-login-masuk`).
  static const String login = '/login';

  /// Jalur verifikasi kode OTP email 6 digit (`04-verifikasi-otp-email`).
  static const String verifyEmailOtp = '/verify-email';

  /// Jalur beranda awal aplikasi.
  static const String home = '/home';

  /// Membangun lokasi rute `/verify-email` dengan parameter kueri `email`.
  static String verifyEmailOtpLocation(String email) {
    return Uri(
      path: verifyEmailOtp,
      queryParameters: <String, String>{'email': email.trim()},
    ).toString();
  }
}

/// Provider untuk instans [GoRouter] utama aplikasi.
final Provider<GoRouter> appRouterProvider = Provider<GoRouter>(
  (ref) => GoRouter(
    initialLocation: AppRoutes.splash,
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.splash,
        name: 'splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.gettingStarted,
        name: 'getting-started',
        builder: (context, state) => const GettingStartedScreen(),
      ),
      GoRoute(
        path: AppRoutes.register,
        name: 'register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.verifyEmailOtp,
        name: 'verify-email',
        redirect: (context, state) {
          final email = state.uri.queryParameters['email']?.trim() ?? '';
          if (AuthFormValidator.validateEmail(email) != null) {
            return AppRoutes.register;
          }
          return null;
        },
        builder: (context, state) {
          final email = state.uri.queryParameters['email']!.trim();
          return VerifyEmailOtpScreen(email: email);
        },
      ),
      GoRoute(
        path: AppRoutes.home,
        name: 'home',
        builder: (context, state) => const HomePlaceholderScreen(),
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
