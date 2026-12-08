import 'package:flutter/gestures.dart';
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
import 'package:seporsee/features/auth/presentation/screens/legal_terms_privacy_screen.dart';
import 'package:seporsee/features/auth/presentation/screens/login_screen.dart';
import 'package:seporsee/features/auth/presentation/screens/register_screen.dart';
import 'package:seporsee/features/auth/presentation/screens/verify_email_otp_screen.dart';
import 'package:seporsee/features/getting_started/presentation/screens/getting_started_screen.dart';
import 'package:seporsee/features/home/presentation/screens/home_placeholder_screen.dart';
import 'package:seporsee/l10n/generated/app_localizations.dart';

final class _RecordingLoginRepository implements AuthRepository {
  _RecordingLoginRepository({
    this.failLoginWith,
    this.failGoogleWith,
    this.failResetWith,
    this.requireEmailOtpOnLogin = false,
  });

  final AppException? failLoginWith;
  final AppException? failGoogleWith;
  final AppException? failResetWith;
  final bool requireEmailOtpOnLogin;

  EmailLoginRequest? lastLoginRequest;
  int loginCallCount = 0;

  int googleCallCount = 0;

  String? lastResetEmail;
  int resetCallCount = 0;

  @override
  Future<Result<AuthLoginResult>> signInWithEmail(
    EmailLoginRequest request,
  ) async {
    loginCallCount++;
    lastLoginRequest = request;
    if (failLoginWith != null) {
      return Failure<AuthLoginResult>(failLoginWith!);
    }
    return Success<AuthLoginResult>(
      AuthLoginResult(
        accountId: 'test-login-id',
        email: request.email,
        provider: AuthProviderType.email,
        requiresEmailOtp: requireEmailOtpOnLogin,
      ),
    );
  }

  @override
  Future<Result<AuthLoginResult>> signInWithGoogle() async {
    googleCallCount++;
    if (failGoogleWith != null) {
      return Failure<AuthLoginResult>(failGoogleWith!);
    }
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
    resetCallCount++;
    lastResetEmail = email;
    if (failResetWith != null) {
      return Failure<PasswordResetRequestResult>(failResetWith!);
    }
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
    return Success<EmailOtpDispatchResult>(
      EmailOtpDispatchResult(
        email: email,
        resendCooldownSeconds: 0,
        expiresAt: DateTime.utc(2026, 1, 1, 0, 10),
      ),
    );
  }

  @override
  Future<Result<EmailOtpDispatchResult>> changePendingEmail({
    required String currentEmail,
    required String newEmail,
  }) async {
    return Success<EmailOtpDispatchResult>(
      EmailOtpDispatchResult(
        email: newEmail,
        resendCooldownSeconds: 0,
        expiresAt: DateTime.utc(2026, 1, 1, 0, 10),
      ),
    );
  }
}

