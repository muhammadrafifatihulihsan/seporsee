/// Penyedia identitas yang digunakan saat pendaftaran akun seporsee.
enum AuthProviderType {
  /// Pendaftaran memakai alamat email, kata sandi, dan verifikasi OTP 6 digit.
  email,

  /// Pendaftaran memakai pemilih akun Google bawaan Android tanpa OTP email.
  google,
}

/// Catatan persetujuan dokumen hukum yang direkam saat pendaftaran akun.
final class AuthLegalConsent {
  /// Membuat [AuthLegalConsent] dengan versi dokumen yang disetujui.
  const AuthLegalConsent({
    required this.termsVersion,
    required this.privacyVersion,
    required this.acceptedAt,
  });

  /// Versi aktif dokumen Syarat & Ketentuan pada prototipe saat ini.
  static const String currentTermsVersion = '2026-01';

  /// Versi aktif dokumen Kebijakan Privasi pada prototipe saat ini.
  static const String currentPrivacyVersion = '2026-01';

  /// Versi Syarat & Ketentuan yang disetujui pengguna.
  final String termsVersion;

  /// Versi Kebijakan Privasi yang disetujui pengguna.
  final String privacyVersion;

  /// Waktu persetujuan dicatat (UTC).
  final DateTime acceptedAt;
}

/// Permintaan pendaftaran akun baru melalui email dan kata sandi.
final class EmailRegistrationRequest {
  /// Membuat [EmailRegistrationRequest] dengan masukan pengguna yang telah divalidasi.
  const EmailRegistrationRequest({
    required this.nickname,
    required this.email,
    required this.password,
    required this.legalConsent,
  });

  /// Nama panggilan pengguna yang sudah dirapikan spasi tepinya.
  final String nickname;

  /// Alamat email tujuan pengiriman kode OTP 6 digit.
  final String email;

  /// Kata sandi mentah pengguna (minimal 15 karakter, spasi dipertahankan).
  final String password;

  /// Versi dokumen hukum yang disetujui saat pendaftaran.
  final AuthLegalConsent legalConsent;
}

/// Hasil pendaftaran akun seporsee sebelum sesi aktif penuh diterbitkan.
final class AuthRegistrationResult {
  /// Membuat [AuthRegistrationResult] setelah proses pendaftaran berhasil.
  const AuthRegistrationResult({
    required this.accountId,
    required this.nickname,
    required this.email,
    required this.provider,
    required this.requiresEmailOtp,
    this.challengeId,
    this.expiresAt,
    this.onboardingStep = 1,
  });

  /// Pengenal akun unik yang dikembalikan oleh layanan autentikasi.
  final String accountId;

  /// Nama panggilan awal pengguna.
  final String nickname;

  /// Alamat email akun yang didaftarkan.
  final String email;

  /// Penyedia autentikasi yang digunakan untuk mendaftar.
  final AuthProviderType provider;

  /// Menandakan apakah alur harus melanjutkan ke layar verifikasi OTP email (`04`).
  final bool requiresEmailOtp;

  /// ID tantangan pendaftaran OTP dari server (tidak boleh dikirim di URL).
  final String? challengeId;

  /// Waktu kedaluwarsa tantangan OTP pendaftaran (UTC).
  final DateTime? expiresAt;

  /// Tahap onboarding Google dari profil akun. `null` meminta pemeriksaan sesi ulang.
  final int? onboardingStep;
}

/// Kebijakan tantangan OTP email yang diselaraskan dengan spesifikasi backend.
abstract final class OtpChallengePolicy {
  /// Jumlah digit pada kode OTP email.
  static const int codeLength = 6;

  /// Jeda tunggu minimum sebelum pengguna dapat meminta kirim ulang OTP (detik).
  static const int resendCooldownSeconds = 60;

  /// Batas maksimum percobaan salah per tantangan OTP.
  static const int maxFailedAttempts = 5;

  /// Masa berlaku setiap kode OTP email sebelum kedaluwarsa.
  static const Duration validityDuration = Duration(minutes: 10);
}

/// Hasil verifikasi kode OTP email sebelum melanjutkan ke tahap onboarding.
final class EmailOtpVerificationResult {
  /// Membuat [EmailOtpVerificationResult] setelah kode OTP dinyatakan sah.
  const EmailOtpVerificationResult({
    required this.accountId,
    required this.email,
    required this.verifiedAt,
  });

  /// Pengenal akun unik yang telah terverifikasi.
  final String accountId;

  /// Alamat email yang telah terverifikasi.
  final String email;

  /// Waktu selesainya verifikasi email (UTC).
  final DateTime verifiedAt;
}

/// Ringkasan pengiriman kode OTP baru saat kirim ulang atau ubah alamat email.
final class EmailOtpDispatchResult {
  /// Membuat [EmailOtpDispatchResult] dengan jadwal jeda dan masa berlaku baru.
  const EmailOtpDispatchResult({
    required this.email,
    required this.resendCooldownSeconds,
    required this.expiresAt,
  });

  /// Alamat email tujuan kode OTP terbaru.
  final String email;

  /// Durasi jeda tunggu sebelum pengiriman ulang berikutnya diperbolehkan (detik).
  final int resendCooldownSeconds;

  /// Batas waktu kedaluwarsa kode OTP terbaru (UTC).
  final DateTime expiresAt;
}

/// Permintaan masuk ke akun seporsee menggunakan alamat email dan kata sandi.
final class EmailLoginRequest {
  /// Membuat [EmailLoginRequest] dari masukan email yang dirapikan dan kata sandi mentah.
  const EmailLoginRequest({
    required this.email,
    required this.password,
  });

  /// Alamat email akun yang terdaftar.
  final String email;

  /// Kata sandi mentah akun (spasi dipertahankan).
  final String password;
}

/// Hasil proses masuk akun seporsee melalui email/kata sandi atau Google.
final class AuthLoginResult {
  /// Membuat [AuthLoginResult] setelah kredensial pengguna terautentikasi.
  const AuthLoginResult({
    required this.accountId,
    required this.email,
    required this.provider,
    required this.requiresEmailOtp,
    this.onboardingStep = 4,
  });

  /// Pengenal akun unik dari layanan autentikasi.
  final String accountId;

  /// Alamat email akun yang berhasil masuk.
  final String email;

  /// Penyedia identitas yang digunakan saat masuk.
  final AuthProviderType provider;

  /// Menandakan apakah email belum terverifikasi sehingga perlu diarahkan ke layar OTP (`04`).
  final bool requiresEmailOtp;

  /// Tahap onboarding akun dari `GET /v1/me` (`1`–`3` onboarding, `4` selesai ke Beranda).
  final int onboardingStep;
}

/// Konfirmasi netral permintaan pemulihan kata sandi tanpa membocorkan status akun.
final class PasswordResetRequestResult {
  /// Membuat [PasswordResetRequestResult] pada waktu permintaan diterima server.
  const PasswordResetRequestResult({
    required this.requestedAt,
  });

  /// Waktu permintaan diterima oleh server (UTC).
  final DateTime requestedAt;
}
