/// Menyimpan konstanta domain dan lokalisasi bawaan produk seporsee.
///
/// Seluruh nilai di kelas ini bersifat konstan dan selaras dengan kebijakan
/// bahasa Indonesia serta zona waktu operasional bisnis.
abstract final class AppConstants {
  /// Nama resmi produk yang ditampilkan pada antarmuka pengguna.
  static const String appName = 'seporsee';

  /// Kode bahasa utama aplikasi sesuai kebijakan lokalisasi `id-ID`.
  static const String defaultLocaleCode = 'id';

  /// Zona waktu bisnis bawaan untuk pencatatan riwayat dan komunikasi backend.
  static const String defaultTimeZone = 'Asia/Jakarta';

  /// Batas waktu tunggu koneksi awal ke layanan backend dalam detik.
  static const Duration apiConnectTimeout = Duration(seconds: 10);
}