Widget _buildRouterApp({
  required GoRouter router,
  AuthRepository? authRepository,
}) {
  return ProviderScope(
    overrides: [
      otpResendCooldownSecondsProvider.overrideWithValue(0),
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

GoRouter _createTestRouter() {
  return GoRouter(
    initialLocation: AppRoutes.login,
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.gettingStarted,
        builder: (context, state) => const GettingStartedScreen(),
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.legal,
        builder: (context, state) {
          return LegalTermsPrivacyScreen(
            initialSection: LegalDocumentSection.fromQuery(
              state.uri.queryParameters['section'],
            ),
          );
        },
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
        path: AppRoutes.home,
        builder: (context, state) => const HomePlaceholderScreen(),
      ),
    ],
  );
}

void main() {
  group('LoginScreen (05-login-masuk)', () {
    testWidgets(
      'menampilkan struktur desain 05-login-masuk tanpa data pengisi palsu',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final router = _createTestRouter();
        addTearDown(router.dispose);

        await tester.pumpWidget(_buildRouterApp(router: router));
        await tester.pumpAndSettle();

        expect(find.byType(LoginScreen), findsOneWidget);
        expect(find.byTooltip('Kembali'), findsOneWidget);
        expect(find.byType(SeporseeHorizontalLockup), findsOneWidget);
        expect(find.text('Lanjutkan catatan & preferensi gizimu.'), findsOneWidget);
        expect(find.text('Buat Akun'), findsOneWidget);
        expect(find.text('Email'), findsOneWidget);
        expect(find.text('Kata sandi'), findsOneWidget);
        expect(find.text('Lupa kata sandi?'), findsOneWidget);
        expect(find.widgetWithText(FilledButton, 'Masuk'), findsOneWidget);
        expect(find.text('atau'), findsOneWidget);
        expect(find.text('Masuk dengan Google'), findsOneWidget);
        expect(find.text('Dengan masuk, kamu menyetujui'), findsOneWidget);

        // Pastikan tidak ada data contoh palsu pada kolom input.
        expect(find.text('rafi@seporsee.id'), findsNothing);
      },
    );

    testWidgets(
      'tab Buat Akun mengarahkan ke RegisterScreen dan tombol kembali ke GettingStartedScreen',
      (tester) async {
        final router = _createTestRouter();
        addTearDown(router.dispose);

        await tester.pumpWidget(_buildRouterApp(router: router));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Buat Akun'));
        await tester.pumpAndSettle();
        expect(find.byType(RegisterScreen), findsOneWidget);

        await tester.tap(find.text('Masuk'));
        await tester.pumpAndSettle();
        expect(find.byType(LoginScreen), findsOneWidget);

        await tester.tap(find.byTooltip('Kembali'));
        await tester.pumpAndSettle();
        expect(find.byType(GettingStartedScreen), findsOneWidget);
      },
    );

    testWidgets(
      'memvalidasi kolom masuk, mengubah visibilitas sandi, dan menangani galat tanpa menghapus email',
      (tester) async {
        final failingRepo = _RecordingLoginRepository(
          failLoginWith: const ValidationException(
            message: 'Email atau kata sandi tidak sesuai.',
            code: 'invalid_credentials',
          ),
        );
        final router = _createTestRouter();
        addTearDown(router.dispose);

        await tester.pumpWidget(
          _buildRouterApp(router: router, authRepository: failingRepo),
        );
        await tester.pumpAndSettle();

        final submitCta = find.widgetWithText(FilledButton, 'Masuk');
        await tester.ensureVisible(submitCta);
        await tester.tap(submitCta);
        await tester.pumpAndSettle();

        expect(find.text('Email wajib diisi.'), findsOneWidget);
        expect(find.text('Kata sandi wajib diisi.'), findsOneWidget);
        expect(failingRepo.loginCallCount, 0);

        final emailField = find.byKey(const Key('login_email_field'));
        final passwordField = find.byKey(const Key('login_password_field'));

        await tester.enterText(emailField, 'salah-format');
        await tester.enterText(passwordField, 'sandi pendek');
        await tester.ensureVisible(submitCta);
        await tester.tap(submitCta);
        await tester.pumpAndSettle();

        expect(find.text('Format alamat email belum valid.'), findsOneWidget);
        expect(failingRepo.loginCallCount, 0);

        expect(tester.widget<TextField>(passwordField).obscureText, isTrue);
        await tester.tap(find.byTooltip('Tampilkan kata sandi'));
        await tester.pump();
        expect(tester.widget<TextField>(passwordField).obscureText, isFalse);

        await tester.enterText(emailField, '  nadia@example.com  ');
        await tester.enterText(passwordField, 'kata sandi valid');
        await tester.ensureVisible(submitCta);
        await tester.tap(submitCta);
        await tester.pumpAndSettle();

        expect(failingRepo.loginCallCount, 1);
        expect(failingRepo.lastLoginRequest?.email, 'nadia@example.com');
        expect(failingRepo.lastLoginRequest?.password, 'kata sandi valid');
        expect(find.text('Email atau kata sandi tidak sesuai.'), findsOneWidget);
        expect(
          tester.widget<TextField>(emailField).controller?.text,
          '  nadia@example.com  ',
        );
      },
    );

    testWidgets(
      'masuk email berhasil menuju HomePlaceholderScreen dan akun belum terverifikasi menuju VerifyEmailOtpScreen',
      (tester) async {
        final verifiedRepo = _RecordingLoginRepository();
        final verifiedRouter = _createTestRouter();
        addTearDown(verifiedRouter.dispose);

        await tester.pumpWidget(
          _buildRouterApp(router: verifiedRouter, authRepository: verifiedRepo),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('login_email_field')),
          'nadia@example.com',
        );
        await tester.enterText(
          find.byKey(const Key('login_password_field')),
          'frasa sandi aman sekali',
        );

        final submitCta = find.widgetWithText(FilledButton, 'Masuk');
        await tester.ensureVisible(submitCta);
        await tester.tap(submitCta);
        await tester.pumpAndSettle();

        expect(verifiedRepo.loginCallCount, 1);
        expect(find.byType(HomePlaceholderScreen), findsOneWidget);

        final unverifiedRepo = _RecordingLoginRepository(
          requireEmailOtpOnLogin: true,
        );
        final otpRouter = _createTestRouter();
        addTearDown(otpRouter.dispose);

        await tester.pumpWidget(
          _buildRouterApp(router: otpRouter, authRepository: unverifiedRepo),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('login_email_field')),
          'belum-otp@example.com',
        );
        await tester.enterText(
          find.byKey(const Key('login_password_field')),
          'frasa sandi aman sekali',
        );

        await tester.ensureVisible(submitCta);
        await tester.tap(submitCta);
        await tester.pumpAndSettle();

        expect(unverifiedRepo.loginCallCount, 1);
        expect(find.byType(VerifyEmailOtpScreen), findsOneWidget);
        expect(find.text('belum-otp@example.com'), findsOneWidget);
      },
    );

    testWidgets(
      'Lupa kata sandi? memvalidasi email, menampilkan galat server, dan memberi pesan netral saat berhasil',
      (tester) async {
        final failingRepo = _RecordingLoginRepository(
          failResetWith: const NetworkException(
            message: 'Layanan sementara sibuk.',
          ),
        );
        final router = _createTestRouter();
        addTearDown(router.dispose);

        await tester.pumpWidget(
          _buildRouterApp(router: router, authRepository: failingRepo),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('login_email_field')),
          'salah',
        );
        await tester.tap(find.byKey(const Key('login_forgot_password_button')));
        await tester.pumpAndSettle();

        expect(find.text('Atur ulang kata sandi'), findsOneWidget);

        final dialogEmailField = find.byKey(const Key('forgot_password_email_field'));
        final dialogSubmit = find.byKey(const Key('forgot_password_submit_button'));

        await tester.tap(dialogSubmit);
        await tester.pumpAndSettle();
        expect(find.text('Format alamat email belum valid.'), findsOneWidget);
        expect(failingRepo.resetCallCount, 0);

        await tester.enterText(dialogEmailField, 'nadia@example.com');
        await tester.tap(dialogSubmit);
        await tester.pumpAndSettle();

        expect(failingRepo.resetCallCount, 1);
        expect(find.text('Layanan sementara sibuk.'), findsOneWidget);

        await tester.tap(find.widgetWithText(TextButton, 'Batal'));
        await tester.pumpAndSettle();

        final successRepo = _RecordingLoginRepository();
        final successRouter = _createTestRouter();
        addTearDown(successRouter.dispose);

        await tester.pumpWidget(
          _buildRouterApp(router: successRouter, authRepository: successRepo),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('login_email_field')),
          '  nadia@example.com  ',
        );
        await tester.tap(find.byKey(const Key('login_forgot_password_button')));
        await tester.pumpAndSettle();

        await tester.tap(dialogSubmit);
        await tester.pumpAndSettle();

        expect(successRepo.resetCallCount, 1);
        expect(successRepo.lastResetEmail, 'nadia@example.com');
        expect(
          find.text(
            'Jika alamat email terdaftar, instruksi pengaturan ulang kata sandi telah dikirim. Periksa kotak masuk atau folder spam.',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Masuk dengan Google bernavigasi langsung saat berhasil dan menampilkan galat saat gagal',
      (tester) async {
        final failingRepo = _RecordingLoginRepository(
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
          'Masuk dengan Google',
        );
        await tester.ensureVisible(googleCta);
        await tester.tap(googleCta);
        await tester.pumpAndSettle();

        expect(failingRepo.googleCallCount, 1);
        expect(find.text('Pemilih akun Google dibatalkan.'), findsOneWidget);
        expect(find.byType(LoginScreen), findsOneWidget);

        final successRepo = _RecordingLoginRepository();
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
        expect(find.byType(HomePlaceholderScreen), findsOneWidget);
      },
    );

    testWidgets(
      'tautan Syarat & Ketentuan dan Kebijakan Privasi membuka LegalTermsPrivacyScreen',
      (tester) async {
        final router = _createTestRouter();
        addTearDown(router.dispose);

        await tester.pumpWidget(_buildRouterApp(router: router));
        await tester.pumpAndSettle();

        final richTextFinder = find.byWidgetPredicate(
          (widget) =>
              widget is RichText && widget.text.toPlainText().contains('Syarat & Ketentuan'),
        );
        expect(richTextFinder, findsOneWidget);

        final richText = tester.widget<RichText>(richTextFinder);
        TapGestureRecognizer? findRecognizerFor(String label) {
          TapGestureRecognizer? found;
          richText.text.visitChildren((span) {
            if (span is TextSpan && span.text == label) {
              found = span.recognizer as TapGestureRecognizer?;
              return false;
            }
            return true;
          });
          return found;
        }

        findRecognizerFor('Syarat & Ketentuan')!.onTap!();
        await tester.pumpAndSettle();
        expect(find.byType(LegalTermsPrivacyScreen), findsOneWidget);
        expect(
          tester
              .widget<LegalTermsPrivacyScreen>(
                find.byType(LegalTermsPrivacyScreen),
              )
              .initialSection,
          LegalDocumentSection.terms,
        );
        await tester.tap(find.byKey(const Key('legal_back_button')));
        await tester.pumpAndSettle();
        expect(find.byType(LoginScreen), findsOneWidget);

        findRecognizerFor('Kebijakan Privasi')!.onTap!();
        await tester.pumpAndSettle();
        expect(find.byType(LegalTermsPrivacyScreen), findsOneWidget);
        expect(
          tester
              .widget<LegalTermsPrivacyScreen>(
                find.byType(LegalTermsPrivacyScreen),
              )
              .initialSection,
          LegalDocumentSection.privacy,
        );
        await tester.tap(find.byKey(const Key('legal_back_button')));
        await tester.pumpAndSettle();
        expect(find.byType(LoginScreen), findsOneWidget);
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
          expect(find.byType(LoginScreen), findsOneWidget);

          router.dispose();
        }

        tester.view.reset();
      },
    );
  });
}
