import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:seporsee/app/router/app_router.dart';
import 'package:seporsee/core/error/app_exception.dart';
import 'package:seporsee/core/error/result.dart';
import 'package:seporsee/core/theme/app_theme.dart';
import 'package:seporsee/core/widgets/seporsee_brand_mark.dart';
import 'package:seporsee/features/auth/domain/entities/auth_registration.dart';
import 'package:seporsee/features/auth/domain/repositories/auth_repository.dart';
import 'package:seporsee/features/auth/domain/validators/auth_form_validator.dart';
import 'package:seporsee/features/auth/presentation/providers/auth_providers.dart';
import 'package:seporsee/features/auth/presentation/screens/register_screen.dart';
import 'package:seporsee/features/auth/presentation/screens/verify_email_otp_screen.dart';
import 'package:seporsee/features/auth/presentation/widgets/otp_code_input.dart';
import 'package:seporsee/features/onboarding/presentation/screens/onboarding_focus_screen.dart';
import 'package:seporsee/l10n/generated/app_localizations.dart';

final class _FakeOtpAuthRepository implements AuthRepository {
  _FakeOtpAuthRepository({
    this.failVerifyWith,
    this.failResendWith,
    this.failChangeEmailWith,
    this.failGoogleWith,
    this.nextCooldownSeconds = 0,
  });

  final AppException? failVerifyWith;
  final AppException? failResendWith;
  final AppException? failChangeEmailWith;
  final AppException? failGoogleWith;
  final int nextCooldownSeconds;

  String? lastVerifiedEmail;
  String? lastVerifiedCode;
  int verifyCallCount = 0;

  String? lastResentEmail;
  int resendCallCount = 0;

  String? lastChangedFromEmail;
  String? lastChangedToEmail;
  int changeEmailCallCount = 0;

  AuthLegalConsent? lastGoogleConsent;
  int googleCallCount = 0;

  @override
  Future<Result<AuthRegistrationResult>> registerWithEmail(
    EmailRegistrationRequest request,
  ) async {
    return Success<AuthRegistrationResult>(
      AuthRegistrationResult(
        accountId: 'test-email-id',
        nickname: request.nickname,
        email: request.email,
        provider: AuthProviderType.email,
        requiresEmailOtp: true,
      ),
    );
  }

  @override
  Future<Result<AuthRegistrationResult>> registerWithGoogle({
    required AuthLegalConsent legalConsent,
  }) async {
    googleCallCount++;
    lastGoogleConsent = legalConsent;
    if (failGoogleWith != null) {
      return Failure<AuthRegistrationResult>(failGoogleWith!);
    }
    return const Success<AuthRegistrationResult>(
      AuthRegistrationResult(
        accountId: 'test-google-id',
        nickname: 'Pengguna Uji',
        email: 'uji@example.com',
        provider: AuthProviderType.google,
        requiresEmailOtp: false,
      ),
    );
  }

  @override
  Future<Result<EmailOtpVerificationResult>> verifyEmailOtp({
    required String email,
    required String code,
  }) async {
    verifyCallCount++;
    lastVerifiedEmail = email;
    lastVerifiedCode = code;
    if (failVerifyWith != null) {
      return Failure<EmailOtpVerificationResult>(failVerifyWith!);
    }
    return Success<EmailOtpVerificationResult>(
      EmailOtpVerificationResult(
        accountId: 'test-email-id',
        email: email,
        verifiedAt: DateTime.utc(2026, 1, 1),
      ),
    );
  }

  @override
  Future<Result<EmailOtpDispatchResult>> resendEmailOtp({
    required String email,
  }) async {
    resendCallCount++;
    lastResentEmail = email;
    if (failResendWith != null) {
      return Failure<EmailOtpDispatchResult>(failResendWith!);
    }
    return Success<EmailOtpDispatchResult>(
      EmailOtpDispatchResult(
        email: email,
        resendCooldownSeconds: nextCooldownSeconds,
        expiresAt: DateTime.utc(2026, 1, 1, 0, 10),
      ),
    );
  }

