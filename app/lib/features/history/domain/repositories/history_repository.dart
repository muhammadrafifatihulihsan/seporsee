import 'dart:typed_data';

import '../../../../core/error/result.dart';
import '../entities/journal_entry.dart';

/// Kontrak repositori untuk pengelolaan riwayat jurnal makanan dan media privat.
abstract interface class HistoryRepository {
  /// Mengambil daftar catatan jurnal terbaru (kompatibel dengan konsumen sederhana).
  Future<List<JournalEntry>> getJournalEntries();

  /// Mengambil satu halaman riwayat jurnal dengan cursor pagination (`GET /v1/journal-entries`).
  Future<Result<JournalPage>> getJournalPage({
    String? beforeCursor,
    int limit = 20,
  });

  /// Membaca detail satu entri jurnal (`GET /v1/journal-entries/:id`).
  Future<Result<JournalEntry>> getEntryDetail(String entryId);

  /// Memperbarui waktu makan, waktu konsumsi, atau revisi scan (`PATCH /v1/journal-entries/:id`).
  Future<Result<JournalEntry>> updateEntry({
    required String entryId,
    required int expectedVersion,
    JournalMealType? mealType,
    DateTime? consumedAt,
    int? scanRevision,
  });

  /// Menghapus sementara entri dari Beranda & Riwayat (`POST /v1/journal-entries/:id/removals`).
  Future<Result<JournalEntry>> removeEntryTemporarily({
    required String entryId,
    required int expectedVersion,
  });

  /// Mengembalikan entri yang dihapus sementara dalam jendela 5 menit (`POST .../restorations`).
  Future<Result<JournalEntry>> restoreRemovedEntry({
    required String entryId,
    required int expectedVersion,
  });

  /// Menghapus permanen entri jurnal beserta foto server (`DELETE /v1/journal-entries/:id`).
  Future<Result<void>> deleteEntryPermanently({
    required String entryId,
    required int expectedVersion,
  });

  /// Menghapus foto server satu entri tanpa menghapus data gizinya (`DELETE .../media`).
  Future<Result<void>> deleteEntryMedia(String entryId);

  /// Mengunduh byte foto privat pemilik (`GET /v1/media/:mediaId/content`); `null` jika `410`.
  Future<Result<Uint8List?>> downloadPrivateMedia(String mediaId);

  /// Menyinkronkan perubahan jurnal lintas perangkat berbasis `change_seq`.
  Future<Result<JournalSyncBatch>> syncDelta({
    required int afterCursor,
    int limit = 50,
  });
}
