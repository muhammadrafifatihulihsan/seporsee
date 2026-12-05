import '../../../../core/config/app_env.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/error/result.dart';
import '../domain/entities/app_status.dart';
import '../domain/repositories/health_repository.dart';

/// Implementasi awal [HealthRepository] yang membaca penanda lingkungan lokal.
///
/// Pada fase persiapan awal ini, implementasi belum melakukan panggilan HTTP
/// langsung agar pengujian dan eksekusi awal berjalan deterministik tanpa
/// bergantung pada proses server yang sedang menyala.
final class HealthRepositoryImpl implements HealthRepository {
  /// Membuat [HealthRepositoryImpl] dengan opsi menimpa URI dan lingkungan.
  const HealthRepositoryImpl({
    this.healthUri,
    this.environment,
  });

  /// URI endpoint kesehatan opsional untuk menimpa nilai [AppEnv.healthUri].
  final Uri? healthUri;

  /// Nama lingkungan opsional untuk menimpa nilai [AppEnv.environment].
  final String? environment;

  @override
  Future<Result<AppStatus>> getInitialStatus() async {
    try {
      final resolvedUri = healthUri ?? AppEnv.healthUri;
      final resolvedEnvironment = environment ?? AppEnv.environment;

      if (!resolvedUri.hasScheme || resolvedUri.host.isEmpty) {
        return const Failure<AppStatus>(
          ValidationException(
            message: 'Alamat penanda layanan API belum valid.',
            code: 'invalid_api_base_url',
          ),
        );
      }

      return Success<AppStatus>(
        AppStatus(
          serviceName: 'seporsee-api',
          environment: resolvedEnvironment,
          apiHealthUrl: resolvedUri,
          timeZone: AppConstants.defaultTimeZone,
          isMarkerOnly: true,
        ),
      );
    } catch (error) {
      return Failure<AppStatus>(
        UnexpectedException(cause: error),
      );
    }
  }
}
