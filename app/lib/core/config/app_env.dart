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
  /// Nilai bawaan mengarah ke server lokal `http://127.0.0.1:8888`. Saat
  /// menguji pada emulator Android, oper `--dart-define=API_BASE_URL=http://10.0.2.2:8888`
  /// atau untuk staging `--dart-define=API_BASE_URL=https://api.rafitesting.cloud`.
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:8888',
  );

  /// Web OAuth 2.0 Client ID dari Google Cloud Console untuk Google Sign-In native.
  static const String googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue: '',
  );

  /// URI dasar backend yang telah diuraikan dari [apiBaseUrl].
  static Uri get resolvedApiUri => Uri.parse(apiBaseUrl);

  /// URI lengkap menuju endpoint pemeriksa kesiapan backend [ApiEndpoints.health].
  static Uri get healthUri => resolvedApiUri.resolve(ApiEndpoints.health);
}
