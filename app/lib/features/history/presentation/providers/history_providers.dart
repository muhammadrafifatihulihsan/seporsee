import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/app_exception.dart';
import '../../../../core/error/result.dart';
import '../../../../core/network/network_providers.dart';
import '../../../home/presentation/providers/home_providers.dart';
import '../../data/remote_history_repository.dart';
import '../../domain/entities/journal_entry.dart';
import '../../domain/repositories/history_repository.dart';

/// Provider untuk instans [HistoryRepository] aktif yang terhubung ke `/v1/journal-entries*`.
final Provider<HistoryRepository> historyRepositoryProvider = Provider<HistoryRepository>(
  (ref) => RemoteHistoryRepository(apiClient: ref.watch(apiClientProvider)),
);

/// State terpaginasi untuk layar Riwayat Jurnal (`16`).
final class HistoryViewState {
  /// Membuat [HistoryViewState].
  const HistoryViewState({
    required this.entries,
    this.nextCursor,
    this.isLoadingMore = false,
  });

  /// Seluruh entri jurnal yang telah dimuat pada layar.
  final List<JournalEntry> entries;

  /// Kursor `before` untuk memuat halaman berikutnya, atau `null` bila selesai.
  final String? nextCursor;

  /// Menandakan apakah pemuatan halaman berikutnya sedang berjalan.
  final bool isLoadingMore;

  /// Apakah masih tersedia halaman lanjutan di server.
  bool get hasMore => nextCursor != null && nextCursor!.isNotEmpty;

  /// Menghasilkan salinan [HistoryViewState].
  HistoryViewState copyWith({
    List<JournalEntry>? entries,
    String? nextCursor,
    bool clearNextCursor = false,
    bool? isLoadingMore,
  }) {
    return HistoryViewState(
      entries: entries ?? this.entries,
      nextCursor: clearNextCursor ? null : (nextCursor ?? this.nextCursor),
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    );
  }
}

/// Pengelola state daftar, pagination, edit, hapus/urungkan, dan hapus permanen jurnal.
final class HistoryController extends AsyncNotifier<HistoryViewState> {
  @override
  Future<HistoryViewState> build() async {
    ref.watch(authSessionProvider.select((session) => session?.accountId));
    final repo = ref.watch(historyRepositoryProvider);
    final result = await repo.getJournalPage();
    return switch (result) {
      Success<JournalPage>(:final value) => HistoryViewState(
        entries: value.entries,
        nextCursor: value.nextCursor,
      ),
      Failure<JournalPage>(:final exception) => throw exception,
    };
  }

  /// Memuat ulang halaman pertama dari server dan menyelaraskan grafik Beranda.
  Future<void> refresh() async {
    ref.invalidate(homeDashboardProvider);
    final next = await AsyncValue.guard<HistoryViewState>(build);
    state = next;
  }

  /// Memuat halaman berikutnya memakai [HistoryViewState.nextCursor].
  Future<AppException?> loadMore() async {
    final current = state.asData?.value;
    if (current == null || !current.hasMore || current.isLoadingMore) {
      return null;
    }
    state = AsyncData<HistoryViewState>(current.copyWith(isLoadingMore: true));
    final result = await ref
        .read(historyRepositoryProvider)
        .getJournalPage(beforeCursor: current.nextCursor);
    return switch (result) {
      Success<JournalPage>(:final value) => () {
        state = AsyncData<HistoryViewState>(
          HistoryViewState(
            entries: <JournalEntry>[...current.entries, ...value.entries],
            nextCursor: value.nextCursor,
          ),
        );
        return null;
      }(),
      Failure<JournalPage>(:final exception) => () {
        state = AsyncData<HistoryViewState>(current.copyWith(isLoadingMore: false));
        return exception;
      }(),
    };
  }

