import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/error/app_exception.dart';
import '../../../../core/error/result.dart';
import '../../../../core/network/network_providers.dart';
import '../../../history/domain/entities/journal_entry.dart';
import '../../../history/presentation/providers/history_providers.dart';
import '../../../home/presentation/providers/home_providers.dart';
import '../../data/on_device_scan_analyzer.dart';
import '../../data/remote_scan_repository.dart';
import '../../domain/entities/scan_models.dart';
import '../../domain/repositories/scan_repository.dart';

/// Provider penganalisis on-device (ML Kit food gate & OCR Latin label gizi).
final Provider<OnDeviceScanAnalyzer> onDeviceScanAnalyzerProvider = Provider<OnDeviceScanAnalyzer>(
  (ref) => const MlKitOnDeviceScanAnalyzer(),
);

/// Pemilih foto sistem yang dipakai dari Scan dan ruang Asisten.
final scanImagePickerProvider = Provider<ImagePicker>((ref) => ImagePicker());

/// Provider [ScanRepository] aktif yang terhubung ke `/v1/scans*`, `/v1/catalog/foods`,
/// `/v1/media/uploads`, dan `/v1/journal-entries`.
final Provider<ScanRepository> scanRepositoryProvider = Provider<ScanRepository>(
  (ref) => RemoteScanRepository(
    apiClient: ref.watch(apiClientProvider),
    uuid: ref.watch(uuidProvider),
  ),
);

/// Snapshot historis dibaca dari revisi tersimpan, tanpa mengganti draf pindai aktif.
final journalMealRevisionProvider = FutureProvider.autoDispose
    .family<MealScanSnapshot, ({String scanId, int revision})>((ref, key) async {
      ref.watch(authSessionProvider.select((session) => session?.accountId));
      final result = await ref
          .watch(scanRepositoryProvider)
          .getMealRevision(
            scanId: key.scanId,
            revision: key.revision,
          );
      return switch (result) {
        Success<MealScanSnapshot>(:final value) => value,
        Failure<MealScanSnapshot>(:final exception) => throw exception,
      };
    });

/// State alur pemindaian aktif lintas layar `12 -> 13 -> 14` dan `12 -> 15`.
final class ScanWorkflowState {
  /// Membuat [ScanWorkflowState].
  const ScanWorkflowState({
    this.capturedPhoto,
    this.activeMealScan,
    this.activeLabelScan,
    this.prefilledLabelFromOcr,
    this.detectedFoodLabels = const <String>[],
    this.isBusy = false,
  });

  /// Foto lokal yang baru diambil dari kamera/galeri.
  final ScanCapturedPhoto? capturedPhoto;

  /// Snapshot pemindaian hidangan aktif.
  final MealScanSnapshot? activeMealScan;

  /// Snapshot pemindaian label gizi aktif.
  final LabelScanSnapshot? activeLabelScan;

  /// Hasil pra-isi OCR Latin lokal untuk layar label gizi (`15`).
  final ParsedNutritionLabel? prefilledLabelFromOcr;

  /// Label makanan yang terdeteksi ML Kit di perangkat.
  final List<String> detectedFoodLabels;

  /// Menandakan operasi jaringan pemindaian sedang berlangsung.
  final bool isBusy;

  /// Menghasilkan salinan [ScanWorkflowState].
  ScanWorkflowState copyWith({
    ScanCapturedPhoto? capturedPhoto,
    bool clearPhoto = false,
    MealScanSnapshot? activeMealScan,
    bool clearMealScan = false,
    LabelScanSnapshot? activeLabelScan,
    bool clearLabelScan = false,
    ParsedNutritionLabel? prefilledLabelFromOcr,
    bool clearOcrLabel = false,
    List<String>? detectedFoodLabels,
    bool? isBusy,
  }) {
    return ScanWorkflowState(
      capturedPhoto: clearPhoto ? null : (capturedPhoto ?? this.capturedPhoto),
      activeMealScan: clearMealScan ? null : (activeMealScan ?? this.activeMealScan),
      activeLabelScan: clearLabelScan ? null : (activeLabelScan ?? this.activeLabelScan),
      prefilledLabelFromOcr: clearOcrLabel
          ? null
          : (prefilledLabelFromOcr ?? this.prefilledLabelFromOcr),
      detectedFoodLabels: detectedFoodLabels ?? this.detectedFoodLabels,
      isBusy: isBusy ?? this.isBusy,
    );
  }
}

