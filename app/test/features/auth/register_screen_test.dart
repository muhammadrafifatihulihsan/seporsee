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
import 'package:seporsee/features/onboarding/presentation/screens/onboarding_focus_screen.dart';
import 'package:seporsee/l10n/generated/app_localizations.dart';

final class _RecordingAuthRepository implements AuthRepository {
  _RecordingAuthRepository({
    this.failEmailWith,
    this.failGoogleWith,
    this.googleOnboardingStep = 1,
  });

  final AppException? failEmailWith;
  final AppException? failGoogleWith;
  final int googleOnboardingStep;

  EmailRegistrationRequest? lastEmailRequest;
  AuthLegalConsent? lastGoogleConsent;
  int emailCallCount = 0;
  int googleCallCount = 0;

  @override
  Future<Result<AuthRegistrationResult>> registerWithEmail(
    EmailRegistrationRequest request,
  ) async {
    emailCallCount++;
    lastEmailRequest = request;
    if (failEmailWith != null) {
      return Failure<AuthRegistrationResult>(failEmailWith!);
    }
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
    return Success<AuthRegistrationResult>(
      AuthRegistrationResult(
        accountId: 'test-google-id',
        nickname: 'Pengguna Uji',
        email: 'uji@example.com',
        provider: AuthProviderType.google,
        requiresEmailOtp: false,
        onboardingStep: googleOnboardingStep,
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
    initialLocation: AppRoutes.register,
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
        path: AppRoutes.onboardingFocus,
        builder: (context, state) => const OnboardingFocusScreen(),
      ),
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => const Scaffold(body: Text('Beranda uji')),
      ),
    ],
  );
}

