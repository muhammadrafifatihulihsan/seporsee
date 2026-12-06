import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/in_memory_history_repository.dart';
import '../../domain/entities/journal_entry.dart';
import '../../domain/repositories/history_repository.dart';

/// Provider untuk instans [HistoryRepository].
final Provider<HistoryRepository> historyRepositoryProvider =
    Provider<HistoryRepository>(
  (ref) => const InMemoryHistoryRepository(),
);

/// Provider untuk mengambil daftar entri [JournalEntry] secara asinkron.
final FutureProvider<List<JournalEntry>> journalEntriesProvider =
    FutureProvider<List<JournalEntry>>(
  (ref) => ref.watch(historyRepositoryProvider).getJournalEntries(),
);