/// Pengelola alur kerja pemindaian hidangan & label kemasan.
final class ScanWorkflowNotifier extends Notifier<ScanWorkflowState> {
  @override
  ScanWorkflowState build() {
    ref.watch(authSessionProvider.select((session) => session?.accountId));
    return const ScanWorkflowState();
  }

  /// Menyimpan foto tangkapan baru ke alur aktif.
  void setCapturedPhoto(
    ScanCapturedPhoto photo, {
    List<String> detectedFoodLabels = const <String>[],
    ParsedNutritionLabel? prefilledLabelFromOcr,
  }) {
    state = state.copyWith(
      capturedPhoto: photo,
      detectedFoodLabels: detectedFoodLabels,
      prefilledLabelFromOcr: prefilledLabelFromOcr,
      clearOcrLabel: prefilledLabelFromOcr == null,
      clearMealScan: true,
      clearLabelScan: true,
    );
  }

  /// Mengatur ulang seluruh state alur pemindaian.
  void reset() {
    state = const ScanWorkflowState();
  }

  /// Menjalankan unggah draf foto (bila ada) → `POST /v1/scans` (`meal`) →
  /// konfirmasi kandidat awal `POST /v1/scans/:id/confirmations`.
  Future<Result<MealScanSnapshot>> analyzeAndConfirmMeal({
    required ScanPortionSize portionSize,
    required ScanCookingMethod cookingMethod,
    double? portionGrams,
    String? description,
  }) async {
    state = state.copyWith(isBusy: true);
    final repo = ref.read(scanRepositoryProvider);
    String? mediaId;
    final started = Stopwatch()..start();

    Result<MealScanSnapshot> failed(String stage, AppException error) {
      final requestId = error is ApiException ? error.requestId : null;
      debugPrint(
        '[scan.meal] event=failed stage=$stage type=${error.runtimeType} '
        'requestId=$requestId durationMs=${started.elapsedMilliseconds}',
      );
      state = state.copyWith(isBusy: false);
      return Failure(error);
    }

    final photo = state.capturedPhoto;
    if (photo != null) {
      final upload = await repo.uploadScanDraftMedia(
        bytes: photo.bytes,
        contentType: photo.contentType,
      );
      if (upload case Failure<UploadedMediaResult>(:final exception)) {
        return failed('upload', exception);
      }
      mediaId = upload.valueOrNull?.mediaId;
    }

    final draftResult = await repo.createMealScan(
      portionSize: portionSize,
      cookingMethod: cookingMethod,
      portionGrams: portionGrams,
      description: description,
      mediaId: mediaId,
    );
    if (draftResult case Failure<MealScanSnapshot>(:final exception)) {
      return failed('proposal', exception);
    }

    final draft = draftResult.valueOrNull!;
    if (draft.candidates.isEmpty) {
      return failed(
        'proposal',
        const ValidationException(
          code: 'meal_candidates_empty',
          message: 'Makanannya belum dikenali. Tambahkan nama lauk atau pilih dari katalog, lalu coba lagi.',
        ),
      );
    }
    final components = draft.candidates
        .map((item) => item.toComponentInput())
        .toList(growable: false);
    final title = draft.candidates.map((item) => item.name).take(2).join(' & ');
    debugPrint(
      '[scan.meal] event=proposed candidates=${components.length} hasPhoto=${photo != null} '
      'durationMs=${started.elapsedMilliseconds}',
    );

    final confirmed = await repo.confirmMealScan(
      scanId: draft.scanId,
      expectedRevision: draft.revision,
      title: title,
      portionSize: portionSize,
      cookingMethod: cookingMethod,
      portionGrams: portionGrams,
      description: description,
      components: components,
    );

    if (confirmed case Success<MealScanSnapshot>(:final value)) {
      state = state.copyWith(activeMealScan: value, isBusy: false);
      debugPrint(
        '[scan.meal] event=confirmed completeness=${value.result?.completeness} '
        'revision=${value.revision} durationMs=${started.elapsedMilliseconds}',
      );
    } else {
      state = state.copyWith(activeMealScan: draft, isBusy: false);
      return failed('calculation', confirmed.errorOrNull!);
    }
    return confirmed;
  }