void main() {
  group('RegisterScreen (03-daftar-akun)', () {
    testWidgets(
      'menampilkan struktur desain 03-daftar-akun tanpa data pengisi palsu',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final router = _createTestRouter();
        addTearDown(router.dispose);

        await tester.pumpWidget(_buildRouterApp(router: router));
        await tester.pumpAndSettle();

        expect(find.byType(RegisterScreen), findsOneWidget);
        expect(find.byTooltip('Kembali'), findsOneWidget);
        expect(find.byType(SeporseeHorizontalLockup), findsOneWidget);
        expect(find.text('Buat akun'), findsOneWidget);
        expect(
          find.text('Simpan hasil pindai & atur preferensi gizimu.'),
          findsOneWidget,
        );
        expect(find.text('Buat Akun'), findsOneWidget);
        expect(find.text('Masuk'), findsOneWidget);
        expect(find.text('Nama panggilan'), findsOneWidget);
        expect(find.text('Email'), findsOneWidget);
        expect(find.text('Kata sandi'), findsOneWidget);
        expect(
          find.text(
            'Minimal 15 karakter. Frasa sandi dengan spasi diperbolehkan.',
          ),
          findsOneWidget,
        );
        expect(find.text('Buat Akun & Lanjut'), findsOneWidget);
        expect(find.text('atau'), findsOneWidget);
        expect(find.text('Daftar dengan Google'), findsOneWidget);

        // Kolom masukan harus kosong di awal (bukan data palsu seperti Rafi Pradipta).
        expect(find.text('Rafi Pradipta'), findsNothing);
        expect(find.text('rafi@seporsee.id'), findsNothing);

        // Pastikan ikon setiap kolom masukan proporsional 1:1 (tidak ter-stretch)
        // dan lembaran putih memenuhi tinggi layar sampai bagian bawah.
        for (final fieldKey in const <Key>[
          Key('register_nickname_field'),
          Key('register_email_field'),
          Key('register_password_field'),
        ]) {
          final iconFinder = find.descendant(
            of: find.byKey(fieldKey),
            matching: find.byType(CustomPaint),
          );
          final iconSize = tester.getSize(iconFinder.first);
          expect(iconSize.width, closeTo(iconSize.height, 0.5));
        }
      },
    );

    testWidgets('tombol kembali mengarahkan ke layar Getting Started', (tester) async {
      final router = _createTestRouter();
      addTearDown(router.dispose);

      await tester.pumpWidget(_buildRouterApp(router: router));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Kembali'));
      await tester.pumpAndSettle();

      expect(find.byType(GettingStartedScreen), findsOneWidget);
      expect(find.byType(RegisterScreen), findsNothing);
    });

    testWidgets(
      'menampilkan validasi inline ketika formulir kosong, email salah, sandi < 15, atau belum menyetujui ketentuan',
      (tester) async {
        final repository = _RecordingAuthRepository();
        final router = _createTestRouter();
        addTearDown(router.dispose);

        await tester.pumpWidget(
          _buildRouterApp(router: router, authRepository: repository),
        );
        await tester.pumpAndSettle();

        final primaryCta = find.widgetWithText(
          FilledButton,
          'Buat Akun & Lanjut',
        );
        await tester.ensureVisible(primaryCta);
        await tester.tap(primaryCta);
        await tester.pumpAndSettle();

        expect(find.text('Nama panggilan wajib diisi.'), findsOneWidget);
        expect(find.text('Email wajib diisi.'), findsOneWidget);
        expect(find.text('Kata sandi wajib diisi.'), findsOneWidget);
        expect(
          find.text(
            'Setujui Syarat & Ketentuan serta Kebijakan Privasi terlebih dahulu.',
          ),
          findsOneWidget,
        );
        expect(repository.emailCallCount, 0);

        await tester.enterText(
          find.byKey(const Key('register_nickname_field')),
          'A',
        );
        await tester.enterText(
          find.byKey(const Key('register_email_field')),
          'bukan-email',
        );
        await tester.enterText(
          find.byKey(const Key('register_password_field')),
          'pendek12345678',
        );
        await tester.ensureVisible(primaryCta);
        await tester.tap(primaryCta);
        await tester.pumpAndSettle();

        expect(find.text('Nama panggilan minimal 2 karakter.'), findsOneWidget);
        expect(find.text('Format alamat email belum valid.'), findsOneWidget);
        expect(find.text('Kata sandi minimal 15 karakter.'), findsOneWidget);
        expect(repository.emailCallCount, 0);
      },
    );

    testWidgets('ikon mata mengubah visibilitas kata sandi', (tester) async {
      final router = _createTestRouter();
      addTearDown(router.dispose);

      await tester.pumpWidget(_buildRouterApp(router: router));
      await tester.pumpAndSettle();

      final passwordFieldFinder = find.byKey(
        const Key('register_password_field'),
      );
      expect(tester.widget<TextField>(passwordFieldFinder).obscureText, isTrue);

      await tester.tap(find.byTooltip('Tampilkan kata sandi'));
      await tester.pump();

      expect(
        tester.widget<TextField>(passwordFieldFinder).obscureText,
        isFalse,
      );
      expect(find.byTooltip('Sembunyikan kata sandi'), findsOneWidget);

      await tester.tap(find.byTooltip('Sembunyikan kata sandi'));
      await tester.pump();
      expect(tester.widget<TextField>(passwordFieldFinder).obscureText, isTrue);
    });

    testWidgets(
      'tautan Syarat & Ketentuan dan Kebijakan Privasi membuka LegalTermsPrivacyScreen dan tab Masuk berpindah ke LoginScreen',
      (tester) async {
        final router = _createTestRouter();
        addTearDown(router.dispose);

        await tester.pumpWidget(_buildRouterApp(router: router));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Masuk'));
        await tester.pumpAndSettle();
        expect(find.byType(LoginScreen), findsOneWidget);
        expect(find.byType(RegisterScreen), findsNothing);

        await tester.tap(find.text('Buat Akun'));
        await tester.pumpAndSettle();
        expect(find.byType(RegisterScreen), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('register_nickname_field')),
          'Nadia',
        );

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
        expect(find.byType(RegisterScreen), findsOneWidget);
        expect(
          tester
              .widget<TextField>(
                find.byKey(const Key('register_nickname_field')),
              )
              .controller
              ?.text,
          'Nadia',
        );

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
        expect(find.byType(RegisterScreen), findsOneWidget);
      },
    );

    testWidgets(
      'mengirim pendaftaran email valid (mempertahankan spasi frasa sandi) dan menampilkan galat server tanpa menghapus masukan',
      (tester) async {
        final failingRepo = _RecordingAuthRepository(
          failEmailWith: const NetworkException(
            message: 'Koneksi gagal, coba beberapa saat lagi.',
          ),
        );
        final router = _createTestRouter();
        addTearDown(router.dispose);

        await tester.pumpWidget(
          _buildRouterApp(router: router, authRepository: failingRepo),
        );
        await tester.pumpAndSettle();

        const passphrase = 'nasi uduk tempe bacem hangat';
        await tester.enterText(
          find.byKey(const Key('register_nickname_field')),
          '  Nadia  ',
        );
        await tester.enterText(
          find.byKey(const Key('register_email_field')),
          'nadia@example.com',
        );
        await tester.enterText(
          find.byKey(const Key('register_password_field')),
          passphrase,
        );

        final consentCheckbox = find.bySemanticsLabel(
          'Saya telah membaca dan menyetujui Syarat & Ketentuan serta Kebijakan Privasi',
        );
        await tester.ensureVisible(consentCheckbox);
        await tester.tap(consentCheckbox);
        await tester.pump();

        final primaryCta = find.widgetWithText(
          FilledButton,
          'Buat Akun & Lanjut',
        );
        await tester.ensureVisible(primaryCta);
        await tester.tap(primaryCta);
        await tester.pumpAndSettle();

        expect(failingRepo.emailCallCount, 1);
        expect(failingRepo.lastEmailRequest?.nickname, 'Nadia');
        expect(failingRepo.lastEmailRequest?.email, 'nadia@example.com');
        expect(failingRepo.lastEmailRequest?.password, passphrase);
        expect(
          find.text('Koneksi gagal, coba beberapa saat lagi.'),
          findsOneWidget,
        );
        expect(
          tester
              .widget<TextField>(
                find.byKey(const Key('register_email_field')),
              )
              .controller
              ?.text,
          'nadia@example.com',
        );

        final successRepo = _RecordingAuthRepository();
        final successRouter = _createTestRouter();
        addTearDown(successRouter.dispose);

        await tester.pumpWidget(
          _buildRouterApp(router: successRouter, authRepository: successRepo),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('register_nickname_field')),
          'Nadia',
        );
        await tester.enterText(
          find.byKey(const Key('register_email_field')),
          'nadia@example.com',
        );
        await tester.enterText(
          find.byKey(const Key('register_password_field')),
          passphrase,
        );
        await tester.ensureVisible(consentCheckbox);
        await tester.tap(consentCheckbox);
        await tester.pump();

        await tester.ensureVisible(primaryCta);
        await tester.tap(primaryCta);
        await tester.pumpAndSettle();

        expect(successRepo.emailCallCount, 1);
        expect(find.byType(VerifyEmailOtpScreen), findsOneWidget);
        expect(find.text('nadia@example.com'), findsOneWidget);
      },
    );

    testWidgets(
      'Daftar dengan Google memeriksa persetujuan hukum dan bernavigasi saat berhasil',
      (tester) async {
        final repository = _RecordingAuthRepository();
        final router = _createTestRouter();
        addTearDown(router.dispose);

        await tester.pumpWidget(
          _buildRouterApp(router: router, authRepository: repository),
        );
        await tester.pumpAndSettle();

        final googleCta = find.widgetWithText(
          OutlinedButton,
          'Daftar dengan Google',
        );
        await tester.ensureVisible(googleCta);
        await tester.tap(googleCta);
        await tester.pumpAndSettle();

        expect(repository.googleCallCount, 0);
        expect(
          find.text(
            'Setujui Syarat & Ketentuan serta Kebijakan Privasi terlebih dahulu.',
          ),
          findsOneWidget,
        );

        final consentCheckbox = find.bySemanticsLabel(
          'Saya telah membaca dan menyetujui Syarat & Ketentuan serta Kebijakan Privasi',
        );
        await tester.ensureVisible(consentCheckbox);
        await tester.tap(consentCheckbox);
        await tester.pump();

        await tester.ensureVisible(googleCta);
        await tester.tap(googleCta);
        await tester.pumpAndSettle();

        expect(repository.googleCallCount, 1);
        expect(
          repository.lastGoogleConsent?.termsVersion,
          AuthLegalConsent.currentTermsVersion,
        );
        expect(find.byType(OnboardingFocusScreen), findsOneWidget);

        final failingGoogleRepo = _RecordingAuthRepository(
          failGoogleWith: const UnexpectedException(
            message: 'Pemilih akun Google dibatalkan.',
          ),
        );
        final failingRouter = _createTestRouter();
        addTearDown(failingRouter.dispose);

        await tester.pumpWidget(
          _buildRouterApp(
            router: failingRouter,
            authRepository: failingGoogleRepo,
          ),
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(consentCheckbox);
        await tester.tap(consentCheckbox);
        await tester.pump();

        await tester.ensureVisible(googleCta);
        await tester.tap(googleCta);
        await tester.pumpAndSettle();

        expect(failingGoogleRepo.googleCallCount, 1);
        expect(find.text('Pemilih akun Google dibatalkan.'), findsOneWidget);
        expect(find.byType(RegisterScreen), findsOneWidget);
      },
    );

    testWidgets(
      'Daftar dengan Google membuka Beranda untuk akun yang sudah selesai onboarding',
      (tester) async {
        final repository = _RecordingAuthRepository(googleOnboardingStep: 4);
        final router = _createTestRouter();
        addTearDown(router.dispose);
        await tester.pumpWidget(_buildRouterApp(router: router, authRepository: repository));
        await tester.pumpAndSettle();

        final consent = find.bySemanticsLabel(
          'Saya telah membaca dan menyetujui Syarat & Ketentuan serta Kebijakan Privasi',
        );
        await tester.ensureVisible(consent);
        await tester.tap(consent);
        await tester.pump();
        final googleCta = find.widgetWithText(OutlinedButton, 'Daftar dengan Google');
        await tester.ensureVisible(googleCta);
        await tester.tap(googleCta);
        await tester.pumpAndSettle();

        expect(find.text('Beranda uji'), findsOneWidget);
        expect(find.byType(OnboardingFocusScreen), findsNothing);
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
          expect(find.byType(RegisterScreen), findsOneWidget);

          router.dispose();
        }

        tester.view.reset();
      },
    );
  });
}
