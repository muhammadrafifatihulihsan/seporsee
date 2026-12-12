import 'dart:math' as math;

import 'package:uuid/uuid.dart';

import '../../../../core/auth/auth_session.dart';
import '../../../../core/auth/session_storage.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/error/result.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/seporsee_api_client.dart';
import '../domain/entities/auth_registration.dart';
import '../domain/repositories/auth_repository.dart';
import 'google_id_token_provider.dart';
import 'remote_legal_repository.dart';

/// Implementasi HTTP nyata [AuthRepository] yang terhubung ke seluruh endpoint
/// `/v1/auth/*` pada backend Fastify seporsee.
///
/// Menyimpan `challengeId` pendaftaran tertunda secara aman di memori (tidak
/// pernah masuk ke URL) dan menghasilkan `operationId` UUID untuk idempotensi
/// kirim ulang OTP dan ganti email.
final class RemoteAuthRepository implements AuthRepository {
  /// Membuat [RemoteAuthRepository] dengan dependensi jaringan dan penyimpanan sesi.
  RemoteAuthRepository({
    required this.apiClient,
    required this.sessionStorage,
    required this.preferencesStorage,
    required this.legalRepository,
    required this.googleIdTokenProvider,
    required this.uuid,
    this.onSessionChanged,
  });

  /// Klien HTTP terpusat seporsee.
  final SeporseeApiClient apiClient;

  /// Penyimpanan terenkripsi untuk token sesi.
  final SessionStorage sessionStorage;

  /// Penyimpanan preferensi perangkat (dibersihkan sebagian saat keluar).
  final AppPreferencesStorage preferencesStorage;

  /// Repositori untuk mengambil versi aktif Syarat & Ketentuan dan Privasi.
  final LegalRepository legalRepository;

  /// Adaptor pemilih akun Google native (untuk alur 2-tahap challenge + ID token).
  final GoogleIdTokenProvider googleIdTokenProvider;

  /// Generator UUID v4 untuk `operationId` idempoten.
  final Uuid uuid;

  /// Callback sinkronisasi state sesi Riverpod di memori.
  final void Function(AuthSession? session)? onSessionChanged;

  String? _pendingChallengeId;
  String? _pendingEmail;

  /// ID tantangan pendaftaran OTP yang sedang aktif di memori (untuk uji/diagnostik).
  String? get activeChallengeId => _pendingChallengeId;

  @override
  Future<Result<AuthRegistrationResult>> registerWithEmail(
    EmailRegistrationRequest request,
  ) async {
    try {
      final consent = await _resolveActiveConsent(request.legalConsent);
      final normalizedEmail = request.email.trim();
      final normalizedNickname = request.nickname.trim();

      final response = await apiClient.postJson(
        ApiEndpoints.authRegister,
        authenticated: false,
        body: <String, String>{
          'nickname': normalizedNickname,
          'email': normalizedEmail,
          'password': request.password,
          'termsVersion': consent.termsVersion,
          'privacyVersion': consent.privacyVersion,
        },
      );

      final challengeId = response['challengeId'] as String;
      final expiresAt = DateTime.parse(response['expiresAt'] as String);
      _pendingChallengeId = challengeId;
      _pendingEmail = normalizedEmail;

      return Success<AuthRegistrationResult>(
        AuthRegistrationResult(
          accountId: challengeId,
          nickname: normalizedNickname,
          email: normalizedEmail,
          provider: AuthProviderType.email,
          requiresEmailOtp: true,
          challengeId: challengeId,
          expiresAt: expiresAt,
        ),
      );
    } on AppException catch (error) {
      return Failure<AuthRegistrationResult>(error);
    } catch (error) {
      return Failure<AuthRegistrationResult>(UnexpectedException(cause: error));
    }
  }

