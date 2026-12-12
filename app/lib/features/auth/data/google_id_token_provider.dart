import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../../core/error/app_exception.dart';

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
        throw const ValidationException(
          message: 'Google tidak mengembalikan ID Token. Periksa konfigurasi OAuth Android.',
          code: 'google_missing_id_token',
        );
      }
      return token;
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled ||
          error.code == GoogleSignInExceptionCode.interrupted) {
        return null;
      }
      debugPrint(
        'GoogleSignInException: code=${error.code.name} desc=${error.description} details=${error.details}',
      );
      throw ValidationException(
        message: _mapGoogleSignInError(error),
        code: 'google_${error.code.name}',
        cause: error,
      );
    }
  }

  static String _mapGoogleSignInError(GoogleSignInException error) {
    final desc = (error.description ?? '').toLowerCase();
    if (desc.contains('28444') ||
        desc.contains('developer console') ||
        desc.contains('developer_error') ||
        error.code == GoogleSignInExceptionCode.clientConfigurationError ||
        error.code == GoogleSignInExceptionCode.providerConfigurationError) {
      return 'Konfigurasi Google Sign-In Android belum cocok (${error.code.name}). '
          'Pastikan SHA-1 keystore release dan OAuth Client Android di Google Cloud Console sudah terdaftar.';
    }
    if (desc.contains('no credential') || desc.contains('reauth')) {
      return 'Akun Google tidak tersedia atau perlu verifikasi ulang di perangkat ini. '
          'Pastikan akun Google aktif di Pengaturan Android lalu coba lagi.';
    }
    final detail = error.description?.trim();
    if (detail != null && detail.isNotEmpty && detail.length <= 90) {
      return 'Masuk dengan Google gagal (${error.code.name}: $detail).';
    }
    return 'Masuk dengan Google gagal (${error.code.name}). Coba lagi nanti.';
  }
}
