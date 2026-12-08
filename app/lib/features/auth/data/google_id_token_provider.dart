/// Kontrak adaptor untuk mengambil Google ID Token dari pemilih akun Google native.
///
/// Dipisahkan sebagai interface agar implementasi Android (`google_sign_in` /
/// Credential Manager) dapat diuji secara deterministik tanpa layanan Google asli.
abstract interface class GoogleIdTokenProvider {
  /// Meminta Google ID Token terikat pada [nonce] sekali pakai dari backend.
  ///
  /// Mengembalikan `null` jika pengguna membatalkan pemilih akun.
  Future<String?> requestIdToken({required String nonce});
}

/// Implementasi bawaan ketika Google Sign-In native belum dikonfigurasi pada build ini.
final class UnconfiguredGoogleIdTokenProvider implements GoogleIdTokenProvider {
  /// Membuat instans [UnconfiguredGoogleIdTokenProvider].
  const UnconfiguredGoogleIdTokenProvider();

  @override
  Future<String?> requestIdToken({required String nonce}) async {
    throw UnsupportedError(
      'Masuk dengan Google memerlukan konfigurasi GOOGLE_SERVER_CLIENT_ID pada build Android.',
    );
  }
}