  @override
  Future<Result<AuthRegistrationResult>> registerWithGoogle({
    required AuthLegalConsent legalConsent,
  }) async {
    try {
      final consent = await _resolveActiveConsent(legalConsent);
      final challenge = await apiClient.postJson(
        ApiEndpoints.authGoogleChallenges,
        authenticated: false,
      );
      final challengeId = challenge['challengeId'] as String;
      final nonce = challenge['nonce'] as String;

      final idToken = await _requestGoogleIdToken(nonce);
      if (idToken == null) {
        return const Failure<AuthRegistrationResult>(
          ValidationException(
            message: 'Pendaftaran dengan Google dibatalkan.',
            code: 'google_cancelled',
          ),
        );
      }

      final sessionJson = await apiClient.postJson(
        ApiEndpoints.authGoogle,
        authenticated: false,
        body: <String, String>{
          'challengeId': challengeId,
          'idToken': idToken,
          'termsVersion': consent.termsVersion,
          'privacyVersion': consent.privacyVersion,
        },
      );

      final session = AuthSession.fromJson(sessionJson);
      await _persistSession(session);
      final profile = await _readProfileBestEffort();

      return Success<AuthRegistrationResult>(
        AuthRegistrationResult(
          accountId: session.accountId,
          nickname: profile?['nickname'] as String? ?? 'Pengguna seporsee',
          email: profile?['email'] as String? ?? '',
          provider: AuthProviderType.google,
          requiresEmailOtp: false,
          onboardingStep: switch (profile?['onboardingStep']) {
            final int step when step >= 1 && step <= 4 => step,
            _ => null,
          },
        ),
      );
    } on AppException catch (error) {
      return Failure<AuthRegistrationResult>(error);
    } catch (error) {
      return Failure<AuthRegistrationResult>(UnexpectedException(cause: error));
    }
  }

  @override
  Future<Result<EmailOtpVerificationResult>> verifyEmailOtp({
    required String email,
    required String code,
  }) async {
    final challengeId = _pendingChallengeId;
    if (challengeId == null || challengeId.isEmpty) {
      return const Failure<EmailOtpVerificationResult>(
        ValidationException(
          message: 'Sesi verifikasi email telah berakhir. Silakan daftar ulang.',
          code: 'missing_otp_challenge',
        ),
      );
    }

    try {
      final sessionJson = await apiClient.postJson(
        ApiEndpoints.authEmailVerify,
        authenticated: false,
        body: <String, String>{
          'challengeId': challengeId,
          'code': code.trim(),
        },
      );
      final session = AuthSession.fromJson(sessionJson);
      await _persistSession(session);
      final verifiedEmail = _pendingEmail ?? email.trim();
      _pendingChallengeId = null;
      _pendingEmail = null;

      return Success<EmailOtpVerificationResult>(
        EmailOtpVerificationResult(
          accountId: session.accountId,
          email: verifiedEmail,
          verifiedAt: DateTime.now().toUtc(),
        ),
      );
    } on AppException catch (error) {
      return Failure<EmailOtpVerificationResult>(error);
    } catch (error) {
      return Failure<EmailOtpVerificationResult>(UnexpectedException(cause: error));
    }
  }

  @override
  Future<Result<EmailOtpDispatchResult>> resendEmailOtp({
    required String email,
  }) async {
    final challengeId = _pendingChallengeId;
    if (challengeId == null || challengeId.isEmpty) {
      return const Failure<EmailOtpDispatchResult>(
        ValidationException(
          message: 'Sesi verifikasi email telah berakhir. Silakan daftar ulang.',
          code: 'missing_otp_challenge',
        ),
      );
    }

    try {
      final response = await apiClient.postJson(
        ApiEndpoints.authEmailResend,
        authenticated: false,
        body: <String, String>{
          'challengeId': challengeId,
          'operationId': uuid.v4(),
        },
      );
      return Success<EmailOtpDispatchResult>(_parseOtpDispatch(response));
    } on AppException catch (error) {
      return Failure<EmailOtpDispatchResult>(error);
    } catch (error) {
      return Failure<EmailOtpDispatchResult>(UnexpectedException(cause: error));
    }
  }

  @override
  Future<Result<EmailOtpDispatchResult>> changePendingEmail({
    required String currentEmail,
    required String newEmail,
  }) async {
    final challengeId = _pendingChallengeId;
    if (challengeId == null || challengeId.isEmpty) {
      return const Failure<EmailOtpDispatchResult>(
        ValidationException(
          message: 'Sesi verifikasi email telah berakhir. Silakan daftar ulang.',
          code: 'missing_otp_challenge',
        ),
      );
    }

    try {
      final response = await apiClient.patchJson(
        ApiEndpoints.authEmailAddress,
        authenticated: false,
        body: <String, String>{
          'challengeId': challengeId,
          'operationId': uuid.v4(),
          'email': newEmail.trim(),
        },
      );
      return Success<EmailOtpDispatchResult>(_parseOtpDispatch(response));
    } on AppException catch (error) {
      return Failure<EmailOtpDispatchResult>(error);
    } catch (error) {
      return Failure<EmailOtpDispatchResult>(UnexpectedException(cause: error));
    }
  }

