import 'dart:typed_data';

import '../../../../core/error/app_exception.dart';
import '../../../../core/error/result.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/seporsee_api_client.dart';
import '../domain/entities/journal_entry.dart';
import '../domain/repositories/history_repository.dart';

/// Implementasi HTTP nyata [HistoryRepository] untuk seluruh rute `/v1/journal-entries*`
/// dan `/v1/media/:id/content`.
final class RemoteHistoryRepository implements HistoryRepository {
  /// Membuat [RemoteHistoryRepository] dengan [apiClient].
  const RemoteHistoryRepository({required this.apiClient});

  /// Klien HTTP terpusat seporsee.
  final SeporseeApiClient apiClient;

  @override
  Future<List<JournalEntry>> getJournalEntries() async {
    final result = await getJournalPage();
    return switch (result) {
      Success<JournalPage>(:final value) => value.entries,
      Failure<JournalPage>(:final exception) => throw exception,
    };
  }

  @override
  Future<Result<JournalPage>> getJournalPage({
    String? beforeCursor,
    int limit = 20,
  }) async {
    try {
      final query = <String, String>{
        'limit': limit.clamp(1, 50).toString(),
        'before': ?beforeCursor,
      };
      final json = await apiClient.getJson(ApiEndpoints.journalEntries, queryParameters: query);
      final rawEntries = json['entries'] as List<dynamic>? ?? const <dynamic>[];
      final entries = rawEntries
          .map((item) => JournalEntry.fromApiJson(item as Map<String, dynamic>))
          .toList(growable: false);
      return Success<JournalPage>(
        JournalPage(
          entries: entries,
          nextCursor: json['nextCursor'] as String?,
        ),
      );
    } on AppException catch (error) {
      return Failure<JournalPage>(error);
    } catch (error) {
      return Failure<JournalPage>(UnexpectedException(cause: error));
    }
  }

  @override
  Future<Result<JournalEntry>> getEntryDetail(String entryId) async {
    try {
      final json = await apiClient.getJson(ApiEndpoints.journalEntryById(entryId));
      return Success<JournalEntry>(JournalEntry.fromApiJson(json));
    } on AppException catch (error) {
      return Failure<JournalEntry>(error);
    } catch (error) {
      return Failure<JournalEntry>(UnexpectedException(cause: error));
    }
  }

  @override
  Future<Result<JournalEntry>> updateEntry({
    required String entryId,
    required int expectedVersion,
    JournalMealType? mealType,
    DateTime? consumedAt,
    int? scanRevision,
  }) async {
    try {
      final body = <String, dynamic>{
        'expectedVersion': expectedVersion,
        if (mealType != null) 'mealType': mealType.apiValue,
        if (consumedAt != null) 'consumedAt': consumedAt.toUtc().toIso8601String(),
        'scanRevision': ?scanRevision,
      };
      final json = await apiClient.patchJson(
        ApiEndpoints.journalEntryById(entryId),
        body: body,
      );
      return Success<JournalEntry>(JournalEntry.fromApiJson(json));
    } on AppException catch (error) {
      return Failure<JournalEntry>(error);
    } catch (error) {
      return Failure<JournalEntry>(UnexpectedException(cause: error));
    }
  }

  @override
  Future<Result<JournalEntry>> removeEntryTemporarily({
    required String entryId,
    required int expectedVersion,
  }) async {
    try {
      final json = await apiClient.postJson(
        ApiEndpoints.journalEntryRemovals(entryId),
        body: <String, int>{'expectedVersion': expectedVersion},
      );
      return Success<JournalEntry>(JournalEntry.fromApiJson(json));
    } on AppException catch (error) {
      return Failure<JournalEntry>(error);
    } catch (error) {
      return Failure<JournalEntry>(UnexpectedException(cause: error));
    }
  }

  @override
  Future<Result<JournalEntry>> restoreRemovedEntry({
    required String entryId,
    required int expectedVersion,
  }) async {
    try {
      final json = await apiClient.postJson(
        ApiEndpoints.journalEntryRestorations(entryId),
        body: <String, int>{'expectedVersion': expectedVersion},
      );
      return Success<JournalEntry>(JournalEntry.fromApiJson(json));
    } on AppException catch (error) {
      return Failure<JournalEntry>(error);
    } catch (error) {
      return Failure<JournalEntry>(UnexpectedException(cause: error));
    }
  }

  @override
  Future<Result<void>> deleteEntryPermanently({
    required String entryId,
    required int expectedVersion,
  }) async {
    try {
      await apiClient.deleteNoContent(
        ApiEndpoints.journalEntryById(entryId),
        queryParameters: <String, String>{'expectedVersion': expectedVersion.toString()},
      );
      return const Success<void>(null);
    } on AppException catch (error) {
      return Failure<void>(error);
    } catch (error) {
      return Failure<void>(UnexpectedException(cause: error));
    }
  }

  @override
  Future<Result<void>> deleteEntryMedia(String entryId) async {
    try {
      await apiClient.deleteNoContent(ApiEndpoints.journalEntryMedia(entryId));
      return const Success<void>(null);
    } on AppException catch (error) {
      return Failure<void>(error);
    } catch (error) {
      return Failure<void>(UnexpectedException(cause: error));
    }
  }

  @override
  Future<Result<Uint8List?>> downloadPrivateMedia(String mediaId) async {
    try {
      final bytes = await apiClient.downloadBinary(ApiEndpoints.mediaContent(mediaId));
      return Success<Uint8List?>(bytes);
    } on ApiException catch (error) {
      if (error.isMediaExpired || error.isNotFound) {
        return const Success<Uint8List?>(null);
      }
      return Failure<Uint8List?>(error);
    } on AppException catch (error) {
      return Failure<Uint8List?>(error);
    } catch (error) {
      return Failure<Uint8List?>(UnexpectedException(cause: error));
    }
  }

  @override
  Future<Result<JournalSyncBatch>> syncDelta({
    required int afterCursor,
    int limit = 50,
  }) async {
    try {
      final json = await apiClient.getJson(
        ApiEndpoints.journalSync,
        queryParameters: <String, String>{
          'after': afterCursor.toString(),
          'limit': limit.clamp(1, 50).toString(),
        },
      );
      final rawEntries = json['entries'] as List<dynamic>? ?? const <dynamic>[];
      final rawDeleted = json['deletedEntries'] as List<dynamic>? ?? const <dynamic>[];
      final rawDeletedMedia = (json['deletedMediaEntryIds'] as List<dynamic>? ?? const <dynamic>[])
          .cast<String>();
      return Success<JournalSyncBatch>(
        JournalSyncBatch(
          cursor: int.tryParse(json['cursor']?.toString() ?? '0') ?? afterCursor,
          hasMore: json['hasMore'] as bool? ?? false,
          entries: rawEntries
              .map((item) => JournalEntry.fromApiJson(item as Map<String, dynamic>))
              .toList(growable: false),
          deletedEntryIds: rawDeleted
              .map((item) => (item as Map<String, dynamic>)['entryId'] as String)
              .toList(growable: false),
          deletedMediaEntryIds: rawDeletedMedia,
        ),
      );
    } on AppException catch (error) {
      return Failure<JournalSyncBatch>(error);
    } catch (error) {
      return Failure<JournalSyncBatch>(UnexpectedException(cause: error));
    }
  }
}
