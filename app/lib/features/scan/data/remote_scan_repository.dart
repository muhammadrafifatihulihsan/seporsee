import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/auth/journal_revision_cache.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/error/result.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/seporsee_api_client.dart';
import '../../history/domain/entities/journal_entry.dart';
import '../domain/entities/scan_models.dart';
import '../domain/repositories/scan_repository.dart';

/// Implementasi HTTP nyata [ScanRepository] yang terhubung ke `/v1/catalog/foods`,
/// `/v1/media/uploads`, `/v1/scans*`, dan `/v1/journal-entries`.
final class RemoteScanRepository implements ScanRepository {
  /// Membuat [RemoteScanRepository] dengan [apiClient] dan [uuid].
  RemoteScanRepository({
    required this.apiClient,
    required this.uuid,
    this.revisionCache,
    this.readAccountId,
  });

  /// Klien HTTP terpusat seporsee.
  final SeporseeApiClient apiClient;

  /// Generator UUID v4 untuk `saveId` idempoten saat menyimpan ke jurnal.
  final Uuid uuid;

  /// Optional local storage for confirmed journal revisions.
  final JournalRevisionCache? revisionCache;

  /// Reads the current account without subscribing to access token rotations.
  final String? Function()? readAccountId;

  final _pendingJournalSaves = <(String?, String), Map<String, dynamic>>{};

  @override
  Future<Result<MealScanSnapshot>> getMealRevision({
    required String scanId,
    required int revision,
  }) async {
    final clock = Stopwatch()..start();
    final cache = revisionCache;
    final accountId = readAccountId?.call();
    final generation = cache?.sessionGeneration;
    MealScanSnapshot decode(Map<String, dynamic> json) {
      final scan = MealScanSnapshot.fromJson(json);
      if (json['kind'] != 'meal' ||
          scan.scanId != scanId ||
          scan.revision != revision ||
          scan.result == null) {
        throw const ValidationException(message: 'Revisi pemindaian tidak sesuai.');
      }
      return scan;
    }

    try {
      if (cache != null && accountId != null) {
        final cached = await cache.read(accountId, scanId, revision);
        if (cached != null &&
            readAccountId?.call() == accountId &&
            generation == cache.sessionGeneration) {
          try {
            final scan = decode(cached);
            debugPrint(
              '[scan.history] event=loaded source=local revision=$revision '
              'durationMs=${clock.elapsedMilliseconds}',
            );
            return Success(scan);
          } on Object {
            debugPrint('[scan.history.cache] event=invalid_revision');
          }
        }
      }
      final json = await apiClient.getJson(
        ApiEndpoints.scanById(scanId),
        queryParameters: {'revision': '$revision'},
      );
      final scan = decode(json);
      if (cache != null &&
          accountId != null &&
          generation != null &&
          readAccountId?.call() == accountId) {
        unawaited(cache.write(accountId, scanId, revision, json, generation: generation));
      }
      debugPrint(
        '[scan.history] event=loaded source=api revision=$revision durationMs=${clock.elapsedMilliseconds}',
      );
      return Success(scan);
    } on AppException catch (error) {
      final requestId = error is ApiException ? error.requestId : null;
      debugPrint(
        '[scan.history] event=failed kind=${error.runtimeType} '
        'requestId=$requestId durationMs=${clock.elapsedMilliseconds}',
      );
      return Failure(error);
    } catch (error) {
      debugPrint(
        '[scan.history] event=invalid_response kind=${error.runtimeType} '
        'durationMs=${clock.elapsedMilliseconds}',
      );
      return Failure(UnexpectedException(cause: error));
    }
  }

  @override
  Future<Result<LabelPhotoAnalysis>> analyzeLabelPhoto(String mediaId) async {
    try {
      final json = await apiClient.postJson(
        ApiEndpoints.scanLabelAnalysis,
        body: {'mediaId': mediaId},
      );
      return Success(LabelPhotoAnalysis.fromJson(json));
    } on AppException catch (error) {
      return Failure(error);
    } catch (error) {
      return Failure(UnexpectedException(cause: error));
    }
  }