  @override
  Future<Result<AuthLoginResult>> signInWithEmail(EmailLoginRequest request) async {
    try {
      final normalizedEmail = request.email.trim();
      final sessionJson = await apiClient.postJson(
        ApiEndpoints.authLogin,
        authenticated: false,
        body: <String, String>{
          'email': normalizedEmail,
          'password': request.password,
        },
      );

      final session = AuthSession.fromJson(sessionJson);
      await _persistSession(session);
      final profile = await _readProfileBestEffort();
      final step = (profile?['onboardingStep'] as num?)?.toInt() ?? 4;

      return Success<AuthLoginResult>(
        AuthLoginResult(
          accountId: session.accountId,
          email: profile?['email'] as String? ?? normalizedEmail,
          provider: AuthProviderType.email,
          requiresEmailOtp: false,
          onboardingStep: step,
        ),
      );
    } on AppException catch (error) {
      return Failure<AuthLoginResult>(error);
    } catch (error) {
      return Failure<AuthLoginResult>(UnexpectedException(cause: error));
    }
  }

  @override
  Future<Result<AuthLoginResult>> signInWithGoogle() async {
    try {
      final challenge = await apiClient.postJson(
        ApiEndpoints.authGoogleChallenges,
        authenticated: false,
      );
      final challengeId = challenge['challengeId'] as String;
      final nonce = challenge['nonce'] as String;

      final idToken = await _requestGoogleIdToken(nonce);
      if (idToken == null) {
        return const Failure<AuthLoginResult>(
          ValidationException(
            message: 'Masuk dengan Google dibatalkan.',
            code: 'google_cancelled',
          ),
        );
      }

      // Lampirkan versi legal aktif bila tersedia agar pengguna Google baru juga dapat langsung masuk.
      final legal = await legalRepository.getCurrentDocuments();
      final body = <String, String>{
        'challengeId': challengeId,
        'idToken': idToken,
      };
      final bundle = legal.valueOrNull;
      if (bundle != null) {
        body['termsVersion'] = bundle.terms.version;
        body['privacyVersion'] = bundle.privacy.version;
      }

      final sessionJson = await apiClient.postJson(
        ApiEndpoints.authGoogle,
        authenticated: false,
        body: body,
      );

      final session = AuthSession.fromJson(sessionJson);
      await _persistSession(session);
      final profile = await _readProfileBestEffort();
      final step = (profile?['onboardingStep'] as num?)?.toInt() ?? 4;

      return Success<AuthLoginResult>(
        AuthLoginResult(
          accountId: session.accountId,
          email: profile?['email'] as String? ?? '',
          provider: AuthProviderType.google,
          requiresEmailOtp: false,
          onboardingStep: step,
        ),
      );
    } on AppException catch (error) {
      return Failure<AuthLoginResult>(error);
    } catch (error) {
      return Failure<AuthLoginResult>(UnexpectedException(cause: error));
    }
  }

  @override
  Future<Result<PasswordResetRequestResult>> requestPasswordReset({
    required String email,
  }) async {
    try {
      await apiClient.postJson(
        ApiEndpoints.authPasswordResetRequests,
        authenticated: false,
        body: <String, String>{'email': email.trim()},
      );
      return Success<PasswordResetRequestResult>(
        PasswordResetRequestResult(requestedAt: DateTime.now().toUtc()),
      );
    } on AppException catch (error) {
      return Failure<PasswordResetRequestResult>(error);
    } catch (error) {
      return Failure<PasswordResetRequestResult>(UnexpectedException(cause: error));
    }
  }

