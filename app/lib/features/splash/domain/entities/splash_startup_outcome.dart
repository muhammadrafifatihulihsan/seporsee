/// Tujuan navigasi yang dapat dituju setelah fase inisialisasi splash selesai.
enum SplashDestination {
  /// Mengarah ke layar pembuka Getting Started (`02-getting-started`).
  gettingStarted,

  /// Mengarah ke layar masuk akun (`05-login-masuk`) saat sesi kedaluwarsa.
  login,

  /// Mengarah ke tahap onboarding 1 fokus gizi (`07-onboarding-1-fokus`).
  onboardingFocus,

  /// Mengarah ke tahap onboarding 2 alergi makanan (`08-onboarding-2-alergi`).
  onboardingAllergies,

  /// Mengarah ke tahap onboarding 3 gaya belajar (`09-onboarding-3-gaya`).
  onboardingStyle,

  /// Mengarah ke halaman beranda awal aplikasi (`10-beranda`).
  home,
}

/// Hasil evaluasi inisialisasi awal saat layar splash berjalan.
///
/// Membedakan kesiapan sesi normal, sesi kedaluwarsa, dan kegagalan jaringan
/// sesuai kontrak layar `01-splash-screen`.
sealed class SplashStartupOutcome {
  /// Konstruktor dasar [SplashStartupOutcome].
  const SplashStartupOutcome();
}

/// Menandakan inisialisasi awal berhasil dan aplikasi siap melanjutkan navigasi.
final class SplashStartupReady extends SplashStartupOutcome {
  /// Membuat hasil siap navigasi menuju [destination].
  const SplashStartupReady({
    required this.destination,
  });

  /// Tujuan layar berikutnya setelah layar splash selesai.
  final SplashDestination destination;
}

/// Menandakan kredensial sesi tersimpan telah kedaluwarsa dan perlu masuk ulang.
final class SplashSessionExpired extends SplashStartupOutcome {
  /// Membuat hasil sesi kedaluwarsa dengan rute cadangan [fallbackDestination].
  const SplashSessionExpired({
    required this.fallbackDestination,
  });

  /// Tujuan cadangan sebelum layar pembuka atau masuk penuh tersedia.
  final SplashDestination fallbackDestination;
}

/// Menandakan inisialisasi awal gagal karena gangguan jaringan atau layanan.
final class SplashNetworkFailure extends SplashStartupOutcome {
  /// Membuat hasil kegagalan jaringan dengan pesan [message] berbahasa Indonesia.
  const SplashNetworkFailure({
    required this.message,
  });

  /// Pesan kesalahan ringkas yang ditampilkan kepada pengguna.
  final String message;
}
