import '../../../../core/error/result.dart';
import '../entities/app_status.dart';

/// Kontrak repositori domain untuk membaca status kesiapan awal aplikasi.
abstract interface class HealthRepository {
  /// Mengambil ringkasan [AppStatus] awal dalam pembungkus [Result].
  Future<Result<AppStatus>> getInitialStatus();
}