  @override
  Future<Result<void>> confirmPasswordReset({
    required String token,
    required String newPassword,
  }) async {
    try {
      await apiClient.postNoContent(
        ApiEndpoints.authPasswordResets,
        authenticated: false,
        body: <String, String>{
          'token': token.trim(),
          'password': newPassword,
        },
      );
      return const Success<void>(null);
    } on AppException catch (error) {
      return Failure<void>(error);
    } catch (error) {
      return Failure<void>(UnexpectedException(cause: error));
    }
  }

  @override
  Future<Result<String>> linkGoogleAccount() async {
    try {
      final challenge = await apiClient.postJson(
        ApiEndpoints.authGoogleChallenges,
        authenticated: false,
      );
      final challengeId = challenge['challengeId'] as String;
      final nonce = challenge['nonce'] as String;

      final idToken = await _requestGoogleIdToken(nonce);
      if (idToken == null) {
        return const Failure<String>(
          ValidationException(
            message: 'Penautan akun Google dibatalkan.',
            code: 'google_cancelled',
          ),
        );
      }

      final response = await apiClient.postJson(
        ApiEndpoints.authGoogleLink,
        body: <String, String>{
          'challengeId': challengeId,
          'idToken': idToken,
        },
      );
      return Success<String>(response['email'] as String);
    } on AppException catch (error) {
      return Failure<String>(error);
    } catch (error) {
      return Failure<String>(UnexpectedException(cause: error));
    }
  }

  @override
  Future<Result<void>> logout() async {
    final existing = await sessionStorage.readSession();
    try {
      if (existing != null) {
        await apiClient.postNoContent(ApiEndpoints.authLogout);
      }
    } catch (_) {
      // Tetap bersihkan sesi lokal walau token server sudah kedaluwarsa/offline.
    }
    await sessionStorage.clearSession();
    if (existing != null) {
      await preferencesStorage.clearAccountState(existing.accountId);
    }
    _pendingChallengeId = null;
    _pendingEmail = null;
    onSessionChanged?.call(null);
    return const Success<void>(null);
  }

  Future<AuthLegalConsent> _resolveActiveConsent(AuthLegalConsent provided) async {
    final isPlaceholder =
        provided.termsVersion == AuthLegalConsent.currentTermsVersion &&
        provided.privacyVersion == AuthLegalConsent.currentPrivacyVersion;
    if (!isPlaceholder) {
      return provided;
    }
    final fetched = await legalRepository.getCurrentDocuments();
    return switch (fetched) {
      Success(:final value) => AuthLegalConsent(
        termsVersion: value.terms.version,
        privacyVersion: value.privacy.version,
        acceptedAt: provided.acceptedAt,
      ),
      Failure() => provided,
    };
  }

  Future<String?> _requestGoogleIdToken(String nonce) async {
    try {
      return await googleIdTokenProvider.requestIdToken(nonce: nonce);
    } on AppException {
      rethrow;
    } on UnsupportedError catch (error) {
      throw ValidationException(
        message: error.message ?? 'Masuk dengan Google belum tersedia pada perangkat ini.',
        code: 'google_not_configured',
        cause: error,
      );
    } on StateError catch (error) {
      throw ValidationException(
        message: error.message,
        code: 'google_sign_in_failed',
        cause: error,
      );
    }
  }

  Future<void> _persistSession(AuthSession session) async {
    await sessionStorage.writeSession(session);
    await preferencesStorage.markGettingStartedSeen();
    onSessionChanged?.call(session);
  }

  Future<Map<String, dynamic>?> _readProfileBestEffort() async {
    try {
      return await apiClient.getJson(ApiEndpoints.me);
    } catch (_) {
      return null;
    }
  }

  EmailOtpDispatchResult _parseOtpDispatch(Map<String, dynamic> json) {
    final nextChallengeId = json['challengeId'] as String;
    final email = json['email'] as String;
    final expiresAt = DateTime.parse(json['expiresAt'] as String);
    final resendAvailableAt = DateTime.parse(json['resendAvailableAt'] as String);
    _pendingChallengeId = nextChallengeId;
    _pendingEmail = email;

    final remaining = resendAvailableAt.toUtc().difference(DateTime.now().toUtc()).inSeconds;
    return EmailOtpDispatchResult(
      email: email,
      resendCooldownSeconds: math.max(1, remaining),
      expiresAt: expiresAt,
    );
  }
}
