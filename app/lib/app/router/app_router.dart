import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/assistant/presentation/screens/assistant_screen.dart';
import '../../features/auth/domain/validators/auth_form_validator.dart';
import '../../features/auth/presentation/screens/legal_terms_privacy_screen.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/register_screen.dart';
import '../../features/auth/presentation/screens/verify_email_otp_screen.dart';
import '../../features/getting_started/presentation/screens/getting_started_screen.dart';
import '../../features/history/domain/entities/journal_entry.dart';
import '../../features/history/presentation/screens/history_screen.dart';
import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/onboarding/presentation/screens/onboarding_allergy_screen.dart';
import '../../features/onboarding/presentation/screens/onboarding_focus_screen.dart';
import '../../features/onboarding/presentation/screens/onboarding_style_screen.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import '../../features/scan/domain/entities/scan_models.dart';
import '../../features/scan/presentation/screens/scan_camera_screen.dart';
import '../../features/scan/presentation/screens/scan_estimation_result_screen.dart';
import '../../features/scan/presentation/screens/scan_label_photo_screen.dart';
import '../../features/scan/presentation/screens/scan_portion_confirm_screen.dart';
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

  /// Jalur halaman lengkap Syarat & Ketentuan dan Kebijakan Privasi (`06-syarat-ketentuan-dan-privasi`).
  static const String legal = '/legal';

  /// Jalur layar Onboarding Fokus Gizi (`07-onboarding-1-fokus`).
  static const String onboardingFocus = '/onboarding/focus';

  /// Jalur layar Onboarding Alergi Makanan (`08-onboarding-2-alergi`).
  static const String onboardingAllergies = '/onboarding/allergies';

  /// Jalur layar Onboarding Gaya Belajar (Desain 09).
  static const String onboardingStyle = '/onboarding/style';

  /// Jalur layar Beranda (Desain 10).
  static const String home = '/home';

  /// Jalur layar Asisten Gizi AI (Desain 11).
  static const String assistant = '/assistant';

  /// Jalur layar Riwayat Jurnal (Desain 16).
  static const String history = '/history';

  /// Jalur layar Profil Saya (Desain 17).
  static const String profile = '/profile';

  /// Jalur layar Kamera Pindai (Desain 12).
  static const String scan = '/scan';

  /// Membuka pemilih foto pada alur pindai yang sama dengan kamera.
  static const String scanGallery = '/scan?source=gallery';

  /// Mengambil satu lampiran yang telah melewati pemeriksaan lokal untuk Asisten.
  static const String scanAttachment = '/assistant/photo';

  /// Jalur layar Konfirmasi Porsi (Desain 13).
  static const String scanConfirm = '/scan/confirm';

  /// Jalur layar Hasil Estimasi (Desain 14).
  static const String scanResult = '/scan/result';

  /// Jalur layar Label Gizi Kemasan (Desain 15).
  static const String scanLabel = '/scan/label';

  /// Menggunakan progres onboarding tersimpan atau memulihkan sesi bila belum diketahui.
  static String forOnboardingStep(int? step) => switch (step) {
    null => splash,
    1 => onboardingFocus,
    2 => onboardingAllergies,
    3 => onboardingStyle,
    _ => home,
  };

  /// Membangun lokasi rute `/verify-email` dengan parameter kueri `email`.
  static String verifyEmailOtpLocation(String email) {
    return Uri(
      path: verifyEmailOtp,
      queryParameters: <String, String>{'email': email.trim()},
    ).toString();
  }

  /// Membangun lokasi rute `/legal` dengan parameter kueri `section`.
  static String legalLocation({
    LegalDocumentSection section = LegalDocumentSection.terms,
  }) {
    return Uri(
      path: legal,
      queryParameters: <String, String>{'section': section.name},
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
        path: AppRoutes.legal,
        name: 'legal',
        builder: (context, state) {
          return LegalTermsPrivacyScreen(
            initialSection: LegalDocumentSection.fromQuery(
              state.uri.queryParameters['section'],
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.onboardingFocus,
        name: 'onboarding-focus',
        builder: (context, state) => const OnboardingFocusScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboardingAllergies,
        name: 'onboarding-allergies',
        builder: (context, state) => const OnboardingAllergyScreen(),
      ),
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
        builder: (context, state) {
          final query = state.uri.queryParameters;
          return AssistantScreen(
            initialScanId: query['scanId'],
            initialScanRevision: int.tryParse(query['scanRevision'] ?? ''),
            initialJournalEntryId: query['journalEntryId'],
            initialContextTitle: query['title'],
            initialPhoto: state.extra is ScanComparisonPhoto
                ? state.extra as ScanComparisonPhoto
                : null,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.scanAttachment,
        pageBuilder: (context, state) => MaterialPage<ScanComparisonPhoto>(
          key: state.pageKey,
          fullscreenDialog: true,
          child: const ScanCameraScreen(returnAttachment: true),
        ),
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
        builder: (context, state) => ScanCameraScreen(
          openGallery: state.uri.queryParameters['source'] == 'gallery',
        ),
      ),
      GoRoute(
        path: AppRoutes.scanConfirm,
        name: 'scan-confirm',
        builder: (context, state) => const ScanPortionConfirmScreen(),
      ),
      GoRoute(
        path: AppRoutes.scanResult,
        name: 'scan-result',
        builder: (context, state) => ScanEstimationResultScreen(
          journalEntry: state.extra is JournalEntry ? state.extra as JournalEntry : null,
        ),
      ),
      GoRoute(
        path: AppRoutes.scanLabel,
        name: 'scan-label',
        redirect: (context, state) => state.extra is ScanCapturedPhoto ? null : AppRoutes.scan,
        builder: (context, state) => ScanLabelPhotoScreen(photo: state.extra as ScanCapturedPhoto),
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
