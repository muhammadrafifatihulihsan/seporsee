import '../network/api_endpoints.dart';

/// Menyediakan konfigurasi lingkungan aplikasi yang dibaca saat kompilasi.
///
/// Nilai disuntikkan melalui `--dart-define` agar build Android dan Web tetap
/// independen dari berkas `.env` tersembunyi di sisi klien.
abstract final class AppEnv {
  /// Nama lingkungan eksekusi saat ini, misalnya `development` atau `production`.
  static const String environment = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'development',
  );

  /// URL dasar layanan backend `api/` seporsee.
  ///
  /// Nilai bawaan mengarah ke server lokal `http://127.0.0.1:3000`. Saat
  /// menguji pada emulator Android, oper `--dart-define=API_BASE_URL=http://10.0.2.2:3000`.
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:3000',
  );

  /// URI dasar backend yang telah diuraikan dari [apiBaseUrl].
  static Uri get resolvedApiUri => Uri.parse(apiBaseUrl);

  /// URI lengkap menuju endpoint pemeriksa kesiapan backend [ApiEndpoints.health].
  static Uri get healthUri => resolvedApiUri.resolve(ApiEndpoints.health);
}
