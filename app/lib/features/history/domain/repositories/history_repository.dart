import '../entities/journal_entry.dart';

/// Kontrak repositori untuk mengambil daftar riwayat jurnal makanan pengguna.
abstract interface class HistoryRepository {
  /// Mengambil seluruh catatan jurnal makanan terurut dari terbaru ke terlama.
  Future<List<JournalEntry>> getJournalEntries();
}
