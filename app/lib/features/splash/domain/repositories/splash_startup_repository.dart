import '../entities/splash_startup_outcome.dart';

/// Kontrak repositori untuk menyelesaikan status awal saat aplikasi dibuka.
abstract interface class SplashStartupRepository {
  /// Memeriksa kesiapan konfigurasi dan status sesi awal aplikasi.
  Future<SplashStartupOutcome> resolveStartup();
}

