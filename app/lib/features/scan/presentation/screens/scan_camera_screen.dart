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
/// melalui ML Kit Image Labeling dan ML Kit Text Recognition OCR di perangkat.
class ScanCameraScreen extends StatefulWidget {
  /// Membuat [ScanCameraScreen].
  const ScanCameraScreen({super.key});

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
      if (_isMobilePlatform && _hasLiveSession()) {
        unawaited(_initializeEmbeddedCamera());
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_disposeCameraController());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_isMobilePlatform || !_hasLiveSession()) return;
    if (state == AppLifecycleState.inactive || state == AppLifecycleState.paused) {
      unawaited(_disposeCameraController());
    } else if (state == AppLifecycleState.resumed && mounted) {
      unawaited(_initializeEmbeddedCamera(requestIfNeeded: false));
    }
  }

  Future<void> _disposeCameraController() async {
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
    if (!mounted) return;
    final container = _tryContainer();
    if (container == null) return;
    final permService = container.read(appPermissionsServiceProvider);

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
    } on MissingPluginException {
      if (!mounted) return;
      setState(() => _cameraState = _CameraViewState.fallbackPreview);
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
    }
  }

  Future<void> _startControllerForIndex(int index) async {
    await _disposeCameraController();
    final selected = _cameras[index % _cameras.length];
    final controller = CameraController(
      selected,
      ResolutionPreset.high,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );
    await controller.initialize();
    if (!mounted) {
      await controller.dispose();
      return;
    }
    try {
      await controller.setFlashMode(_flashEnabled ? FlashMode.torch : FlashMode.off);
    } catch (_) {
      // Kamera depan atau perangkat tertentu tidak memiliki lampu kilat.
    }
    setState(() {
      _cameraController = controller;
      _cameraState = _CameraViewState.ready;
      _cameraErrorText = null;
    });
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2 || _isBusy) return;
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
      unawaited(context.push(AppRoutes.scanConfirm));
      return;
    }

    if (_isBusy) return;

    if (_cameraState == _CameraViewState.permissionRequired) {
      await _requestCameraPermission();
      return;
    }

    final controller = _cameraController;
    if (controller == null || !controller.value.isInitialized) {
      await _initializeEmbeddedCamera();
      return;
    }

    setState(() {
      _isBusy = true;
      _busyMessage = 'Mengambil foto...';
    });

    try {
      if (controller.value.isTakingPicture) return;
      final file = await controller.takePicture();
      if (!mounted) return;
      await _analyzeAndRoutePhoto(
        container: container,
        imagePath: file.path,
        fileName: file.name.isEmpty
            ? 'capture_${DateTime.now().millisecondsSinceEpoch}.jpg'
            : file.name,
        readBytes: file.readAsBytes,
      );
    } on CameraException catch (error) {
      debugPrint('Camera capture error: ${error.code} - ${error.description}');
      if (!mounted) return;
      setState(() {
        _isBusy = false;
        _busyMessage = null;
      });
      _showFeedback(
        'Gagal memotret (${error.code}). Pastikan kamera fokus lalu coba lagi.',
      );
    } catch (error) {
      debugPrint('Unexpected capture error: $error');
      if (!mounted) return;
      setState(() {
        _isBusy = false;
        _busyMessage = null;
      });
      _showFeedback('Gagal memproses hasil foto. Silakan coba potret ulang.');
    }
  }

  Future<void> _pickFromGallery() async {
    final container = _tryContainer();
    if (container == null || container.read(authSessionProvider) == null) {
      _showFeedback('Membuka galeri foto');
      return;
    }

    if (_isBusy) return;
    setState(() {
      _isBusy = true;
      _busyMessage = 'Membuka galeri...';
    });

    final permService = container.read(appPermissionsServiceProvider);
    try {
      final picked = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      if (!mounted) return;
      if (picked == null) {
        setState(() {
          _isBusy = false;
          _busyMessage = null;
        });
        return;
      }

      await _analyzeAndRoutePhoto(
        container: container,
        imagePath: picked.path,
        fileName: picked.name,
        readBytes: picked.readAsBytes,
      );
    } on PlatformException catch (error) {
      debugPrint('Gallery PlatformException: ${error.code} - ${error.message}');
      if (!mounted) return;
      setState(() {
        _isBusy = false;
        _busyMessage = null;
      });
      if (error.code.toLowerCase().contains('denied') ||
          error.code.toLowerCase().contains('permission')) {
        await showAppPermissionsSheet(context: context, service: permService);
      } else {
        _showFeedback('Gagal membuka galeri foto (${error.code}). Coba lagi.');
      }
    } catch (error) {
      debugPrint('Gallery pick error: $error');
      if (!mounted) return;
      setState(() {
        _isBusy = false;
        _busyMessage = null;
      });
      final allowed = await permService.hasGalleryAccess();
      if (!mounted) return;
      if (!allowed && permService.supportsRuntimePermissions) {
        await showAppPermissionsSheet(context: context, service: permService);
      } else {
        _showFeedback('Gagal mengimpor foto dari galeri. Coba pilih foto lain.');
      }
    }
  }

  /// Menjalankan deteksi otomatis ML Kit (Object/Food Labeling + OCR Label Gizi)
  /// tanpa meminta pengguna memilih mode secara manual.
  Future<void> _analyzeAndRoutePhoto({
    required ProviderContainer container,
    required String imagePath,
    required String fileName,
    required Future<Uint8List> Function() readBytes,
  }) async {
    setState(() => _busyMessage = 'Mendeteksi makanan & label gizi...');

    final bytes = await readBytes();
    final lower = fileName.toLowerCase();
    final contentType = lower.endsWith('.png') ? 'image/png' : 'image/jpeg';

    final analyzer = container.read(onDeviceScanAnalyzerProvider);
    final foodFuture = analyzer.checkFoodEligibility(imagePath: imagePath);
    final labelFuture = analyzer.checkNutritionLabelEligibility(imagePath: imagePath);
    final foodGate = await foodFuture;
    final labelGate = await labelFuture;

    if (!mounted) return;

    final isLabelPhoto = !labelGate.skipped && labelGate.isValidLabel;
    final isFoodPhoto = foodGate.isFood;

    if (!isFoodPhoto && !isLabelPhoto) {
      setState(() {
        _isBusy = false;
        _busyMessage = null;
      });
      await showScanGateRejectionDialog(
        context,
        kind: ScanGateRejectionKind.notFood,
        detectedLabels: foodGate.detectedLabels,
        customMessage:
            foodGate.errorMessage ??
            'Foto tidak terdeteksi sebagai makanan/minuman maupun tabel Informasi Nilai Gizi. '
                'Arahkan kamera lebih dekat dengan pencahayaan cukup lalu potret ulang.',
      );
      return;
    }

    // Jika OCR menemukan bukti kuat tabel Informasi Nilai Gizi, otomatis arahkan ke layar Label Gizi.
    final hasStrongLabelEvidence = labelGate.parsedLabel?.hasReliableEvidence ?? false;
    final routeToLabel =
        isLabelPhoto && (hasStrongLabelEvidence || !isFoodPhoto || foodGate.skipped);

    container
        .read(scanWorkflowProvider.notifier)
        .setCapturedPhoto(
          ScanCapturedPhoto(
            bytes: bytes,
            contentType: contentType,
            fileName: fileName,
          ),
          detectedFoodLabels: foodGate.detectedLabels,
          prefilledLabelFromOcr: labelGate.parsedLabel,
        );

    setState(() {
      _isBusy = false;
      _busyMessage = null;
    });
    if (!mounted) return;
    unawaited(context.push(routeToLabel ? AppRoutes.scanLabel : AppRoutes.scanConfirm));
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
      extendBody: true,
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
                            'Foto makanan atau label gizi',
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
                                    _cameraState == _CameraViewState.fallbackPreview) ...<Widget>[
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
                                                  : 'Objek terdeteksi',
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
