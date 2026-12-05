/// Kelas dasar pengecualian terstruktur pada lapisan aplikasi seporsee.
///
/// Gunakan subkelas spesifik seperti [NetworkException], [ValidationException],
/// atau [UnexpectedException] agar lapisan presentasi dapat menampilkan pesan
/// pemulihan yang jelas dalam bahasa Indonesia.
sealed class AppException implements Exception {
  /// Membuat instans [AppException] dengan pesan ramah pengguna dan kode galat.
  const AppException({
    required this.message,
    required this.code,
    this.cause,
  });

  /// Pesan ringkas berbahasa Indonesia yang aman ditampilkan ke pengguna.
  final String message;

  /// Pengidentifikasi galat stabil untuk kebutuhan pencatatan dan pelacakan.
  final String code;

  /// Pengecualian atau objek asal bila tersedia untuk keperluan diagnostik.
  final Object? cause;

  @override
  String toString() => 'AppException(code: $code, message: $message)';
}

/// Pengecualian yang merepresentasikan kegagalan komunikasi jaringan atau API.
final class NetworkException extends AppException {
  /// Membuat [NetworkException] dengan pesan bawaan berbahasa Indonesia.
  const NetworkException({
    super.message = 'Tidak dapat terhubung ke layanan seporsee. Periksa koneksi Anda.',
    super.code = 'network_error',
    super.cause,
  });
}

/// Pengecualian untuk kegagalan validasi masukan atau kontrak data.
final class ValidationException extends AppException {
  /// Membuat [ValidationException] dengan pesan validasi yang spesifik.
  const ValidationException({
    required super.message,
    super.code = 'validation_error',
    super.cause,
  });
}

/// Pengecualian untuk kondisi tak terduga di luar skenario jaringan atau validasi.
final class UnexpectedException extends AppException {
  /// Membuat [UnexpectedException] dengan pesan pemulihan yang netral.
  const UnexpectedException({
    super.message = 'Terjadi kendala tak terduga. Silakan coba lagi beberapa saat lagi.',
    super.code = 'unexpected_error',
    super.cause,
  });
}