  @override
  Future<Result<EmailOtpDispatchResult>> changePendingEmail({
    required String currentEmail,
    required String newEmail,
  }) async {
    changeEmailCallCount++;
    lastChangedFromEmail = currentEmail;
    lastChangedToEmail = newEmail;
    if (failChangeEmailWith != null) {
      return Failure<EmailOtpDispatchResult>(failChangeEmailWith!);
    }
    return Success<EmailOtpDispatchResult>(
      EmailOtpDispatchResult(
        email: newEmail.trim(),
        resendCooldownSeconds: nextCooldownSeconds,
        expiresAt: DateTime.utc(2026, 1, 1, 0, 10),
      ),
    );
  }

  @override
  Future<Result<AuthLoginResult>> signInWithEmail(
    EmailLoginRequest request,
  ) async {
    return Success<AuthLoginResult>(
      AuthLoginResult(
        accountId: 'test-email-id',
        email: request.email,
        provider: AuthProviderType.email,
        requiresEmailOtp: false,
      ),
    );
  }

  @override
  Future<Result<AuthLoginResult>> signInWithGoogle() async {
    return const Success<AuthLoginResult>(
      AuthLoginResult(
        accountId: 'test-google-id',
        email: 'uji@example.com',
        provider: AuthProviderType.google,
        requiresEmailOtp: false,
      ),
    );
  }

  @override
  Future<Result<PasswordResetRequestResult>> requestPasswordReset({
    required String email,
  }) async {
    return Success<PasswordResetRequestResult>(
      PasswordResetRequestResult(requestedAt: DateTime.utc(2026, 1, 1)),
    );
  }

  @override
  Future<Result<void>> confirmPasswordReset({
    required String token,
    required String newPassword,
  }) async {
    return const Success<void>(null);
  }

  @override
  Future<Result<String>> linkGoogleAccount() async {
    return const Success<String>('google@seporsee.id');
  }

  @override
  Future<Result<void>> logout() async {
    return const Success<void>(null);
  }
}

Widget _buildRouterApp({
  required GoRouter router,
  AuthRepository? authRepository,
  int initialCooldownSeconds = 0,
}) {
  return ProviderScope(
    overrides: [
      otpResendCooldownSecondsProvider.overrideWithValue(initialCooldownSeconds),
      if (authRepository != null) authRepositoryProvider.overrideWithValue(authRepository),
    ],
    child: MaterialApp.router(
      theme: AppTheme.light,
      locale: const Locale('id'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      routerConfig: router,
    ),
  );
}

GoRouter _createTestRouter({
  String initialLocation = '/verify-email?email=nadia%40example.com',
}) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.register,
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: AppRoutes.verifyEmailOtp,
        redirect: (context, state) {
          final email = state.uri.queryParameters['email']?.trim() ?? '';
          if (AuthFormValidator.validateEmail(email) != null) {
            return AppRoutes.register;
          }
          return null;
        },
        builder: (context, state) => VerifyEmailOtpScreen(
          email: state.uri.queryParameters['email']!.trim(),
        ),
      ),
      GoRoute(
        path: AppRoutes.onboardingFocus,
        builder: (context, state) => const OnboardingFocusScreen(),
      ),
    ],
  );
}

