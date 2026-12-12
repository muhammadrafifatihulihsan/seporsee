import 'dart:typed_data';

import '../../../../core/error/result.dart';
import '../../../history/domain/entities/journal_entry.dart';
import '../entities/scan_models.dart';

/// Kontrak repositori pemindaian hidangan, label kemasan, katalog pangan,
/// unggah media privat, dan penyimpanan eksplisit ke jurnal.
abstract interface class ScanRepository {
  /// Membaca revisi hidangan yang dirujuk oleh catatan jurnal.
  Future<Result<MealScanSnapshot>> getMealRevision({required String scanId, required int revision});

  /// Mencari katalog pangan terkurasi (`GET /v1/catalog/foods`).
  Future<Result<List<CatalogFoodItem>>> searchCatalogFoods({
    String? query,
    String? preparation,
    int limit = 20,
  });

  /// Mengunggah foto draf sementara ke server (`POST /v1/media/uploads?purpose=scan_draft`).
  Future<Result<UploadedMediaResult>> uploadScanDraftMedia({
    required Uint8List bytes,
    required String contentType,
  });

  /// Mengunggah foto privat jurnal (`POST /v1/media/uploads?purpose=journal_photo&entryId=`).
  Future<Result<UploadedMediaResult>> uploadJournalPhoto({
    required String entryId,
    required Uint8List bytes,
    required String contentType,
  });

  /// Membuat draf pemindaian hidangan (`POST /v1/scans`, `kind: "meal"`).
  Future<Result<MealScanSnapshot>> createMealScan({
    required ScanPortionSize portionSize,
    required ScanCookingMethod cookingMethod,
    double? portionGrams,
    String? description,
    String? mediaId,
  });

  /// Mengonfirmasi revisi hidangan (`POST /v1/scans/:id/confirmations`) untuk kalkulasi deterministik.
  Future<Result<MealScanSnapshot>> confirmMealScan({
    required String scanId,
    required int expectedRevision,
    required String title,
    required ScanPortionSize portionSize,
    required ScanCookingMethod cookingMethod,
    required List<MealComponentInput> components,
    double? portionGrams,
    String? description,
  });

  /// Membuat draf pemindaian label gizi (`POST /v1/scans`, `kind: "label"`).
  Future<Result<LabelScanSnapshot>> createLabelScan(LabelScanInput label);

  /// Reads the uploaded label photo using vision without confirming a scan or saving a journal entry.
  Future<Result<LabelPhotoAnalysis>> analyzeLabelPhoto(String mediaId);

  /// Mengonfirmasi revisi label gizi (`POST /v1/scans/:id/confirmations`).
  Future<Result<LabelScanSnapshot>> confirmLabelScan({
    required String scanId,
    required int expectedRevision,
    required LabelScanInput label,
  });

  /// Menyimpan hasil pemindaian terkonfirmasi ke jurnal secara idempoten (`POST /v1/journal-entries`).
  Future<Result<JournalEntry>> saveToJournal({
    required String scanId,
    required int scanRevision,
    required JournalMealType mealType,
    DateTime? consumedAt,
    ScanCapturedPhoto? photo,
  });
}