  /// Menghitung ulang porsi/cara olah secara deterministik di server tanpa panggil vision ulang.
  Future<Result<MealScanSnapshot>> updateMealPortion({
    required ScanPortionSize portionSize,
    required ScanCookingMethod cookingMethod,
    double? portionGrams,
  }) async {
    final active = state.activeMealScan;
    if (active == null) {
      return const Failure<MealScanSnapshot>(
        ValidationException(message: 'Belum ada hasil pemindaian aktif.', code: 'no_active_scan'),
      );
    }
    state = state.copyWith(isBusy: true);
    final result = await ref
        .read(scanRepositoryProvider)
        .confirmMealScan(
          scanId: active.scanId,
          expectedRevision: active.revision,
          title: active.title,
          portionSize: portionSize,
          cookingMethod: cookingMethod,
          portionGrams: portionGrams,
          description: active.description,
          components: active.components.isNotEmpty
              ? active.components
              : active.candidates.map((item) => item.toComponentInput()).toList(growable: false),
        );
    if (result case Success<MealScanSnapshot>(:final value)) {
      state = state.copyWith(activeMealScan: value, isBusy: false);
    } else {
      state = state.copyWith(isBusy: false);
    }
    return result;
  }

  /// Membuat draf & mengonfirmasi label gizi kemasan di backend.
  Future<Result<LabelScanSnapshot>> submitAndConfirmLabel(LabelScanInput label) async {
    state = state.copyWith(isBusy: true);
    final repo = ref.read(scanRepositoryProvider);
    final active = state.activeLabelScan;

    Result<LabelScanSnapshot> result;
    if (active == null) {
      final draft = await repo.createLabelScan(label);
      if (draft case Failure<LabelScanSnapshot>(:final exception)) {
        state = state.copyWith(isBusy: false);
        return Failure<LabelScanSnapshot>(exception);
      }
      final created = draft.valueOrNull!;
      result = await repo.confirmLabelScan(
        scanId: created.scanId,
        expectedRevision: created.revision,
        label: label,
      );
    } else {
      result = await repo.confirmLabelScan(
        scanId: active.scanId,
        expectedRevision: active.revision,
        label: label,
      );
    }

    if (result case Success<LabelScanSnapshot>(:final value)) {
      state = state.copyWith(activeLabelScan: value, isBusy: false);
    } else {
      state = state.copyWith(isBusy: false);
    }
    return result;
  }

  /// Menyimpan pemindaian hidangan aktif ke jurnal dan menyegarkan Beranda & Riwayat.
  Future<Result<JournalEntry>> saveActiveMealToJournal({
    required JournalMealType mealType,
  }) async {
    final active = state.activeMealScan;
    if (active == null) {
      return const Failure<JournalEntry>(
        ValidationException(message: 'Belum ada hasil pemindaian aktif.', code: 'no_active_scan'),
      );
    }
    state = state.copyWith(isBusy: true);
    final result = await ref
        .read(scanRepositoryProvider)
        .saveToJournal(
          scanId: active.scanId,
          scanRevision: active.revision,
          mealType: mealType,
          photo: state.capturedPhoto,
        );
    state = state.copyWith(isBusy: false);
    if (result is Success<JournalEntry>) {
      ref
        ..invalidate(homeDashboardProvider)
        ..invalidate(historyControllerProvider);
    }
    return result;
  }

  /// Menyimpan pemindaian label aktif ke jurnal (selalu mengonfirmasi revisi terbaru dulu)
  /// dan menyegarkan Beranda & Riwayat.
  Future<Result<JournalEntry>> saveActiveLabelToJournal({
    required LabelScanInput label,
    required JournalMealType mealType,
  }) async {
    final confirmed = await submitAndConfirmLabel(label);
    if (confirmed case Failure<LabelScanSnapshot>(:final exception)) {
      return Failure<JournalEntry>(exception);
    }
    final active = confirmed.valueOrNull;
    if (active == null) {
      return const Failure<JournalEntry>(
        ValidationException(message: 'Label belum terkonfirmasi.', code: 'label_unconfirmed'),
      );
    }
    state = state.copyWith(isBusy: true);
    final result = await ref
        .read(scanRepositoryProvider)
        .saveToJournal(
          scanId: active.scanId,
          scanRevision: active.revision,
          mealType: mealType,
          photo: state.capturedPhoto,
        );
    state = state.copyWith(isBusy: false);
    if (result is Success<JournalEntry>) {
      ref
        ..invalidate(homeDashboardProvider)
        ..invalidate(historyControllerProvider);
    }
    return result;
  }
}

/// Provider state alur pemindaian aktif.
final NotifierProvider<ScanWorkflowNotifier, ScanWorkflowState> scanWorkflowProvider =
    NotifierProvider<ScanWorkflowNotifier, ScanWorkflowState>(ScanWorkflowNotifier.new);