void main() {
  group('VerifyEmailOtpScreen (04-verifikasi-otp-email)', () {
    testWidgets(
      'menampilkan struktur desain 04-verifikasi-otp-email tanpa data pengisi palsu',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final router = _createTestRouter();
        addTearDown(router.dispose);

        await tester.pumpWidget(_buildRouterApp(router: router));
        await tester.pumpAndSettle();

        expect(find.byType(VerifyEmailOtpScreen), findsOneWidget);
        expect(find.byTooltip('Kembali'), findsOneWidget);
        expect(find.byType(SeporseeHorizontalLockup), findsOneWidget);
        expect(find.text('Verifikasi email'), findsOneWidget);
        expect(
          find.text('Masukkan kode 6 digit untuk mengaktifkan akunmu.'),
          findsOneWidget,
        );
        expect(find.text('nadia@example.com'), findsOneWidget);
        expect(find.text('Ubah'), findsOneWidget);
        expect(find.text('Kode verifikasi (6 digit)'), findsOneWidget);
        expect(find.byType(OtpCodeInput), findsOneWidget);
        expect(find.text('Belum menerima kode? '), findsOneWidget);
        expect(find.text('Cek kotak masuk atau folder spam'), findsOneWidget);
        expect(
          find.text(
            'Daftar atau masuk lewat Google otomatis terverifikasi tanpa perlu kode OTP.',
          ),
          findsOneWidget,
        );
        expect(find.text('Verifikasi & Lanjut'), findsOneWidget);
        expect(find.text('Gunakan akun Google saja'), findsOneWidget);

        // Pastikan tidak ada data contoh palsu dari mockup statis.
        expect(find.text('rafi@seporsee.id'), findsNothing);
        expect(find.text('4'), findsNothing);
        expect(find.text('8'), findsNothing);
        expect(find.text('2'), findsNothing);
      },
    );

    testWidgets(
      'memvalidasi OTP kurang dari 6 digit, menampilkan galat server tanpa menghapus kode, dan mempertahankan angka nol di awal saat berhasil',
      (tester) async {
        final failingRepo = _FakeOtpAuthRepository(
          failVerifyWith: const ValidationException(
            message: 'Kode OTP salah atau sudah kedaluwarsa.',
            code: 'invalid_otp',
          ),
        );
        final router = _createTestRouter();
        addTearDown(router.dispose);

        await tester.pumpWidget(
          _buildRouterApp(router: router, authRepository: failingRepo),
        );
        await tester.pumpAndSettle();

        final submitCta = find.widgetWithText(
          FilledButton,
          'Verifikasi & Lanjut',
        );
        await tester.ensureVisible(submitCta);
        await tester.tap(submitCta);
        await tester.pumpAndSettle();

        expect(
          find.text('Masukkan lengkap 6 digit kode verifikasi.'),
          findsOneWidget,
        );
        expect(failingRepo.verifyCallCount, 0);

        final otpField = find.byKey(const Key('otp_code_input_field'));
        await tester.enterText(otpField, '123');
        await tester.pump();
        await tester.ensureVisible(submitCta);
        await tester.tap(submitCta);
        await tester.pumpAndSettle();

        expect(
          find.text('Masukkan lengkap 6 digit kode verifikasi.'),
          findsOneWidget,
        );
        expect(failingRepo.verifyCallCount, 0);

        await tester.enterText(otpField, '004821');
        await tester.pump();
        await tester.ensureVisible(submitCta);
        await tester.tap(submitCta);
        await tester.pumpAndSettle();

        expect(failingRepo.verifyCallCount, 1);
        expect(failingRepo.lastVerifiedEmail, 'nadia@example.com');
        expect(failingRepo.lastVerifiedCode, '004821');
        expect(
          find.text('Kode OTP salah atau sudah kedaluwarsa.'),
          findsOneWidget,
        );
        expect(tester.widget<TextField>(otpField).controller?.text, '004821');

        final successRepo = _FakeOtpAuthRepository();
        final successRouter = _createTestRouter();
        addTearDown(successRouter.dispose);

        await tester.pumpWidget(
          _buildRouterApp(router: successRouter, authRepository: successRepo),
        );
        await tester.pumpAndSettle();

        await tester.enterText(otpField, '004821');
        await tester.pump();
        await tester.ensureVisible(submitCta);
        await tester.tap(submitCta);
        await tester.pumpAndSettle();

        expect(successRepo.verifyCallCount, 1);
        expect(successRepo.lastVerifiedCode, '004821');
        expect(find.byType(OnboardingFocusScreen), findsOneWidget);
      },
    );

    testWidgets(
      'hitung mundur kirim ulang berjalan hingga 00:00 lalu memicu resendEmailOtp',
      (tester) async {
        final repo = _FakeOtpAuthRepository(nextCooldownSeconds: 2);
        final router = _createTestRouter();
        addTearDown(router.dispose);

        await tester.pumpWidget(
          _buildRouterApp(
            router: router,
            authRepository: repo,
            initialCooldownSeconds: 2,
          ),
        );
        await tester.pump();

        expect(find.text('Kirim ulang (00:02)'), findsOneWidget);
        expect(find.byKey(const Key('otp_resend_button')), findsNothing);

        await tester.pump(const Duration(seconds: 1));
        expect(find.text('Kirim ulang (00:01)'), findsOneWidget);

        await tester.pump(const Duration(seconds: 1));
        expect(find.byKey(const Key('otp_resend_button')), findsOneWidget);

        await tester.ensureVisible(find.byKey(const Key('otp_resend_button')));
        await tester.tap(find.byKey(const Key('otp_resend_button')));
        await tester.pump();
        await tester.pump();

        expect(repo.resendCallCount, 1);
        expect(repo.lastResentEmail, 'nadia@example.com');
        expect(
          find.text(
            'Kode verifikasi baru telah dikirim ke nadia@example.com.',
          ),
          findsOneWidget,
        );
        expect(find.text('Kirim ulang (00:02)'), findsOneWidget);

        // Habiskan sisa timer cooldown sebelum pengujian berakhir.
        await tester.pump(const Duration(seconds: 2));
        expect(find.byKey(const Key('otp_resend_button')), findsOneWidget);

        final failingResendRepo = _FakeOtpAuthRepository(
          failResendWith: const NetworkException(
            message: 'Gagal mengirim ulang kode OTP.',
          ),
        );
        final failingRouter = _createTestRouter();
        addTearDown(failingRouter.dispose);

        await tester.pumpWidget(
          _buildRouterApp(router: failingRouter, authRepository: failingResendRepo),
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.byKey(const Key('otp_resend_button')));
        await tester.tap(find.byKey(const Key('otp_resend_button')));
        await tester.pumpAndSettle();

        expect(failingResendRepo.resendCallCount, 1);
        expect(find.text('Gagal mengirim ulang kode OTP.'), findsOneWidget);
      },
    );

    testWidgets(
      'tombol Ubah memvalidasi email baru, memperbarui alamat tujuan, dan mengosongkan kode OTP',
      (tester) async {
        final repo = _FakeOtpAuthRepository();
        final router = _createTestRouter();
        addTearDown(router.dispose);

        await tester.pumpWidget(
          _buildRouterApp(router: router, authRepository: repo),
        );
        await tester.pumpAndSettle();

        final otpField = find.byKey(const Key('otp_code_input_field'));
        await tester.enterText(otpField, '123');
        await tester.pump();

        await tester.tap(find.byKey(const Key('otp_change_email_button')));
        await tester.pumpAndSettle();

        expect(find.text('Ubah alamat email'), findsOneWidget);

        final emailDialogField = find.byKey(const Key('otp_change_email_field'));
        final saveButton = find.byKey(const Key('otp_change_email_save_button'));

        await tester.enterText(emailDialogField, 'email-salah');
        await tester.tap(saveButton);
        await tester.pumpAndSettle();

        expect(find.text('Format alamat email belum valid.'), findsOneWidget);
        expect(repo.changeEmailCallCount, 0);

        await tester.enterText(emailDialogField, '  sari@example.com  ');
        await tester.tap(saveButton);
        await tester.pumpAndSettle();

        expect(repo.changeEmailCallCount, 1);
        expect(repo.lastChangedFromEmail, 'nadia@example.com');
        expect(repo.lastChangedToEmail, 'sari@example.com');
        expect(find.text('sari@example.com'), findsOneWidget);
        expect(find.text('nadia@example.com'), findsNothing);
        expect(tester.widget<TextField>(otpField).controller?.text, isEmpty);

        final failingChangeRepo = _FakeOtpAuthRepository(
          failChangeEmailWith: const NetworkException(
            message: 'Email sudah digunakan akun lain.',
          ),
        );
        final failingRouter = _createTestRouter();
        addTearDown(failingRouter.dispose);

        await tester.pumpWidget(
          _buildRouterApp(router: failingRouter, authRepository: failingChangeRepo),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('otp_change_email_button')));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('otp_change_email_field')),
          'baru@example.com',
        );
        await tester.tap(find.byKey(const Key('otp_change_email_save_button')));
        await tester.pumpAndSettle();

        expect(failingChangeRepo.changeEmailCallCount, 1);
        expect(find.text('Email sudah digunakan akun lain.'), findsOneWidget);
      },
    );

    testWidgets(
      'tombol Gunakan akun Google saja bernavigasi saat berhasil dan menampilkan galat saat gagal',
      (tester) async {
        final failingRepo = _FakeOtpAuthRepository(
          failGoogleWith: const UnexpectedException(
            message: 'Pemilih akun Google dibatalkan.',
          ),
        );
        final failingRouter = _createTestRouter();
        addTearDown(failingRouter.dispose);

        await tester.pumpWidget(
          _buildRouterApp(router: failingRouter, authRepository: failingRepo),
        );
        await tester.pumpAndSettle();

        final googleCta = find.widgetWithText(
          OutlinedButton,
          'Gunakan akun Google saja',
        );
        await tester.ensureVisible(googleCta);
        await tester.tap(googleCta);
        await tester.pumpAndSettle();

        expect(failingRepo.googleCallCount, 1);
        expect(find.text('Pemilih akun Google dibatalkan.'), findsOneWidget);
        expect(find.byType(VerifyEmailOtpScreen), findsOneWidget);

        final successRepo = _FakeOtpAuthRepository();
        final successRouter = _createTestRouter();
        addTearDown(successRouter.dispose);

        await tester.pumpWidget(
          _buildRouterApp(router: successRouter, authRepository: successRepo),
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(googleCta);
        await tester.tap(googleCta);
        await tester.pumpAndSettle();

        expect(successRepo.googleCallCount, 1);
        expect(
          successRepo.lastGoogleConsent?.termsVersion,
          AuthLegalConsent.currentTermsVersion,
        );
        expect(find.byType(OnboardingFocusScreen), findsOneWidget);
      },
    );

    testWidgets(
      'tombol kembali mengarahkan ke RegisterScreen dan rute tanpa email diarahkan ke RegisterScreen',
      (tester) async {
        final backRouter = _createTestRouter();
        addTearDown(backRouter.dispose);

        await tester.pumpWidget(_buildRouterApp(router: backRouter));
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('Kembali'));
        await tester.pumpAndSettle();

        expect(find.byType(RegisterScreen), findsOneWidget);
        expect(find.byType(VerifyEmailOtpScreen), findsNothing);

        final missingEmailRouter = _createTestRouter(
          initialLocation: AppRoutes.verifyEmailOtp,
        );
        addTearDown(missingEmailRouter.dispose);

        await tester.pumpWidget(_buildRouterApp(router: missingEmailRouter));
        await tester.pumpAndSettle();

        expect(find.byType(RegisterScreen), findsOneWidget);
      },
    );

    testWidgets(
      'tetap responsif tanpa overflow pada ukuran ringkas, lanskap, desktop, dan teks 2x',
      (tester) async {
        final viewports = <Size>[
          const Size(390, 844),
          const Size(360, 560),
          const Size(844, 390),
          const Size(1280, 800),
        ];

        for (final size in viewports) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;

          final router = _createTestRouter();

          await tester.pumpWidget(
            MediaQuery(
              data: MediaQueryData(
                size: size,
                textScaler: const TextScaler.linear(2.0),
              ),
              child: _buildRouterApp(router: router),
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(find.byType(VerifyEmailOtpScreen), findsOneWidget);

          router.dispose();
        }

        tester.view.reset();
      },
    );
  });
}
