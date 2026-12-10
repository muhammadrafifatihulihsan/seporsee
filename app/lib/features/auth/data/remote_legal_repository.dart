import '../../../../core/error/app_exception.dart';
import '../../../../core/error/result.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/seporsee_api_client.dart';
import '../domain/entities/legal_documents.dart';

/// Kontrak repositori untuk membaca dokumen hukum aktif dari server.
abstract interface class LegalRepository {
  /// Mengambil versi aktif Syarat & Ketentuan serta Kebijakan Privasi (`GET /v1/legal/current`).
  Future<Result<LegalDocumentsBundle>> getCurrentDocuments();
}

/// Implementasi HTTP [LegalRepository] yang membaca `GET /v1/legal/current`.
final class RemoteLegalRepository implements LegalRepository {
  /// Membuat [RemoteLegalRepository] dengan [apiClient].
  const RemoteLegalRepository({required this.apiClient});

  /// Klien HTTP seporsee.
  final SeporseeApiClient apiClient;

  @override
  Future<Result<LegalDocumentsBundle>> getCurrentDocuments() async {
    try {
      final json = await apiClient.getJson(ApiEndpoints.legalCurrent, authenticated: false);
      return Success<LegalDocumentsBundle>(LegalDocumentsBundle.fromJson(json));
    } on AppException catch (error) {
      return Failure<LegalDocumentsBundle>(error);
    } catch (error) {
      return Failure<LegalDocumentsBundle>(UnexpectedException(cause: error));
    }
  }
}