  /// Memperbarui waktu makan satu entri dengan optimistic locking (`expectedVersion`).
  Future<AppException?> updateMealType({
    required JournalEntry entry,
    required JournalMealType mealType,
  }) async {
    final result = await ref
        .read(historyRepositoryProvider)
        .updateEntry(
          entryId: entry.id,
          expectedVersion: entry.entryVersion,
          mealType: mealType,
        );
    return switch (result) {
      Success<JournalEntry>(:final value) => () {
        final current = state.asData?.value;
        if (current != null) {
          final updated = current.entries
              .map((item) => item.id == value.id ? value : item)
              .toList(growable: false);
          state = AsyncData<HistoryViewState>(current.copyWith(entries: updated));
        }
        ref.invalidate(homeDashboardProvider);
        return null;
      }(),
      Failure<JournalEntry>(:final exception) => exception,
    };
  }

  /// Menghapus sementara entri jurnal dan mengembalikan entri terhapus (untuk **Urungkan** 5 menit).
  Future<Result<JournalEntry>> removeTemporarily(JournalEntry entry) async {
    final result = await ref
        .read(historyRepositoryProvider)
        .removeEntryTemporarily(
          entryId: entry.id,
          expectedVersion: entry.entryVersion,
        );
    if (result is Success<JournalEntry>) {
      final current = state.asData?.value;
      if (current != null) {
        state = AsyncData<HistoryViewState>(
          current.copyWith(
            entries: current.entries.where((item) => item.id != entry.id).toList(growable: false),
          ),
        );
      }
      ref.invalidate(homeDashboardProvider);
    }
    return result;
  }

  /// Memulihkan entri yang baru dihapus sementara dalam jendela 5 menit.
  Future<AppException?> restoreEntry(JournalEntry removedEntry) async {
    final result = await ref
        .read(historyRepositoryProvider)
        .restoreRemovedEntry(
          entryId: removedEntry.id,
          expectedVersion: removedEntry.entryVersion,
        );
    return switch (result) {
      Success<JournalEntry>() => () {
        ref.invalidateSelf();
        ref.invalidate(homeDashboardProvider);
        return null;
      }(),
      Failure<JournalEntry>(:final exception) => exception,
    };
  }

  /// Menghapus permanen entri jurnal beserta media server-nya.
  Future<AppException?> deletePermanently(JournalEntry entry) async {
    final accountId = ref.read(authSessionProvider)?.accountId;
    final revisionCache = ref.read(journalRevisionCacheProvider);
    final result = await ref
        .read(historyRepositoryProvider)
        .deleteEntryPermanently(
          entryId: entry.id,
          expectedVersion: entry.entryVersion,
        );
    return switch (result) {
      Success<void>() => () {
        if (accountId != null && entry.scanId != null && entry.scanRevision != null) {
          unawaited(revisionCache.remove(accountId, entry.scanId!, entry.scanRevision!));
        }
        final current = state.asData?.value;
        if (current != null) {
          state = AsyncData<HistoryViewState>(
            current.copyWith(
              entries: current.entries.where((item) => item.id != entry.id).toList(growable: false),
            ),
          );
        }
        ref.invalidate(homeDashboardProvider);
        return null;
      }(),
      Failure<void>(:final exception) => exception,
    };
  }

  /// Menghapus foto server milik satu entri tanpa menghapus catatan gizinya.
  Future<AppException?> deleteEntryMedia(JournalEntry entry) async {
    final result = await ref.read(historyRepositoryProvider).deleteEntryMedia(entry.id);
    if (result is Success<void>) {
      ref
        ..invalidateSelf()
        ..invalidate(homeDashboardProvider);
      return null;
    }
    return result.errorOrNull;
  }
}

/// Provider pengelola layar Riwayat Jurnal (`16`).
final AsyncNotifierProvider<HistoryController, HistoryViewState> historyControllerProvider =
    AsyncNotifierProvider<HistoryController, HistoryViewState>(HistoryController.new);

/// Provider daftar entri jurnal untuk konsumen sederhana.
final FutureProvider<List<JournalEntry>> journalEntriesProvider =
    FutureProvider<List<JournalEntry>>(
      (ref) => ref.watch(historyRepositoryProvider).getJournalEntries(),
    );

/// Provider unduh byte foto privat berotorisasi (`GET /v1/media/:mediaId/content`).
final privateMediaBytesProvider = FutureProvider.family<Uint8List?, String>((ref, mediaId) async {
  final result = await ref.watch(historyRepositoryProvider).downloadPrivateMedia(mediaId);
  return result.valueOrNull;
});
