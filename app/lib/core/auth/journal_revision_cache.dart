import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Small encrypted cache of immutable journal scan revisions. Never stores image bytes.
final class JournalRevisionCache {
  /// Creates a cache using the same storage backend as the account session.
  JournalRevisionCache(this._storage);

  static const _storageKey = 'seporsee.journal_revisions.v1';
  static const _maxRevisions = 20;
  final FlutterSecureStorage _storage;
  Future<void> _pending = Future<void>.value();
  int _sessionGeneration = 0;

  /// Generation captured before any network read, to reject writes from a cleared session.
  int get sessionGeneration => _sessionGeneration;

  Future<T?> _run<T>(Future<T?> Function() action) {
    final next = _pending.then((_) async {
      try {
        return await action();
      } catch (error) {
        debugPrint('[scan.history.cache] event=unavailable type=${error.runtimeType}');
        return null;
      }
    });
    _pending = next.then<void>((_) {});
    return next;
  }

  Future<Map<String, dynamic>> _entries(String accountId) async {
    final raw = await _storage.read(key: _storageKey);
    if (raw == null) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic> &&
          decoded['accountId'] == accountId &&
          decoded['revisions'] is Map<String, dynamic>) {
        return decoded['revisions'] as Map<String, dynamic>;
      }
    } on FormatException {
      debugPrint('[scan.history.cache] event=invalid_document');
    }
    return {};
  }

  /// Returns the API document for the requested account and exact scan revision.
  Future<Map<String, dynamic>?> read(String accountId, String scanId, int revision) =>
      _run<Map<String, dynamic>>(() async {
        final entries = await _entries(accountId);
        return entries['$scanId/$revision'] as Map<String, dynamic>?;
      }).timeout(
        const Duration(milliseconds: 400),
        onTimeout: () {
          debugPrint('[scan.history.cache] event=read_timeout');
          return null;
        },
      );

  Future<void> _save(String accountId, Map<String, dynamic> entries) => _storage.write(
    key: _storageKey,
    value: jsonEncode({'accountId': accountId, 'revisions': entries}),
  );

  /// Persists the newest revisions, keeping multiple revisions of one scan distinct.
  Future<void> write(
    String accountId,
    String scanId,
    int revision,
    Map<String, dynamic> json, {
    required int generation,
  }) async {
    await _run(() async {
      if (generation != _sessionGeneration) return;
      final entries = await _entries(accountId);
      final key = '$scanId/$revision';
      entries.remove(key);
      entries[key] = json;
      while (entries.length > _maxRevisions) {
        entries.remove(entries.keys.first);
      }
      await _save(accountId, entries);
    });
  }

  /// Removes the local copy of a revision after permanently deleting a journal entry.
  Future<void> remove(String accountId, String scanId, int revision) async {
    _sessionGeneration++;
    await _run(() async {
      final entries = await _entries(accountId);
      if (entries.remove('$scanId/$revision') != null) await _save(accountId, entries);
    });
  }

  /// Clears the cached documents when the local account session ends.
  Future<void> clear() async {
    _sessionGeneration++;
    await _run(() => _storage.delete(key: _storageKey));
  }
}
