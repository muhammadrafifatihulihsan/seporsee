import '../domain/entities/splash_startup_outcome.dart';
import '../domain/repositories/splash_startup_repository.dart';

/// Implementasi awal [SplashStartupRepository] berbasis lokal sebelum endpoint
/// sesi backend aktif.
final class LocalSplashStartupRepository implements SplashStartupRepository {
  /// Membuat instans [LocalSplashStartupRepository].
  const LocalSplashStartupRepository();

  @override
  Future<SplashStartupOutcome> resolveStartup() async {
    // TODO(splash): sambungkan ke pemeriksaan sesi backend & status onboarding
    // saat kontrak /v1/me dan layar 02-getting-started diimplementasikan.
    return const SplashStartupReady(
      destination: SplashDestination.home,
    );
  }
}

