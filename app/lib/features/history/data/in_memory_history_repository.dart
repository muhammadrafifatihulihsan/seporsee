import '../domain/entities/journal_entry.dart';
import '../domain/repositories/history_repository.dart';

/// Implementasi [HistoryRepository] berbasis memori untuk pengembangan dan pratinjau UI.
final class InMemoryHistoryRepository implements HistoryRepository {
  /// Membuat [InMemoryHistoryRepository] dengan data awal sesuai Desain 16.
  const InMemoryHistoryRepository();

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
      aiNote:
          'Porsi seimbang dengan sumber protein hewani cukup. Pertimbangkan tambahan sayur segar di waktu makan berikutnya.',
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
      aiNote:
          'Camilan ringan tinggi serat oat yang cocok sebagai pengganjal sebelum makan siang.',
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
      aiNote:
          'Sumber protein nabati baik. Karena digoreng, perhatikan total asupan lemak harian.',
      photoAssetPath: 'assets/images/riwayat/tempe_goreng.png',
    ),
  ];

  @override
  Future<List<JournalEntry>> getJournalEntries() async => _seedEntries;
}
