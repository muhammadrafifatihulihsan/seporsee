import 'dart:typed_data';

import '../../../../core/error/app_exception.dart';
import '../../../../core/error/result.dart';
import '../domain/entities/journal_entry.dart';
import '../domain/repositories/history_repository.dart';

/// Implementasi [HistoryRepository] berbasis memori untuk pengembangan dan pratinjau UI.
final class InMemoryHistoryRepository implements HistoryRepository {
  /// Membuat [InMemoryHistoryRepository] dengan data awal sesuai Desain 16.
  InMemoryHistoryRepository({List<JournalEntry>? initialEntries})
    : _entries = List<JournalEntry>.from(initialEntries ?? _seedEntries);

  static const List<JournalEntry> _seedEntries = <JournalEntry>[
    JournalEntry(
      id: 'journal-1',
      title: 'Nasi Ayam Goreng',
      mealType: JournalMealType.lunch,
      timeLabel: '12:15 WIB',
      portionSummary: 'Sedang · Digoreng · ~540 kkal',
      caloriesKcal: 540,
      dateGroupLabel: 'Hari ini, 5 Desember 2026',
      isToday: true,
      proteinGrams: 28,
      carbsGrams: 56,
      fatGrams: 22,
      aiNote: 'Porsi seimbang dengan sumber protein hewani cukup. Pertimbangkan tambahan sayur segar di waktu makan berikutnya.',
      photoAssetPath: 'assets/images/riwayat/nasi_ayam_goreng.png',
    ),
    JournalEntry(
      id: 'journal-2',
      title: 'Biskuit Gandum Oat',
      mealType: JournalMealType.snack,
      timeLabel: '08:40 WIB',
      portionSummary: '1 sajian (30 g) · ~140 kkal',
      caloriesKcal: 140,
      dateGroupLabel: 'Hari ini, 5 Desember 2026',
      isToday: true,
      proteinGrams: 3,
      carbsGrams: 20,
      fatGrams: 5,
      aiNote: 'Camilan ringan tinggi serat oat yang cocok sebagai pengganjal sebelum makan siang.',
      photoAssetPath: 'assets/images/riwayat/biskuit_gandum_oat.png',
    ),
    JournalEntry(
      id: 'journal-3',
      title: 'Tempe Goreng (2 ptg)',
      mealType: JournalMealType.dinner,
      timeLabel: '18:40 WIB',
      portionSummary: 'Sedang · Digoreng · ~195 kkal',
      caloriesKcal: 195,
      dateGroupLabel: 'Kemarin, 4 Desember 2026',
      isToday: false,
      proteinGrams: 12,
      carbsGrams: 9,
      fatGrams: 12,
      aiNote: 'Sumber protein nabati baik. Karena digoreng, perhatikan total asupan lemak harian.',
      photoAssetPath: 'assets/images/riwayat/tempe_goreng.png',
    ),
  ];

  final List<JournalEntry> _entries;
  final Map<String, JournalEntry> _removed = <String, JournalEntry>{};

  @override
  Future<List<JournalEntry>> getJournalEntries() async => List<JournalEntry>.unmodifiable(_entries);

  @override
  Future<Result<JournalPage>> getJournalPage({
    String? beforeCursor,
    int limit = 20,
  }) async {
    return Success<JournalPage>(
      JournalPage(entries: List<JournalEntry>.unmodifiable(_entries)),
    );
  }

  @override
  Future<Result<JournalEntry>> getEntryDetail(String entryId) async {
    for (final item in _entries) {
      if (item.id == entryId) return Success<JournalEntry>(item);
    }
    return const Failure<JournalEntry>(
      ValidationException(message: 'Entri jurnal tidak ditemukan.', code: 'not_found'),
    );
  }