  @override
  Future<Result<List<CatalogFoodItem>>> searchCatalogFoods({
    String? query,
    String? preparation,
    int limit = 20,
  }) async {
    try {
      final params = <String, String>{
        'limit': limit.clamp(1, 50).toString(),
        if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
        'preparation': ?preparation,
      };
      final json = await apiClient.getJson(ApiEndpoints.catalogFoods, queryParameters: params);
      final rawItems = json['items'] as List<dynamic>? ?? const <dynamic>[];
      return Success<List<CatalogFoodItem>>(
        rawItems
            .map((item) => CatalogFoodItem.fromJson(item as Map<String, dynamic>))
            .toList(growable: false),
      );
    } on AppException catch (error) {
      return Failure<List<CatalogFoodItem>>(error);
    } catch (error) {
      return Failure<List<CatalogFoodItem>>(UnexpectedException(cause: error));
    }
  }

  @override
  Future<Result<UploadedMediaResult>> uploadScanDraftMedia({
    required Uint8List bytes,
    required String contentType,
  }) async {
    try {
      final json = await apiClient.uploadBinary(
        ApiEndpoints.mediaUploads,
        bytes: bytes,
        contentType: contentType,
        queryParameters: const <String, String>{'purpose': 'scan_draft'},
      );
      return Success<UploadedMediaResult>(UploadedMediaResult.fromJson(json));
    } on AppException catch (error) {
      return Failure<UploadedMediaResult>(error);
    } catch (error) {
      return Failure<UploadedMediaResult>(UnexpectedException(cause: error));
    }
  }

  @override
  Future<Result<UploadedMediaResult>> uploadJournalPhoto({
    required String entryId,
    required Uint8List bytes,
    required String contentType,
  }) async {
    try {
      final json = await apiClient.uploadBinary(
        ApiEndpoints.mediaUploads,
        bytes: bytes,
        contentType: contentType,
        queryParameters: <String, String>{
          'purpose': 'journal_photo',
          'entryId': entryId,
        },
      );
      return Success<UploadedMediaResult>(UploadedMediaResult.fromJson(json));
    } on AppException catch (error) {
      return Failure<UploadedMediaResult>(error);
    } catch (error) {
      return Failure<UploadedMediaResult>(UnexpectedException(cause: error));
    }
  }

  @override
  Future<Result<MealScanSnapshot>> createMealScan({
    required ScanPortionSize portionSize,
    required ScanCookingMethod cookingMethod,
    double? portionGrams,
    String? description,
    String? mediaId,
  }) async {
    try {
      final mealBody = <String, dynamic>{
        'portionSize': portionSize.apiValue,
        if (portionSize == ScanPortionSize.grams && portionGrams != null)
          'portionGrams': portionGrams.clamp(1, 5000),
        'cookingMethod': cookingMethod.apiValue,
        if (description != null && description.trim().isNotEmpty) 'description': description.trim(),
        'mediaId': ?mediaId,
      };
      final json = await apiClient.postJson(
        ApiEndpoints.scans,
        body: <String, dynamic>{'kind': 'meal', 'meal': mealBody},
      );
      return Success<MealScanSnapshot>(MealScanSnapshot.fromJson(json));
    } on AppException catch (error) {
      return Failure<MealScanSnapshot>(error);
    } catch (error) {
      return Failure<MealScanSnapshot>(UnexpectedException(cause: error));
    }
  }

