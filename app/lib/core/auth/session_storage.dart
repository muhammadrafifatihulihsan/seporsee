import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'auth_session.dart';
import 'journal_revision_cache.dart';

/// Kontrak penyimpanan terenkripsi untuk token sesi autentikasi.
abstract interface class SessionStorage {
  /// Membaca [AuthSession] tersimpan, atau `null` bila belum masuk / rusak.
  Future<AuthSession?> readSession();

  /// Menyimpan [AuthSession] terbaru secara atomik.
  Future<void> writeSession(AuthSession session);

  /// Menghapus seluruh token sesi dari penyimpanan perangkat.
  Future<void> clearSession();
}

/// Implementasi [SessionStorage] berbasis `flutter_secure_storage`.
final class SecureSessionStorage implements SessionStorage {
  /// Membuat [SecureSessionStorage] dengan instans [FlutterSecureStorage] opsional.
  SecureSessionStorage({FlutterSecureStorage? storage, JournalRevisionCache? journalRevisionCache})
    : _storage = storage ?? const FlutterSecureStorage(),
      _journalRevisionCache =
          journalRevisionCache ?? JournalRevisionCache(storage ?? const FlutterSecureStorage());

  static const String _sessionKey = 'seporsee.auth.session.v1';
  final FlutterSecureStorage _storage;
  final JournalRevisionCache _journalRevisionCache;

  @override
  Future<AuthSession?> readSession() async {
    try {
      final raw = await _storage.read(key: _sessionKey).timeout(const Duration(seconds: 2));
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      return AuthSession.fromJson(decoded);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> writeSession(AuthSession session) async {
    await _storage.write(key: _sessionKey, value: jsonEncode(session.toJson()));
  }

  @override
  Future<void> clearSession() async {
    await _journalRevisionCache.clear();
    await _storage.delete(key: _sessionKey);
  }
}

/// Implementasi [SessionStorage] di memori untuk pengujian deterministik.
final class InMemorySessionStorage implements SessionStorage {
  /// Membuat [InMemorySessionStorage] dengan sesi awal opsional.
  InMemorySessionStorage({AuthSession? initialSession}) : _session = initialSession;

  AuthSession? _session;

  @override
  Future<AuthSession?> readSession() async => _session;

  @override
  Future<void> writeSession(AuthSession session) async {
    _session = session;
  }

  @override
  Future<void> clearSession() async {
    _session = null;
  }
}

/// Kontrak penyimpanan preferensi ringan non-sensitif perangkat.
abstract interface class AppPreferencesStorage {
  /// Apakah pengguna sudah pernah melihat layar Getting Started (`02`).
  Future<bool> hasSeenGettingStarted();

  /// Menandai bahwa pengguna sudah melewati layar Getting Started (`02`).
  Future<void> markGettingStartedSeen();

  /// Membaca kursor sinkronisasi jurnal terakhir (`change_seq`) per akun.
  Future<int> readJournalSyncCursor(String accountId);

  /// Menyimpan kursor sinkronisasi jurnal terakhir (`change_seq`) per akun.
  Future<void> writeJournalSyncCursor(String accountId, int cursor);

  /// Menghapus state lokal milik akun tertentu (dipanggil saat keluar/hapus akun).
  Future<void> clearAccountState(String accountId);
}

/// Implementasi [AppPreferencesStorage] berbasis `shared_preferences`.
final class SharedPreferencesAppStorage implements AppPreferencesStorage {
  /// Membuat instans [SharedPreferencesAppStorage].
  const SharedPreferencesAppStorage();

  static const String _seenGettingStartedKey = 'seporsee.seen_getting_started.v1';
  static String _syncCursorKey(String accountId) => 'seporsee.journal_cursor.$accountId';

  @override
  Future<bool> hasSeenGettingStarted() async {
    try {
      final prefs = await SharedPreferences.getInstance().timeout(const Duration(seconds: 2));
      return prefs.getBool(_seenGettingStartedKey) ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> markGettingStartedSeen() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_seenGettingStartedKey, true);
    } catch (_) {
      // Abaikan bila kanal plugin tidak tersedia pada lingkungan pengujian widget.
    }
  }

  @override
  Future<int> readJournalSyncCursor(String accountId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getInt(_syncCursorKey(accountId)) ?? 0;
    } catch (_) {
      return 0;
    }
  }

  @override
  Future<void> writeJournalSyncCursor(String accountId, int cursor) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_syncCursorKey(accountId), cursor);
    } catch (_) {
      // Abaikan bila kanal plugin tidak tersedia pada lingkungan pengujian widget.
    }
  }

  @override
  Future<void> clearAccountState(String accountId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_syncCursorKey(accountId));
    } catch (_) {
      // Abaikan bila kanal plugin tidak tersedia pada lingkungan pengujian widget.
    }
  }
}

/// Implementasi [AppPreferencesStorage] di memori untuk pengujian deterministik.
final class InMemoryAppPreferencesStorage implements AppPreferencesStorage {
  /// Membuat [InMemoryAppPreferencesStorage] untuk pengujian.
  InMemoryAppPreferencesStorage({this.seenGettingStarted = false});

  /// Status apakah pengguna sudah melihat layar pembuka.
  bool seenGettingStarted;
  final Map<String, int> _cursors = <String, int>{};

  @override
  Future<bool> hasSeenGettingStarted() async => seenGettingStarted;

  @override
  Future<void> markGettingStartedSeen() async {
    seenGettingStarted = true;
  }

  @override
  Future<int> readJournalSyncCursor(String accountId) async => _cursors[accountId] ?? 0;

  @override
  Future<void> writeJournalSyncCursor(String accountId, int cursor) async {
    _cursors[accountId] = cursor;
  }

  @override
  Future<void> clearAccountState(String accountId) async {
    _cursors.remove(accountId);
  }
}
