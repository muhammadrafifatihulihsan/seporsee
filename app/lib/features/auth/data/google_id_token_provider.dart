import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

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

/// Implementasi native Google Sign-In memakai `google_sign_in` (Android Credential Manager).
final class NativeGoogleIdTokenProvider implements GoogleIdTokenProvider {
  /// Membuat [NativeGoogleIdTokenProvider] dengan Web OAuth [serverClientId].
  const NativeGoogleIdTokenProvider({required this.serverClientId});

  /// Web Application OAuth 2.0 Client ID sebagai audience token backend.
  final String serverClientId;

  @override
  Future<String?> requestIdToken({required String nonce}) async {
    if (kIsWeb) {
      throw UnsupportedError(
        'Masuk dengan Google native saat ini didukung pada aplikasi Android.',
      );
    }
    final clientId = serverClientId.trim();
    if (clientId.isEmpty) {
      throw UnsupportedError(
        'Masuk dengan Google memerlukan konfigurasi GOOGLE_SERVER_CLIENT_ID pada build Android.',
      );
    }

    final signIn = GoogleSignIn.instance;
    try {
      await signIn.initialize(serverClientId: clientId, nonce: nonce);
      if (!signIn.supportsAuthenticate()) {
        throw UnsupportedError('Perangkat ini tidak mendukung pemilih akun Google interaktif.');
      }
      final account = await signIn.authenticate(scopeHint: const <String>['email', 'profile']);
      final token = account.authentication.idToken;
      if (token == null || token.trim().isEmpty) {
        throw StateError('Google tidak mengembalikan ID Token. Periksa konfigurasi OAuth.');
      }
      return token;
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled ||
          error.code == GoogleSignInExceptionCode.interrupted) {
        return null;
      }
      throw StateError('Masuk dengan Google gagal (${error.code.name}). Coba lagi nanti.');
    }
  }
}
