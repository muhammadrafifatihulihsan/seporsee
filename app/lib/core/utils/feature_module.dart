/// Status implementasi awal suatu modul fitur di dalam struktur `lib/features/`.
enum FeatureLayerStatus {
  /// Struktur direktori Clean Architecture (`data`, `domain`, `presentation`)
  /// sudah disiapkan dan menunggu implementasi fitur pada tahap berikutnya.
  scaffolded,

  /// Modul sudah memiliki irisan vertikal awal yang aktif pada fase persiapan.
  placeholderActive,
}

/// Deskripsi ringkas sebuah modul fitur terdaftar di aplikasi seporsee.
final class FeatureModuleDescriptor {
  /// Membuat [FeatureModuleDescriptor] untuk mendaftarkan batas modul fitur.
  const FeatureModuleDescriptor({
    required this.key,
    required this.title,
    required this.summary,
    required this.status,
  });

  /// Kunci direktori modul di bawah `lib/features/`, misalnya `scan`.
  final String key;

  /// Nama fitur berbahasa Indonesia untuk ditampilkan pada halaman indeks awal.
  final String title;

  /// Penjelasan singkat tanggung jawab modul sesuai batas fitur PRD.
  final String summary;

  /// Status kematangan modul pada fase setup awal.
  final FeatureLayerStatus status;
}