  @override
  Future<Result<JournalEntry>> updateEntry({
    required String entryId,
    required int expectedVersion,
    JournalMealType? mealType,
    DateTime? consumedAt,
    int? scanRevision,
  }) async {
    final index = _entries.indexWhere((item) => item.id == entryId);
    if (index < 0) {
      return const Failure<JournalEntry>(
        ValidationException(message: 'Entri jurnal tidak ditemukan.', code: 'not_found'),
      );
    }
    final current = _entries[index];
    final updated = JournalEntry(
      id: current.id,
      title: current.title,
      mealType: mealType ?? current.mealType,
      timeLabel: current.timeLabel,
      portionSummary: current.portionSummary,
      caloriesKcal: current.caloriesKcal,
      dateGroupLabel: current.dateGroupLabel,
      isToday: current.isToday,
      proteinGrams: current.proteinGrams,
      carbsGrams: current.carbsGrams,
      fatGrams: current.fatGrams,
      aiNote: current.aiNote,
      photoAssetPath: current.photoAssetPath,
      entryVersion: current.entryVersion + 1,
      consumedAt: consumedAt ?? current.consumedAt,
      scanRevision: scanRevision ?? current.scanRevision,
    );
    _entries[index] = updated;
    return Success<JournalEntry>(updated);
  }

  @override
  Future<Result<JournalEntry>> removeEntryTemporarily({
    required String entryId,
    required int expectedVersion,
  }) async {
    final index = _entries.indexWhere((item) => item.id == entryId);
    if (index < 0) {
      return const Failure<JournalEntry>(
        ValidationException(message: 'Entri jurnal tidak ditemukan.', code: 'not_found'),
      );
    }
    final removed = _entries.removeAt(index);
    final withVersion = JournalEntry(
      id: removed.id,
      title: removed.title,
      mealType: removed.mealType,
      timeLabel: removed.timeLabel,
      portionSummary: removed.portionSummary,
      caloriesKcal: removed.caloriesKcal,
      dateGroupLabel: removed.dateGroupLabel,
      isToday: removed.isToday,
      proteinGrams: removed.proteinGrams,
      carbsGrams: removed.carbsGrams,
      fatGrams: removed.fatGrams,
      aiNote: removed.aiNote,
      photoAssetPath: removed.photoAssetPath,
      entryVersion: removed.entryVersion + 1,
      removedAt: DateTime.now().toUtc(),
      restoreUntil: DateTime.now().toUtc().add(const Duration(minutes: 5)),
    );
    _removed[entryId] = withVersion;
    return Success<JournalEntry>(withVersion);
  }

  @override
  Future<Result<JournalEntry>> restoreRemovedEntry({
    required String entryId,
    required int expectedVersion,
  }) async {
    final item = _removed.remove(entryId);
    if (item == null) {
      return const Failure<JournalEntry>(
        ValidationException(message: 'Jendela pemulihan sudah berakhir.', code: 'expired'),
      );
    }
    final restored = JournalEntry(
      id: item.id,
      title: item.title,
      mealType: item.mealType,
      timeLabel: item.timeLabel,
      portionSummary: item.portionSummary,
      caloriesKcal: item.caloriesKcal,
      dateGroupLabel: item.dateGroupLabel,
      isToday: item.isToday,
      proteinGrams: item.proteinGrams,
      carbsGrams: item.carbsGrams,
      fatGrams: item.fatGrams,
      aiNote: item.aiNote,
      photoAssetPath: item.photoAssetPath,
      entryVersion: item.entryVersion + 1,
    );
    _entries.insert(0, restored);
    return Success<JournalEntry>(restored);
  }

  @override
  Future<Result<void>> deleteEntryPermanently({
    required String entryId,
    required int expectedVersion,
  }) async {
    _entries.removeWhere((item) => item.id == entryId);
    _removed.remove(entryId);
    return const Success<void>(null);
  }

  @override
  Future<Result<void>> deleteEntryMedia(String entryId) async {
    return const Success<void>(null);
  }

  @override
  Future<Result<Uint8List?>> downloadPrivateMedia(String mediaId) async {
    return const Success<Uint8List?>(null);
  }

  @override
  Future<Result<JournalSyncBatch>> syncDelta({
    required int afterCursor,
    int limit = 50,
  }) async {
    return Success<JournalSyncBatch>(
      JournalSyncBatch(
        cursor: afterCursor,
        hasMore: false,
        entries: List<JournalEntry>.unmodifiable(_entries),
        deletedEntryIds: const <String>[],
        deletedMediaEntryIds: const <String>[],
      ),
    );
  }
}
