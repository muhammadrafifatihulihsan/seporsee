/// Tujuan navigasi yang dapat dituju setelah fase inisialisasi splash selesai.
enum SplashDestination {
  /// Mengarah ke layar pembuka Getting Started (`02-getting-started`).
  gettingStarted,

  /// Mengarah ke layar masuk akun (`05-login-masuk`) saat sesi kedaluwarsa.
  login,

  /// Mengarah ke halaman beranda awal aplikasi.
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
