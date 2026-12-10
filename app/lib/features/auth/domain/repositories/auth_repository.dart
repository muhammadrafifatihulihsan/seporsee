import '../../../../core/error/result.dart';
import '../entities/auth_registration.dart';

/// Kontrak repositori autentikasi untuk pendaftaran akun seporsee.
abstract interface class AuthRepository {
  /// Mendaftarkan akun baru menggunakan email dan kata sandi, lalu memicu OTP.
  Future<Result<AuthRegistrationResult>> registerWithEmail(
    EmailRegistrationRequest request,
  );

  /// Mendaftarkan atau menautkan akun melalui identitas Google bawaan perangkat.
  Future<Result<AuthRegistrationResult>> registerWithGoogle({
    required AuthLegalConsent legalConsent,
  });

  /// Memverifikasi kode OTP 6 digit yang dikirim ke alamat email pendaftar.
  Future<Result<EmailOtpVerificationResult>> verifyEmailOtp({
    required String email,
    required String code,
  });

  /// Mengirim ulang kode OTP 6 digit ke alamat email tujuan yang masih aktif.
  Future<Result<EmailOtpDispatchResult>> resendEmailOtp({
    required String email,
  });

  /// Mengubah email tujuan pendaftaran tertunda dan menerbitkan kode OTP baru.
  Future<Result<EmailOtpDispatchResult>> changePendingEmail({
    required String currentEmail,
    required String newEmail,
  });

  /// Masuk ke akun terdaftar menggunakan alamat email dan kata sandi.
  Future<Result<AuthLoginResult>> signInWithEmail(
    EmailLoginRequest request,
  );

  /// Masuk ke akun seporsee melalui pemilih akun Google bawaan perangkat.
  Future<Result<AuthLoginResult>> signInWithGoogle();

  /// Mengirim permintaan pengaturan ulang kata sandi secara netral ke alamat email.
  Future<Result<PasswordResetRequestResult>> requestPasswordReset({
    required String email,
  });

  /// Mengonfirmasi token pemulihan kata sandi sekali pakai dan menetapkan kata sandi baru.
  Future<Result<void>> confirmPasswordReset({
    required String token,
    required String newPassword,
  });

  /// Menautkan identitas Google ke akun aktif saat ini (`POST /v1/auth/google/link`).
  Future<Result<String>> linkGoogleAccount();

  /// Mencabut sesi perangkat saat ini di server dan membersihkan penyimpanan lokal.
  Future<Result<void>> logout();
}
