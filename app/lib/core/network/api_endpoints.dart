/// Mendefinisikan jalur endpoint HTTP yang disediakan oleh backend `api/`.
///
/// Kontrak jalur ini harus tetap selaras dengan definisi rute pada paket
/// `@seporsee/api`.
abstract final class ApiEndpoints {
  /// Endpoint akar yang mengembalikan ringkasan penanda layanan backend.
  static const String root = '/';

  /// Endpoint pemeriksa kesehatan layanan backend seporsee.
  static const String health = '/health';
}