  @override
  Future<Result<MealScanSnapshot>> confirmMealScan({
    required String scanId,
    required int expectedRevision,
    required String title,
    required ScanPortionSize portionSize,
    required ScanCookingMethod cookingMethod,
    required List<MealComponentInput> components,
    double? portionGrams,
    String? description,
  }) async {
    try {
      final mealBody = <String, dynamic>{
        'title': title.trim(),
        'portionSize': portionSize.apiValue,
        if (portionSize == ScanPortionSize.grams && portionGrams != null)
          'portionGrams': portionGrams.clamp(1, 5000),
        'cookingMethod': cookingMethod.apiValue,
        if (description != null && description.trim().isNotEmpty) 'description': description.trim(),
        'components': components.map((item) => item.toJson()).toList(growable: false),
      };
      final json = await apiClient.postJson(
        ApiEndpoints.scanConfirmations(scanId),
        body: <String, dynamic>{
          'expectedRevision': expectedRevision,
          'kind': 'meal',
          'meal': mealBody,
        },
      );
      return Success<MealScanSnapshot>(MealScanSnapshot.fromJson(json));
    } on AppException catch (error) {
      return Failure<MealScanSnapshot>(error);
    } catch (error) {
      return Failure<MealScanSnapshot>(UnexpectedException(cause: error));
    }
  }

  @override
  Future<Result<LabelScanSnapshot>> createLabelScan(LabelScanInput label) async {
    try {
      final json = await apiClient.postJson(
        ApiEndpoints.scans,
        body: <String, dynamic>{'kind': 'label', 'label': label.toJson()},
      );
      return Success<LabelScanSnapshot>(LabelScanSnapshot.fromJson(json));
    } on AppException catch (error) {
      return Failure<LabelScanSnapshot>(error);
    } catch (error) {
      return Failure<LabelScanSnapshot>(UnexpectedException(cause: error));
    }
  }

  @override
  Future<Result<LabelScanSnapshot>> confirmLabelScan({
    required String scanId,
    required int expectedRevision,
    required LabelScanInput label,
  }) async {
    try {
      final json = await apiClient.postJson(
        ApiEndpoints.scanConfirmations(scanId),
        body: <String, dynamic>{
          'expectedRevision': expectedRevision,
          'kind': 'label',
          'label': label.toJson(),
        },
      );
      return Success<LabelScanSnapshot>(LabelScanSnapshot.fromJson(json));
    } on AppException catch (error) {
      return Failure<LabelScanSnapshot>(error);
    } catch (error) {
      return Failure<LabelScanSnapshot>(UnexpectedException(cause: error));
    }
  }

  @override
  Future<Result<JournalEntry>> saveToJournal({
    required String scanId,
    required int scanRevision,
    required JournalMealType mealType,
    DateTime? consumedAt,
    ScanCapturedPhoto? photo,
  }) async {
    final key = (readAccountId?.call(), scanId);
    final body = _pendingJournalSaves.putIfAbsent(key, () {
      final now = DateTime.now().toUtc();
      return <String, dynamic>{
        'saveId': uuid.v4(),
        'scanId': scanId,
        'scanRevision': scanRevision,
        'mealType': mealType.apiValue,
        'consumedAt': (consumedAt ?? now).toUtc().toIso8601String(),
        'savedAt': now.toIso8601String(),
      };
    });
    try {
      final json = await apiClient.postJson(
        ApiEndpoints.journalEntries,
        body: body,
      );
      final saved = JournalEntry.fromApiJson(json);
      _pendingJournalSaves.remove(key);
      if (photo != null) {
        // Best-effort unggah foto jurnal privat (data gizi tetap tersimpan meski unggah foto gagal).
        await uploadJournalPhoto(
          entryId: saved.id,
          bytes: photo.bytes,
          contentType: photo.contentType,
        );
      }
      return Success<JournalEntry>(saved);
    } on AppException catch (error) {
      if (error is ApiException && {400, 404}.contains(error.statusCode)) {
        _pendingJournalSaves.remove(key);
      }
      return Failure<JournalEntry>(error);
    } catch (error) {
      return Failure<JournalEntry>(UnexpectedException(cause: error));
    }
  }
}
