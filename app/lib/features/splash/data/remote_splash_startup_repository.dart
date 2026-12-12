import '../../../../core/auth/auth_session.dart';
import '../../../../core/auth/session_storage.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/seporsee_api_client.dart';
import '../domain/entities/splash_startup_outcome.dart';
import '../domain/repositories/splash_startup_repository.dart';

/// Implementasi [SplashStartupRepository] yang memulihkan sesi terenkripsi dan
/// mengecek status onboarding akun melalui `GET /v1/me`.
final class RemoteSplashStartupRepository implements SplashStartupRepository {
  /// Membuat [RemoteSplashStartupRepository] dengan klien API dan penyimpanan lokal.
  const RemoteSplashStartupRepository({
    required this.apiClient,
    required this.sessionStorage,
    required this.preferencesStorage,
    this.onSessionRestored,
  });

  /// Klien HTTP seporsee dengan dukungan rotasi token otomatis.
  final SeporseeApiClient apiClient;

  /// Penyimpanan terenkripsi untuk membaca sesi tersimpan.
  final SessionStorage sessionStorage;

  /// Penyimpanan preferensi perangkat untuk status layar pembuka.
  final AppPreferencesStorage preferencesStorage;

  /// Publishes the restored session after the server accepts it.
  final void Function(AuthSession session)? onSessionRestored;

  @override
  Future<SplashStartupOutcome> resolveStartup() async {
    final session = await sessionStorage.readSession();
    if (session == null) {
      final seenGettingStarted = await preferencesStorage.hasSeenGettingStarted();
      return SplashStartupReady(
        destination: seenGettingStarted
            ? SplashDestination.login
            : SplashDestination.gettingStarted,
      );
    }

    try {
      final profile = await apiClient.getJson(ApiEndpoints.me);
      final step = (profile['onboardingStep'] as num?)?.toInt() ?? 4;
      onSessionRestored?.call(session);
      return SplashStartupReady(destination: _destinationForOnboardingStep(step));
    } on ApiException catch (error) {
      if (error.isUnauthorized) {
        await sessionStorage.clearSession();
        return const SplashSessionExpired(fallbackDestination: SplashDestination.login);
      }
      return SplashNetworkFailure(message: error.message);
    } on NetworkException catch (error) {
      return SplashNetworkFailure(message: error.message);
    } catch (_) {
      return const SplashNetworkFailure(
        message: 'Gagal memeriksa kesiapan sesi seporsee. Coba lagi.',
      );
    }
  }

  SplashDestination _destinationForOnboardingStep(int step) {
    return switch (step) {
      1 => SplashDestination.onboardingFocus,
      2 => SplashDestination.onboardingAllergies,
      3 => SplashDestination.onboardingStyle,
      _ => SplashDestination.home,
    };
  }
}
