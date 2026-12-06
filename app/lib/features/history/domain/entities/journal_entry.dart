/// Jenis waktu makan pada catatan jurnal harian seporsee.
enum JournalMealType {
  /// Sarapan pagi.
  breakfast('Sarapan'),

  /// Makan siang.
  lunch('Makan siang'),

  /// Camilan atau selingan.
  snack('Camilan'),

  /// Makan malam.
  dinner('Makan malam');

  const JournalMealType(this.label);

  /// Label berbahasa Indonesia untuk ditampilkan pada badge kartu riwayat.
  final String label;
}

/// Entitas satu catatan makanan pada layar Riwayat Jurnal (Desain 16).
final class JournalEntry {
  /// Membuat [JournalEntry] dengan data ringkas nutrisi dan metadata waktu.
  const JournalEntry({
    required this.id,
    required this.title,
    required this.mealType,
    required this.timeLabel,
    required this.portionSummary,
    required this.caloriesKcal,
    required this.dateGroupLabel,
    required this.isToday,
    required this.proteinGrams,
    required this.carbsGrams,
    required this.fatGrams,
    required this.aiNote,
    required this.photoAssetPath,
  });

  /// Pengenal unik catatan jurnal.
  final String id;

  /// Nama makanan atau sajian utama.
  final String title;

  /// Kategori waktu makan.
  final JournalMealType mealType;

  /// Jam pencatatan berformat `HH:mm WIB`.
  final String timeLabel;

  /// Ringkasan porsi, cara olah, dan perkiraan kalori (mis. `Sedang · Digoreng · ~540 kkal`).
  final String portionSummary;

  /// Perkiraan energi dalam kkal.
  final int caloriesKcal;

  /// Label kelompok tanggal (mis. `Hari ini, 5 Desember 2026`).
  final String dateGroupLabel;

  /// Menandakan apakah catatan ini termasuk kelompok hari ini.
  final bool isToday;

  /// Perkiraan protein dalam gram.
  final int proteinGrams;

  /// Perkiraan karbohidrat dalam gram.
  final int carbsGrams;

  /// Perkiraan lemak dalam gram.
  final int fatGrams;

  /// Ringkasan catatan AI untuk ditampilkan pada lembar hasil analisis.
  final String aiNote;

  /// Path aset foto makanan untuk thumbnail dan pratinjau zoom.
  final String photoAssetPath;
}
