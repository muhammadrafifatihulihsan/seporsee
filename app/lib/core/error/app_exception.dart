/// Kelas dasar pengecualian terstruktur pada lapisan aplikasi seporsee.
///
/// Gunakan subkelas spesifik seperti [ApiException], [NetworkException],
/// [ValidationException], atau [UnexpectedException] agar lapisan presentasi
/// dapat menampilkan pesan pemulihan yang jelas dalam bahasa Indonesia.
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

/// Pengecualian terstruktur dari respons galat HTTP backend Fastify
/// (`{ error, message, requestId }`).
final class ApiException extends AppException {
  /// Membuat [ApiException] dari respons galat API.
  const ApiException({
    required super.message,
    required super.code,
    required this.statusCode,
    this.requestId,
    super.cause,
  });

  /// Kode status HTTP dari server (mis. `400`, `401`, `409`, `410`, `429`).
  final int statusCode;

  /// ID permintaan dari server untuk korelasi log diagnostik.
  final String? requestId;

  /// Menandakan sesi tidak sah atau kedaluwarsa (`401 UNAUTHORIZED`).
  bool get isUnauthorized => statusCode == 401 || code == 'UNAUTHORIZED';

  /// Menandakan kombinasi email atau kata sandi tidak cocok (`INVALID_CREDENTIALS`).
  bool get isInvalidCredentials => code == 'INVALID_CREDENTIALS';

  /// Menandakan kata sandi terdeteksi pada daftar kebocoran (`WEAK_PASSWORD`).
  bool get isWeakPassword => code == 'WEAK_PASSWORD';

  /// Menandakan akun email sudah terdaftar dan perlu tautan Google manual (`ACCOUNT_LINK_REQUIRED`).
  bool get isAccountLinkRequired => code == 'ACCOUNT_LINK_REQUIRED';

  /// Menandakan konflik versi atau perubahan bersamaan (`409 CONFLICT`).
  bool get isConflict => statusCode == 409 || code == 'CONFLICT';

  /// Menandakan media server sudah kedaluwarsa atau dihapus (`410 MEDIA_EXPIRED`).
  bool get isMediaExpired => statusCode == 410 || code == 'MEDIA_EXPIRED';

  /// Menandakan batas percobaan terlampaui (`429 RATE_LIMITED`).
  bool get isRateLimited => statusCode == 429 || code == 'RATE_LIMITED';

  /// Menandakan sumber daya tidak ditemukan (`404 NOT_FOUND`).
  bool get isNotFound => statusCode == 404 || code == 'NOT_FOUND';

  /// Menandakan layanan sementara belum siap (`503 SERVICE_UNAVAILABLE`).
  bool get isServiceUnavailable => statusCode == 503 || code == 'SERVICE_UNAVAILABLE';

  @override
  String toString() =>
      'ApiException(statusCode: $statusCode, code: $code, requestId: $requestId, message: $message)';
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
