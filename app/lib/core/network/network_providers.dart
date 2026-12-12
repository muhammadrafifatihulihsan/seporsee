import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';

import '../auth/auth_session.dart';
import '../auth/journal_revision_cache.dart';
import '../auth/session_storage.dart';
import '../config/app_env.dart';
import 'seporsee_api_client.dart';

/// Provider instans [http.Client] bersama (dapat ditimpa dengan `MockClient` di test).
final Provider<http.Client> httpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

/// Provider penyimpanan token sesi terenkripsi.
final Provider<SessionStorage> sessionStorageProvider = Provider<SessionStorage>(
  (ref) => SecureSessionStorage(journalRevisionCache: ref.watch(journalRevisionCacheProvider)),
);

/// Cache terenkripsi untuk pembacaan ulang revisi jurnal.
final journalRevisionCacheProvider = Provider<JournalRevisionCache>(
  (ref) => JournalRevisionCache(const FlutterSecureStorage()),
);

/// Provider penyimpanan preferensi ringan non-sensitif perangkat.
final Provider<AppPreferencesStorage> appPreferencesStorageProvider =
    Provider<AppPreferencesStorage>(
      (ref) => const SharedPreferencesAppStorage(),
    );

/// Provider generator UUID v4 (untuk `operationId` OTP dan `saveId` jurnal).
final Provider<Uuid> uuidProvider = Provider<Uuid>((ref) => const Uuid());

/// Mengelola state sesi autentikasi aktif di memori (disinkronkan dengan [SessionStorage]).
final class AuthSessionNotifier extends Notifier<AuthSession?> {
  @override
  AuthSession? build() => null;

  /// Menetapkan sesi aktif di memori sekaligus menyimpannya ke [SessionStorage].
  Future<void> setSession(AuthSession session) async {
    await ref.read(sessionStorageProvider).writeSession(session);
    state = session;
  }

  /// Memperbarui cache memori tanpa menulis ulang (dipakai setelah rotasi token internal).
  void syncFromStorage(AuthSession? session) {
    state = session;
  }

  /// Menghapus sesi aktif dari memori dan penyimpanan terenkripsi.
  Future<void> clearSession() async {
    await ref.read(sessionStorageProvider).clearSession();
    state = null;
  }
}

/// Provider state sesi aktif aplikasi.
final NotifierProvider<AuthSessionNotifier, AuthSession?> authSessionProvider =
    NotifierProvider<AuthSessionNotifier, AuthSession?>(AuthSessionNotifier.new);

/// Provider klien HTTP utama [SeporseeApiClient] dengan single-flight refresh.
final Provider<SeporseeApiClient> apiClientProvider = Provider<SeporseeApiClient>((ref) {
  return SeporseeApiClient(
    baseUri: AppEnv.resolvedApiUri,
    httpClient: ref.watch(httpClientProvider),
    sessionStorage: ref.watch(sessionStorageProvider),
    onSessionUpdated: (session) {
      ref.read(authSessionProvider.notifier).syncFromStorage(session);
    },
    onSessionExpired: () {
      ref.read(authSessionProvider.notifier).syncFromStorage(null);
    },
  );
});
