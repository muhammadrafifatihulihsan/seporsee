import '../../../../core/error/app_exception.dart';
import '../../../../core/error/result.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/seporsee_api_client.dart';
import '../domain/entities/home_dashboard.dart';

/// Kontrak repositori untuk memuat data Beranda (`GET /v1/home`).
abstract interface class HomeRepository {
  /// Mengambil ringkasan gizi hari ini, tren 7 hari, dan 5 entri jurnal terbaru.
  Future<Result<HomeDashboardData>> getHomeDashboard();
}

/// Implementasi HTTP nyata [HomeRepository] yang memanggil `GET /v1/home`.
final class RemoteHomeRepository implements HomeRepository {
  /// Membuat [RemoteHomeRepository] dengan [apiClient].
  const RemoteHomeRepository({required this.apiClient});

  /// Klien HTTP terpusat seporsee.
  final SeporseeApiClient apiClient;

  @override
  Future<Result<HomeDashboardData>> getHomeDashboard() async {
    try {
      final json = await apiClient.getJson(ApiEndpoints.home);
      return Success<HomeDashboardData>(HomeDashboardData.fromJson(json));
    } on AppException catch (error) {
      return Failure<HomeDashboardData>(error);
    } catch (error) {
      return Failure<HomeDashboardData>(UnexpectedException(cause: error));
    }
  }
}
