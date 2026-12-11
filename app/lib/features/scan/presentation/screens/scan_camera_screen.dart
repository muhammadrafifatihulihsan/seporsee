import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../app/router/app_router.dart';
import '../../../../core/network/network_providers.dart';
import '../../../../core/permissions/app_permissions_service.dart';
import '../../../../core/permissions/app_permissions_sheet.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_gradients.dart';
import '../../../../core/widgets/flex_duo_icons.dart';
import '../../../../core/widgets/seporsee_bottom_nav_bar.dart';
import '../../../../core/widgets/seporsee_feedback.dart';
import '../../../../core/widgets/seporsee_icons.dart';
import '../../../../core/widgets/seporsee_top_app_bar.dart';
import '../../data/scan_image_preparation.dart';
import '../../domain/entities/scan_models.dart';
import '../providers/scan_providers.dart';
import '../widgets/scan_gate_dialog.dart';

enum _CameraViewState {
  /// Mode pratinjau/uji tanpa perangkat keras kamera (Web atau pengujian widget).
  fallbackPreview,

  /// Sedang memeriksa izin dan menginisialisasi kamera perangkat.
  initializing,

  /// Pratinjau kamera langsung di dalam aplikasi siap digunakan.
  ready,

  /// Izin kamera belum diberikan oleh pengguna.
  permissionRequired,

  /// Kamera tidak tersedia atau gagal dibuka.
  unavailable,
}

/// Layar kamera pindai makanan atau label gizi langsung di dalam aplikasi
/// (Desain 12: `12-scan-kamera`).
///
/// Menggunakan pratinjau kamera tertanam (`camera` / CameraX) sehingga pengguna
/// tidak pernah keluar ke aplikasi kamera eksternal. Deteksi jenis objek
/// (hidangan vs label Informasi Nilai Gizi) berjalan sepenuhnya otomatis
/// melalui ML Kit Object Detection dan ML Kit Text Recognition OCR di perangkat.
class ScanCameraScreen extends StatefulWidget {
  /// Membuat [ScanCameraScreen].
  const ScanCameraScreen({
    super.key,
    this.openGallery = false,
    this.labelOnly = false,
    this.returnAttachment = false,
  });

  /// Membuka pemilih foto sebelum meminta izin kamera.
  final bool openGallery;

  /// Hanya menerima foto produk dengan tabel gizi atau komposisi yang terbaca.
  final bool labelOnly;

  /// Mengembalikan foto terverifikasi ke pemanggil Asisten.
  final bool returnAttachment;

  @override
  State<ScanCameraScreen> createState() => _ScanCameraScreenState();
}

class _ScanCameraScreenState extends State<ScanCameraScreen> with WidgetsBindingObserver {
  final ImagePicker _imagePicker = ImagePicker();

  CameraController? _cameraController;
  List<CameraDescription> _cameras = const <CameraDescription>[];
  int _cameraIndex = 0;

  _CameraViewState _cameraState = _CameraViewState.fallbackPreview;
  String? _cameraErrorText;
  bool _flashEnabled = false;
  bool _isBusy = false;
  String? _busyMessage;
  bool _didStartInit = false;
  bool _checkingCameraAccess = false;
  bool _foreground = true;
  int _cameraRequest = 0;
  Future<void> _cameraTask = Future<void>.value();

  bool get _isMobilePlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  ProviderContainer? _tryContainer() {
    try {
      return ProviderScope.containerOf(context, listen: false);
    } catch (_) {
      return null;
    }
  }

