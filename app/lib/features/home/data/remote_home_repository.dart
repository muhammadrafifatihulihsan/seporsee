import 'package:flutter/foundation.dart';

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
    final elapsed = Stopwatch()..start();
    try {
      final json = await apiClient.getJson(ApiEndpoints.home);
      final dashboard = HomeDashboardData.fromJson(json);
      debugPrint(
        '[home] event=loaded recentCount=${dashboard.latestEntries.length} '
        'trendDays=${dashboard.trend.length} '
        'daysWithEnergy=${dashboard.trend.where((day) => day.energyEntryCount > 0 && day.energyKcal != null).length} '
        'summaryHidden=${dashboard.summary == null} durationMs=${elapsed.elapsedMilliseconds}',
      );
      return Success<HomeDashboardData>(dashboard);
    } on AppException catch (error) {
      final requestId = error is ApiException ? error.requestId : null;
      debugPrint(
        '[home] event=load_failed code=${error.code} requestId=$requestId '
        'durationMs=${elapsed.elapsedMilliseconds}',
      );
      return Failure<HomeDashboardData>(error);
    } catch (error) {
      debugPrint('[home] event=invalid_response durationMs=${elapsed.elapsedMilliseconds}');
      return Failure<HomeDashboardData>(UnexpectedException(cause: error));
    }
  }
}
