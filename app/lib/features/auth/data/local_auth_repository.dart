import '../../../../core/error/app_exception.dart';
import '../../../../core/error/result.dart';
import '../domain/entities/auth_registration.dart';
import '../domain/repositories/auth_repository.dart';
import '../domain/validators/auth_form_validator.dart';

/// Implementasi lokal awal [AuthRepository] sebelum endpoint backend
/// autentikasi (`register`, `login`, `google`, `verify-email`, `resend-otp`,
/// dan `password-reset`) tersedia.
final class LocalAuthRepository implements AuthRepository {
  /// Membuat instans [LocalAuthRepository].
  const LocalAuthRepository();

  @override
  Future<Result<AuthRegistrationResult>> registerWithEmail(
    EmailRegistrationRequest request,
  ) async {
    // TODO(auth): hubungkan ke POST /v1/auth/register pada layanan Fastify.
    return Success<AuthRegistrationResult>(
      AuthRegistrationResult(
        accountId: 'local-email-preview',
        nickname: request.nickname.trim(),
        email: request.email.trim(),
        provider: AuthProviderType.email,
        requiresEmailOtp: true,
      ),
    );
  }

  @override
  Future<Result<AuthRegistrationResult>> registerWithGoogle({
    required AuthLegalConsent legalConsent,
  }) async {
    // TODO(auth): hubungkan ke Android Credential Manager dan POST /v1/auth/google.
    return const Success<AuthRegistrationResult>(
      AuthRegistrationResult(
        accountId: 'local-google-preview',
        nickname: 'Pengguna Google',
        email: 'google-preview@seporsee.local',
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
    // TODO(auth): hubungkan ke POST /v1/auth/verify-email pada layanan Fastify.
    if (AuthFormValidator.validateOtp(code) != null) {
      return const Failure<EmailOtpVerificationResult>(
        ValidationException(
          message: 'Kode verifikasi harus terdiri dari 6 angka.',
          code: 'invalid_otp_format',
        ),
      );
    }

    return Success<EmailOtpVerificationResult>(
      EmailOtpVerificationResult(
        accountId: 'local-email-preview',
        email: email.trim(),
        verifiedAt: DateTime.now().toUtc(),
      ),
    );
  }

  @override
  Future<Result<EmailOtpDispatchResult>> resendEmailOtp({
    required String email,
  }) async {
    // TODO(auth): hubungkan ke POST /v1/auth/resend-otp pada layanan Fastify.
    return Success<EmailOtpDispatchResult>(
      EmailOtpDispatchResult(
        email: email.trim(),
        resendCooldownSeconds: OtpChallengePolicy.resendCooldownSeconds,
        expiresAt: DateTime.now().toUtc().add(OtpChallengePolicy.validityDuration),
      ),
    );
  }

  @override
  Future<Result<EmailOtpDispatchResult>> changePendingEmail({
    required String currentEmail,
    required String newEmail,
  }) async {
    // TODO(auth): hubungkan ke rotasi tantangan email OTP pada layanan Fastify.
    final normalizedNewEmail = newEmail.trim();
    if (AuthFormValidator.validateEmail(normalizedNewEmail) != null) {
      return const Failure<EmailOtpDispatchResult>(
        ValidationException(
          message: 'Format alamat email baru belum valid.',
          code: 'invalid_email',
        ),
      );
    }

    return Success<EmailOtpDispatchResult>(
      EmailOtpDispatchResult(
        email: normalizedNewEmail,
        resendCooldownSeconds: OtpChallengePolicy.resendCooldownSeconds,
        expiresAt: DateTime.now().toUtc().add(OtpChallengePolicy.validityDuration),
      ),
    );
  }

  @override
  Future<Result<AuthLoginResult>> signInWithEmail(
    EmailLoginRequest request,
  ) async {
    // TODO(auth): hubungkan ke POST /v1/auth/login pada layanan Fastify.
    final normalizedEmail = request.email.trim();
    if (AuthFormValidator.validateEmail(normalizedEmail) != null ||
        AuthFormValidator.validateLoginPassword(request.password) != null) {
      return const Failure<AuthLoginResult>(
        ValidationException(
          message: 'Email atau kata sandi belum valid.',
          code: 'invalid_login_credentials',
        ),
      );
    }

    return Success<AuthLoginResult>(
      AuthLoginResult(
        accountId: 'local-email-preview',
        email: normalizedEmail,
        provider: AuthProviderType.email,
        requiresEmailOtp: false,
      ),
    );
  }

  @override
  Future<Result<AuthLoginResult>> signInWithGoogle() async {
    // TODO(auth): hubungkan ke Android Credential Manager dan POST /v1/auth/google.
    return const Success<AuthLoginResult>(
      AuthLoginResult(
        accountId: 'local-google-preview',
        email: 'google-preview@seporsee.local',
        provider: AuthProviderType.google,
        requiresEmailOtp: false,
      ),
    );
  }

  @override
  Future<Result<PasswordResetRequestResult>> requestPasswordReset({
    required String email,
  }) async {
    // TODO(auth): hubungkan ke POST /v1/auth/password-reset/request pada layanan Fastify.
    if (AuthFormValidator.validateEmail(email) != null) {
      return const Failure<PasswordResetRequestResult>(
        ValidationException(
          message: 'Format alamat email belum valid.',
          code: 'invalid_email',
        ),
      );
    }

    return Success<PasswordResetRequestResult>(
      PasswordResetRequestResult(requestedAt: DateTime.now().toUtc()),
    );
  }

  @override
  Future<Result<void>> confirmPasswordReset({
    required String token,
    required String newPassword,
  }) async {
    if (token.trim().isEmpty || AuthFormValidator.validatePassword(newPassword) != null) {
      return const Failure<void>(
        ValidationException(
          message: 'Token atau kata sandi baru belum valid.',
          code: 'invalid_password_reset',
        ),
      );
    }
    return const Success<void>(null);
  }

  @override
  Future<Result<String>> linkGoogleAccount() async {
    return const Success<String>('google-preview@seporsee.local');
  }

  @override
  Future<Result<void>> logout() async {
    return const Success<void>(null);
  }
}