  bool _hasLiveSession() {
    final container = _tryContainer();
    return container != null && container.read(authSessionProvider) != null;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didStartInit) {
      _didStartInit = true;
      if (widget.openGallery) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) unawaited(_pickFromGallery(popOnCancel: true));
        });
      } else if (_isMobilePlatform && _hasLiveSession()) {
        unawaited(_initializeEmbeddedCamera());
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_suspendCamera());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (!_isMobilePlatform || !_hasLiveSession()) return;
    if (state == AppLifecycleState.inactive || state == AppLifecycleState.paused) {
      unawaited(_suspendCamera());
    } else if (state == AppLifecycleState.resumed &&
        mounted &&
        !_isBusy &&
        ModalRoute.of(context)?.isCurrent == true) {
      unawaited(_initializeEmbeddedCamera(requestIfNeeded: false));
    }
  }

  Future<void> _suspendCamera() {
    _cameraRequest++;
    return _cameraTask = _cameraTask.then((_) => _releaseCameraController());
  }

  Future<void> _releaseCameraController() async {
    final controller = _cameraController;
    _cameraController = null;
    if (controller != null) {
      try {
        await controller.dispose();
      } catch (_) {
        // Abaikan galat saat menutup sesi kamera.
      }
    }
  }

  Future<void> _initializeEmbeddedCamera({bool requestIfNeeded = true}) async {
    if (!mounted || !_isMobilePlatform || !_foreground || _checkingCameraAccess) return;
    final container = _tryContainer();
    if (container == null) return;
    final permService = container.read(appPermissionsServiceProvider);
    _checkingCameraAccess = true;

    setState(() {
      _cameraState = _CameraViewState.initializing;
      _cameraErrorText = null;
    });

    try {
      var hasCamera = await permService.hasCameraAccess();
      if (!hasCamera && requestIfNeeded) {
        hasCamera = await permService.request(SeporseePermissionKind.camera);
      }
      if (!mounted) return;
      if (!hasCamera) {
        setState(() {
          _cameraState = _CameraViewState.permissionRequired;
          _cameraErrorText = 'Izin kamera diperlukan agar Anda bisa memotret langsung di aplikasi.';
        });
        return;
      }

      if (_cameras.isEmpty) {
        _cameras = await availableCameras();
        if (_cameras.isNotEmpty) {
          final backIndex = _cameras.indexWhere(
            (camera) => camera.lensDirection == CameraLensDirection.back,
          );
          _cameraIndex = backIndex >= 0 ? backIndex : 0;
        }
      }

      if (!mounted) return;
      if (_cameras.isEmpty) {
        setState(() {
          _cameraState = _CameraViewState.unavailable;
          _cameraErrorText = 'Kamera tidak ditemukan pada perangkat ini. Gunakan tombol Galeri.';
        });
        return;
      }

      await _startControllerForIndex(_cameraIndex);
    } on CameraException catch (error) {
      debugPrint('CameraException during init: ${error.code} - ${error.description}');
      if (!mounted) return;
      setState(() {
        _cameraState = _CameraViewState.unavailable;
        _cameraErrorText =
            error.description ?? 'Kamera sedang digunakan aplikasi lain atau tidak dapat dibuka.';
      });
    } catch (error) {
      debugPrint('Unexpected camera init error: $error');
      if (!mounted) return;
      setState(() {
        _cameraState = _CameraViewState.unavailable;
        _cameraErrorText = 'Kamera gagal diinisialisasi. Coba muat ulang atau pilih dari Galeri.';
      });
    } finally {
      _checkingCameraAccess = false;
    }
  }

  Future<void> _startControllerForIndex(int index) {
    final request = ++_cameraRequest;
    final opening = _cameraTask.then((_) => _openCamera(index, request));
    _cameraTask = opening.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return opening;
  }

  Future<void> _openCamera(int index, int request) async {
    bool canOpen() => mounted && _foreground && request == _cameraRequest;
    if (!canOpen()) return;
    await _releaseCameraController();
    if (!canOpen()) return;
    final selected = _cameras[index % _cameras.length];
    final controller = CameraController(
      selected,
      ResolutionPreset.high,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );
    try {
      await controller.initialize();
    } catch (_) {
      await controller.dispose();
      rethrow;
    }
    if (!canOpen()) {
      await controller.dispose();
      return;
    }
    try {
      await controller.setFlashMode(_flashEnabled ? FlashMode.torch : FlashMode.off);
    } catch (_) {
      // Kamera depan atau perangkat tertentu tidak memiliki lampu kilat.
    }
    if (!canOpen()) {
      await controller.dispose();
      return;
    }
    setState(() {
      _cameraController = controller;
      _cameraState = _CameraViewState.ready;
      _cameraErrorText = null;
    });
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2 || _isBusy || _cameraState != _CameraViewState.ready) return;
    setState(() {
      _cameraIndex = (_cameraIndex + 1) % _cameras.length;
      _flashEnabled = false;
      _cameraState = _CameraViewState.initializing;
    });
    try {
      await _startControllerForIndex(_cameraIndex);
    } catch (error) {
      debugPrint('Switch camera error: $error');
      if (!mounted) return;
      setState(() {
        _cameraState = _CameraViewState.unavailable;
        _cameraErrorText = 'Gagal mengganti kamera.';
      });
    }
  }

  Future<void> _captureFromEmbeddedCamera() async {
    final container = _tryContainer();
    if (container == null || container.read(authSessionProvider) == null) {
      _showFeedback('Masuk untuk memindai foto.');
      return;
    }

    if (_isBusy) return;

    if (_cameraState == _CameraViewState.permissionRequired) {
      await _requestCameraPermission();
      return;
    }

    final controller = _cameraController;
    if (_cameraState == _CameraViewState.initializing) return;
    if (controller == null || !controller.value.isInitialized) {
      await _initializeEmbeddedCamera();
      return;
    }

    if (controller.value.isTakingPicture) return;
    setState(() {
      _isBusy = true;
      _busyMessage = 'Mengambil foto...';
    });

    try {
      final file = await controller.takePicture();
      if (!mounted) return;
      await _analyzeAndRoutePhoto(container, file);
    } on FormatException {
      await _showInvalidPhoto();
    } on CameraException {
      if (mounted) _showFeedback('Gagal memotret. Coba lagi atau pilih foto dari galeri.');
    } catch (_) {
      await _showInvalidPhoto();
    } finally {
      if (mounted) _finishPhotoAction();
    }
  }

  Future<void> _pickFromGallery({bool popOnCancel = false}) async {
    final container = _tryContainer();
    if (container == null || container.read(authSessionProvider) == null) {
      _showFeedback('Masuk untuk memindai foto.');
      return;
    }
    if (_isBusy) return;
    setState(() {
      _isBusy = true;
      _busyMessage = 'Membuka galeri...';
    });

    try {
      final picked = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        requestFullMetadata: false,
      );
      if (!mounted) return;
      if (picked == null) {
        if (popOnCancel && context.canPop()) context.pop();
        return;
      }
      await _analyzeAndRoutePhoto(container, picked);
    } on FormatException {
      await _showInvalidPhoto();
    } on PlatformException catch (error) {
      if (!mounted) return;
      _clearBusy();
      if (error.code.toLowerCase().contains('denied') ||
          error.code.toLowerCase().contains('permission')) {
        await showAppPermissionsSheet(
          context: context,
          service: container.read(appPermissionsServiceProvider),
        );
      } else {
        _showFeedback('Galeri tidak bisa dibuka. Coba lagi.');
      }
    } catch (_) {
      await _showInvalidPhoto();
    } finally {
      if (mounted) _finishPhotoAction();
    }
  }

  void _clearBusy() => setState(() {
    _isBusy = false;
    _busyMessage = null;
  });

  void _finishPhotoAction() {
    _clearBusy();
    if (!widget.openGallery &&
        _cameraController == null &&
        ModalRoute.of(context)?.isCurrent == true) {
      unawaited(_initializeEmbeddedCamera(requestIfNeeded: false));
    }
  }

  Future<void> _showInvalidPhoto() async {
    if (!mounted) return;
    _clearBusy();
    await showScanGateRejectionDialog(
      context,
      kind: ScanGateRejectionKind.notFood,
      customMessage: 'Foto tidak bisa diproses. Coba ambil ulang atau pilih foto yang lebih kecil.',
    );
  }

  Future<void> _analyzeAndRoutePhoto(ProviderContainer container, XFile file) async {
    setState(() => _busyMessage = 'Memeriksa foto...');

    final originalSize = await file.length();
    if (originalSize <= 0 || originalSize > 20 * 1024 * 1024) {
      throw const FormatException('Ukuran foto tidak didukung.');
    }
    final analyzer = container.read(onDeviceScanAnalyzerProvider);
    final foodFuture = analyzer.checkFoodEligibility(imagePath: file.path);
    final labelFuture = analyzer.checkNutritionLabelEligibility(imagePath: file.path);
    final (foodGate, labelGate) = await (foodFuture, labelFuture).wait;
    if (!mounted) return;

    final isLabel = !labelGate.skipped && (labelGate.parsedLabel?.hasReliableEvidence ?? false);
    final isProduct = isLabel || (!labelGate.skipped && labelGate.hasIngredients);
    final isMeal = !foodGate.skipped && foodGate.isFood;
    if (!isProduct && (widget.labelOnly || !isMeal)) {
      _clearBusy();
      await showScanGateRejectionDialog(
        context,
        kind: widget.labelOnly
            ? ScanGateRejectionKind.notNutritionLabel
            : ScanGateRejectionKind.notFood,
        customMessage: widget.labelOnly
            ? 'Potret ulang tabel Informasi Nilai Gizi atau daftar komposisi kemasan.'
            : 'Foto makanan atau kemasan belum terbaca. Potret hidangan atau tulisan komposisi dengan jelas.',
      );
      return;
    }

    final bytes = await prepareScanImage(await file.readAsBytes());
    if (!mounted) return;
    await _suspendCamera();
    if (!mounted) return;
    final photo = ScanCapturedPhoto(bytes: bytes, contentType: 'image/jpeg', fileName: 'scan.jpg');
    final attachment = (photo: photo, kind: isProduct ? ScanPhotoKind.product : ScanPhotoKind.meal);
    if (widget.returnAttachment) {
      if (context.canPop()) context.pop<ScanComparisonPhoto>(attachment);
    } else if (isProduct && !isLabel) {
      await context.push(AppRoutes.assistant, extra: attachment);
    } else {
      container
          .read(scanWorkflowProvider.notifier)
          .setCapturedPhoto(
            photo,
            detectedFoodLabels: foodGate.detectedLabels,
            prefilledLabelFromOcr: labelGate.parsedLabel,
          );
      await context.push(isLabel ? AppRoutes.scanLabel : AppRoutes.scanConfirm);
    }
  }

  Future<void> _requestCameraPermission() async {
    final container = _tryContainer();
    if (container == null) return;
    final permService = container.read(appPermissionsServiceProvider);
    final permanentlyDenied = await permService.isCameraPermanentlyDenied();
    if (!mounted) return;
    if (permanentlyDenied) {
      await showAppPermissionsSheet(context: context, service: permService);
      return;
    }
    await _initializeEmbeddedCamera(requestIfNeeded: true);
  }

  void _showFeedback(String message) {
    showSeporseeToast(context, message);
  }

  Future<void> _toggleFlash() async {
    final next = !_flashEnabled;
    final controller = _cameraController;
    if (controller != null && controller.value.isInitialized) {
      try {
        await controller.setFlashMode(next ? FlashMode.torch : FlashMode.off);
      } catch (_) {
        if (mounted) _showFeedback('Lampu kilat tidak didukung kamera ini');
        return;
      }
    }
    if (!mounted) return;
    setState(() => _flashEnabled = next);
    _showFeedback(
      _flashEnabled ? 'Lampu kilat aktif' : 'Lampu kilat nonaktif',
    );
  }

  Future<void> _handleTapToFocus(TapUpDetails details, BoxConstraints constraints) async {
    final controller = _cameraController;
    if (controller == null || !controller.value.isInitialized) return;
    final dx = (details.localPosition.dx / constraints.maxWidth).clamp(0.0, 1.0);
    final dy = (details.localPosition.dy / constraints.maxHeight).clamp(0.0, 1.0);
    try {
      await controller.setFocusPoint(Offset(dx, dy));
      await controller.setExposurePoint(Offset(dx, dy));
    } catch (_) {
      // Abaikan bila perangkat tidak mendukung fokus titik manual.
    }
  }

  void _handleNavTab(SeporseeNavTab tab) {
    switch (tab) {
      case SeporseeNavTab.home:
        context.go(AppRoutes.home);
      case SeporseeNavTab.assistant:
        context.go(AppRoutes.assistant);
      case SeporseeNavTab.scan:
        break;
      case SeporseeNavTab.history:
        context.go(AppRoutes.history);
      case SeporseeNavTab.profile:
        context.go(AppRoutes.profile);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: const SeporseeTopAppBar(),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: Column(
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      _CircleTopButton(
                        iconWidget: const FlexDuoIcon(
                          kind: FlexDuoIconKind.chevronLeft,
                          size: 22,
                          strokeColor: AppColors.textInk,
                        ),
                        tooltip: 'Kembali',
                        onTap: () {
                          if (context.canPop()) {
                            context.pop();
                          } else {
                            context.go(AppRoutes.home);
                          }
                        },
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Container(
                          height: 44,
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: AppColors.borderSubtle),
                          ),
                          child: Text(
                            widget.labelOnly
                                ? 'Foto tabel Informasi Nilai Gizi'
                                : 'Foto makanan atau label gizi',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              fontSize: 14,
                              color: AppColors.textInk,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      _CircleTopButton(
                        iconWidget: SeporseeIcons.flash(
                          size: 22,
                          strokeColor: _flashEnabled ? AppColors.warning : AppColors.actionGreen,
                        ),
                        tooltip: 'Lampu kilat',
                        onTap: () => unawaited(_toggleFlash()),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Expanded(
                    child: Center(
                      child: AspectRatio(
                        key: const Key('scan_camera_viewfinder'),
                        aspectRatio: 3 / 4,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(28),
                          child: Container(
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: const Color(0xFF141B17),
                              borderRadius: BorderRadius.circular(28),
                              border: Border.all(color: AppColors.borderSubtle),
                            ),
                            child: LayoutBuilder(
                              builder: (context, constraints) => GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTapUp: (details) =>
                                    unawaited(_handleTapToFocus(details, constraints)),
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: <Widget>[
                                    _buildViewfinderSurface(context),
                                    if (_cameraState == _CameraViewState.ready ||
                                        _cameraState ==
                                            _CameraViewState.fallbackPreview) ...<Widget>[
                                      Positioned.fill(
                                        child: Padding(
                                          padding: const EdgeInsets.all(18),
                                          child: CustomPaint(
                                            painter: _ViewfinderBracketsPainter(),
                                          ),
                                        ),
                                      ),
                                      Positioned(
                                        top: 16,
                                        left: 0,
                                        right: 0,
                                        child: Center(
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 14,
                                              vertical: 7,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppColors.textInk.withValues(alpha: 0.78),
                                              borderRadius: BorderRadius.circular(999),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: <Widget>[
                                                Container(
                                                  width: 8,
                                                  height: 8,
                                                  decoration: const BoxDecoration(
                                                    color: AppColors.lightMintCta,
                                                    shape: BoxShape.circle,
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                Text(
                                                  _cameraState == _CameraViewState.ready
                                                      ? 'Kamera siap · Deteksi otomatis'
                                                      : 'Pratinjau kamera',
                                                  style: Theme.of(context).textTheme.bodySmall
                                                      ?.copyWith(
                                                        color: Colors.white,
                                                        fontSize: 12.5,
                                                        fontWeight: FontWeight.w600,
                                                      ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                      Positioned(
                                        left: 14,
                                        right: 14,
                                        bottom: 14,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 11,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.surface.withValues(alpha: 0.92),
                                            borderRadius: BorderRadius.circular(18),
                                            border: Border.all(color: AppColors.borderSubtle),
                                          ),
                                          child: Row(
                                            children: <Widget>[
                                              Container(
                                                width: 10,
                                                height: 10,
                                                decoration: const BoxDecoration(
                                                  color: AppColors.freshMint,
                                                  shape: BoxShape.circle,
                                                ),
                                              ),
                                              const SizedBox(width: 11),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  mainAxisSize: MainAxisSize.min,
                                                  children: <Widget>[
                                                    Text(
                                                      'Deteksi otomatis aktif',
                                                      style: Theme.of(context).textTheme.labelLarge
                                                          ?.copyWith(
                                                            color: AppColors.textInk,
                                                            fontSize: 13.5,
                                                            fontWeight: FontWeight.w700,
                                                          ),
                                                    ),
                                                    const SizedBox(height: 1),
                                                    Text(
                                                      'Kenali hidangan atau baca label gizi kemasan',
                                                      style: Theme.of(context).textTheme.bodySmall
                                                          ?.copyWith(
                                                            color: AppColors.textMuted,
                                                            fontSize: 12,
                                                          ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                    if (_isBusy)
                                      ColoredBox(
                                        color: Colors.black.withValues(alpha: 0.58),
                                        child: Center(
                                          child: Container(
                                            margin: const EdgeInsets.symmetric(horizontal: 28),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 22,
                                              vertical: 18,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppColors.surface,
                                              borderRadius: BorderRadius.circular(22),
                                            ),
                                            child: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              children: <Widget>[
                                                const CircularProgressIndicator(
                                                  color: AppColors.primaryGreen,
                                                ),
                                                const SizedBox(height: 14),
                                                Text(
                                                  _busyMessage ?? 'Memproses foto...',
                                                  textAlign: TextAlign.center,
                                                  style: const TextStyle(
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.w700,
                                                    color: AppColors.textInk,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      _BottomControlCircle(
                        buttonKey: const Key('scan_camera_gallery_button'),
                        label: 'Galeri',
                        onTap: _isBusy ? null : () => unawaited(_pickFromGallery()),
                        icon: SeporseeIcons.gallery(
                          size: 24,
                          strokeColor: AppColors.actionGreen,
                        ),
                      ),
                      const SizedBox(width: 36),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          InkWell(
                            key: const Key('scan_camera_shutter_button'),
                            onTap: _isBusy ? null : () => unawaited(_captureFromEmbeddedCamera()),
                            customBorder: const CircleBorder(),
                            child: Container(
                              width: 72,
                              height: 72,
                              padding: const EdgeInsets.all(5),
                              decoration: BoxDecoration(
                                color: AppColors.softMint,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.borderStrong,
                                  width: 1.6,
                                ),
                              ),
                              child: Container(
                                decoration: const BoxDecoration(
                                  gradient: AppGradients.forestCta,
                                  shape: BoxShape.circle,
                                ),
                                child: Center(
                                  child: SeporseeIcons.camera(
                                    size: 29,
                                    strokeColor: Colors.white,
                                    fillColor: null,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Jepret',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontSize: 13,
                              color: AppColors.textInk,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 36),
                      _BottomControlCircle(
                        buttonKey: const Key('scan_camera_switch_button'),
                        label: 'Putar',
                        onTap: (_isBusy || _cameras.length < 2)
                            ? null
                            : () => unawaited(_switchCamera()),
                        icon: Icon(
                          Icons.cameraswitch_outlined,
                          size: 24,
                          color: _cameras.length >= 2 ? AppColors.actionGreen : AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: SeporseeBottomNavBar(
        activeTab: SeporseeNavTab.scan,
        onTabSelected: _handleNavTab,
      ),
    );
  }

  Widget _buildViewfinderSurface(BuildContext context) {
    switch (_cameraState) {
      case _CameraViewState.ready:
        final controller = _cameraController;
        if (controller == null || !controller.value.isInitialized) {
          return const Center(child: CircularProgressIndicator(color: AppColors.freshMint));
        }
        final previewSize = controller.value.previewSize;
        if (previewSize == null) {
          return CameraPreview(controller);
        }
        // Gunakan BoxFit.cover agar tampilan pratinjau kamera mengisi penuh tanpa distorsi.
        return FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(
            width: previewSize.height,
            height: previewSize.width,
            child: CameraPreview(controller),
          ),
        );

      case _CameraViewState.initializing:
        return const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              CircularProgressIndicator(color: AppColors.freshMint),
              SizedBox(height: 12),
              Text(
                'Menyiapkan kamera...',
                style: TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        );

      case _CameraViewState.permissionRequired:
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: AppColors.softMint.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.no_photography_outlined,
                    color: AppColors.lightMintCta,
                    size: 28,
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Izin Kamera Diperlukan',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _cameraErrorText ?? 'Izinkan akses kamera agar Anda dapat memotret hidangan dan label gizi langsung di aplikasi.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFFD5E6DC), fontSize: 13, height: 1.4),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () => unawaited(_requestCameraPermission()),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.freshMint,
                    foregroundColor: AppColors.textInk,
                    shape: const StadiumBorder(),
                  ),
                  icon: const Icon(Icons.camera_alt_outlined, size: 18),
                  label: const Text(
                    'Izinkan Kamera',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
        );

      case _CameraViewState.unavailable:
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const Icon(Icons.videocam_off_outlined, color: AppColors.lightMintCta, size: 36),
                const SizedBox(height: 12),
                const Text(
                  'Kamera Belum Siap',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _cameraErrorText ??
                      'Kamera gagal dibuka. Coba muat ulang atau pilih dari Galeri.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFFD5E6DC), fontSize: 13, height: 1.4),
                ),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: () => unawaited(_initializeEmbeddedCamera()),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.freshMint,
                    foregroundColor: AppColors.textInk,
                    shape: const StadiumBorder(),
                  ),
                  child: const Text('Coba lagi', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ),
        );

      case _CameraViewState.fallbackPreview:
        return Image.asset(
          'assets/illustrations/scan-camera-live.png',
          fit: BoxFit.cover,
          filterQuality: FilterQuality.medium,
          excludeFromSemantics: true,
          errorBuilder: (_, _, _) => const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[Color(0xFFE7E2D8), Color(0xFFD8D0C2)],
              ),
            ),
          ),
        );
    }
  }
}

class _BottomControlCircle extends StatelessWidget {
  const _BottomControlCircle({
    required this.label,
    required this.icon,
    required this.onTap,
    this.buttonKey,
  });

  final Key? buttonKey;
  final String label;
  final Widget icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        InkWell(
          key: buttonKey,
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: AppColors.surface,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.borderStrong),
            ),
            child: Center(child: icon),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            fontSize: 12.5,
            color: AppColors.textInk,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _CircleTopButton extends StatelessWidget {
  const _CircleTopButton({
    required this.iconWidget,
    required this.tooltip,
    required this.onTap,
  });

  final Widget iconWidget;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: AppColors.surface,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.borderSubtle),
          ),
          child: Center(child: iconWidget),
        ),
      ),
    );
  }
}

class _ViewfinderBracketsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const cornerLength = 28.0;
    const radius = 14.0;
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.92)
      ..strokeWidth = 3.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(
      Path()
        ..moveTo(0, cornerLength)
        ..lineTo(0, radius)
        ..quadraticBezierTo(0, 0, radius, 0)
        ..lineTo(cornerLength, 0),
      paint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(size.width - cornerLength, 0)
        ..lineTo(size.width - radius, 0)
        ..quadraticBezierTo(size.width, 0, size.width, radius)
        ..lineTo(size.width, cornerLength),
      paint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(0, size.height - cornerLength)
        ..lineTo(0, size.height - radius)
        ..quadraticBezierTo(0, size.height, radius, size.height)
        ..lineTo(cornerLength, size.height),
      paint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(size.width - cornerLength, size.height)
        ..lineTo(size.width - radius, size.height)
        ..quadraticBezierTo(
          size.width,
          size.height,
          size.width,
          size.height - radius,
        )
        ..lineTo(size.width, size.height - cornerLength),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
