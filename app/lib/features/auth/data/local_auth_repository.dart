import '../../../../core/error/result.dart';
import '../domain/entities/auth_registration.dart';
import '../domain/repositories/auth_repository.dart';

/// Implementasi lokal awal [AuthRepository] sebelum endpoint backend
/// `POST /v1/auth/register` dan `POST /v1/auth/google` tersedia.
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
}
