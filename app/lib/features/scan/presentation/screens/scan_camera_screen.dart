import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../app/router/app_router.dart';
import '../../../../core/network/network_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_gradients.dart';
import '../../../../core/widgets/flex_duo_icons.dart';
import '../../../../core/widgets/seporsee_bottom_nav_bar.dart';
import '../../../../core/widgets/seporsee_icons.dart';
import '../../../../core/widgets/seporsee_top_app_bar.dart';
import '../../data/on_device_scan_analyzer.dart';
import '../../domain/entities/scan_models.dart';
import '../providers/scan_providers.dart';
import '../widgets/scan_gate_dialog.dart';

/// Layar kamera pindai makanan atau label gizi (Desain 12: `12-scan-kamera`).
///
/// Menampilkan bilah atas dengan tombol kembali, judul `Foto makanan atau
/// label gizi`, tombol lampu kilat, pratinjau kamera dengan bingkai deteksi
/// otomatis, tombol `Galeri`, tombol `Jepret` menuju konfirmasi porsi, serta
/// bilah navigasi bawah.
class ScanCameraScreen extends StatefulWidget {
  /// Membuat [ScanCameraScreen].
  const ScanCameraScreen({super.key});

  @override
  State<ScanCameraScreen> createState() => _ScanCameraScreenState();
}

class _ScanCameraScreenState extends State<ScanCameraScreen> {
  bool _flashEnabled = false;
  bool _isPicking = false;
  bool _labelMode = false;
  final ImagePicker _imagePicker = ImagePicker();

  String get _nextRoute => _labelMode ? AppRoutes.scanLabel : AppRoutes.scanConfirm;

  Future<void> _pickPhoto(ImageSource source) async {
    ProviderContainer? container;
    try {
      container = ProviderScope.containerOf(context, listen: false);
    } catch (_) {
      container = null;
    }

    if (container == null || container.read(authSessionProvider) == null) {
      if (source == ImageSource.gallery) {
        _showFeedback('Membuka galeri foto');
      } else {
        unawaited(context.push(_nextRoute));
      }
      return;
    }

    if (_isPicking) return;
    setState(() => _isPicking = true);
    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      if (!mounted) return;
      if (picked == null) {
        setState(() => _isPicking = false);
        return;
      }
      final bytes = await picked.readAsBytes();
      final lower = picked.name.toLowerCase();
      final contentType = lower.endsWith('.png') ? 'image/png' : 'image/jpeg';
      final analyzer = container.read(onDeviceScanAnalyzerProvider);
      var detectedFoodLabels = const <String>[];
      ParsedNutritionLabel? ocrLabel;

      var targetRoute = _nextRoute;

      if (_labelMode) {
        final labelGate = await analyzer.checkNutritionLabelEligibility(imagePath: picked.path);
        if (!mounted) return;
        if (!labelGate.isValidLabel) {
          setState(() => _isPicking = false);
          await showScanGateRejectionDialog(
            context,
            kind: ScanGateRejectionKind.notNutritionLabel,
            customMessage: labelGate.errorMessage,
          );
          return;
        }
        ocrLabel = labelGate.parsedLabel;
      } else {
        final foodFuture = analyzer.checkFoodEligibility(imagePath: picked.path);
        final labelFuture = analyzer.checkNutritionLabelEligibility(imagePath: picked.path);
        final foodGate = await foodFuture;
        final labelGate = await labelFuture;
        if (!mounted) return;

        detectedFoodLabels = foodGate.detectedLabels;
        final isLabelPhoto = !labelGate.skipped && labelGate.isValidLabel;
        final isFoodPhoto = foodGate.isFood;

        if (!isFoodPhoto && !isLabelPhoto) {
          setState(() => _isPicking = false);
          await showScanGateRejectionDialog(
            context,
            kind: ScanGateRejectionKind.notFood,
            detectedLabels: foodGate.detectedLabels,
            customMessage:
                foodGate.errorMessage ??
                'Foto tidak terdeteksi sebagai makanan/minuman maupun tabel Informasi Nilai Gizi. '
                    'Demi keamanan dan akurasi analisis, silakan potret ulang hidangan atau label gizi.',
          );
          return;
        }

        if (isLabelPhoto && (!isFoodPhoto || foodGate.skipped)) {
          ocrLabel = labelGate.parsedLabel;
          targetRoute = AppRoutes.scanLabel;
        }
      }

      container
          .read(scanWorkflowProvider.notifier)
          .setCapturedPhoto(
            ScanCapturedPhoto(
              bytes: bytes,
              contentType: contentType,
              fileName: picked.name,
            ),
            detectedFoodLabels: detectedFoodLabels,
            prefilledLabelFromOcr: ocrLabel,
          );
      setState(() => _isPicking = false);
      if (!mounted) return;
      unawaited(context.push(targetRoute));
    } catch (_) {
      if (!mounted) return;
      setState(() => _isPicking = false);
      _showFeedback('Gagal membuka kamera atau galeri. Silakan coba lagi.');
    }
  }

  void _showFeedback(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.primaryDark,
        ),
      );
  }

  void _toggleFlash() {
    setState(() => _flashEnabled = !_flashEnabled);
    _showFeedback(
      _flashEnabled ? 'Lampu kilat aktif' : 'Lampu kilat nonaktif',
    );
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
            constraints: const BoxConstraints(maxWidth: 420),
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
                        onTap: _toggleFlash,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(28),
                      child: Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE7E2D8),
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(color: AppColors.borderSubtle),
                        ),
                        child: Stack(
                          fit: StackFit.expand,
                          children: <Widget>[
                            Image.asset(
                              'assets/illustrations/scan-camera-live.png',
                              fit: BoxFit.cover,
                              filterQuality: FilterQuality.medium,
                              excludeFromSemantics: true,
                              errorBuilder: (_, _, _) => const DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: <Color>[
                                      Color(0xFFE7E2D8),
                                      Color(0xFFD8D0C2),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            Positioned.fill(
                              child: Padding(
                                padding: const EdgeInsets.all(18),
                                child: CustomPaint(
                                  painter: _ViewfinderBracketsPainter(),
                                ),
                              ),
                            ),
                            Center(
                              child: Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.28),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.freshLime.withValues(alpha: 0.9),
                                    width: 1.8,
                                  ),
                                ),
                                child: Center(
                                  child: Container(
                                    width: 10,
                                    height: 10,
                                    decoration: const BoxDecoration(
                                      color: AppColors.freshLime,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              top: 18,
                              left: 0,
                              right: 0,
                              child: Center(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 7,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.textInk.withValues(alpha: 0.86),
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
                                        'Objek terdeteksi',
                                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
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
                              left: 16,
                              right: 16,
                              bottom: 18,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.surface.withValues(alpha: 0.94),
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: AppColors.borderSubtle,
                                  ),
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
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: <Widget>[
                                          Text(
                                            'Deteksi otomatis aktif',
                                            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                                              color: AppColors.textInk,
                                              fontSize: 14,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            'Kenali hidangan atau baca label gizi kemasan',
                                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                              color: AppColors.textMuted,
                                              fontSize: 12.5,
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
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          InkWell(
                            key: const Key('scan_camera_gallery_button'),
                            onTap: _isPicking
                                ? null
                                : () => unawaited(_pickPhoto(ImageSource.gallery)),
                            customBorder: const CircleBorder(),
                            child: Container(
                              width: 54,
                              height: 54,
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.borderStrong,
                                ),
                              ),
                              child: Center(
                                child: SeporseeIcons.gallery(
                                  size: 24,
                                  strokeColor: AppColors.actionGreen,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Galeri',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontSize: 12.5,
                              color: AppColors.textInk,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 40),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          InkWell(
                            onTap: _isPicking
                                ? null
                                : () => unawaited(_pickPhoto(ImageSource.camera)),
                            customBorder: const CircleBorder(),
                            child: Container(
                              width: 68,
                              height: 68,
                              padding: const EdgeInsets.all(5),
                              decoration: BoxDecoration(
                                color: AppColors.softMint,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.borderStrong,
                                  width: 1.5,
                                ),
                              ),
                              child: Container(
                                decoration: const BoxDecoration(
                                  gradient: AppGradients.forestCta,
                                  shape: BoxShape.circle,
                                ),
                                child: Center(
                                  child: SeporseeIcons.camera(
                                    size: 28,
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
                      const SizedBox(width: 32),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          InkWell(
                            key: const Key('scan_mode_label_toggle'),
                            onTap: () => setState(() => _labelMode = !_labelMode),
                            customBorder: const CircleBorder(),
                            child: Container(
                              width: 54,
                              height: 54,
                              decoration: BoxDecoration(
                                gradient: _labelMode ? AppGradients.forestCta : null,
                                color: _labelMode ? null : AppColors.surface,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: _labelMode
                                      ? AppColors.primaryGreen
                                      : AppColors.borderStrong,
                                ),
                              ),
                              child: Center(
                                child: _labelMode
                                    ? const Icon(
                                        Icons.fact_check_outlined,
                                        color: Colors.white,
                                        size: 22,
                                      )
                                    : SeporseeIcons.document(size: 23),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _labelMode ? 'Label' : 'Hidangan',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontSize: 12.5,
                              color: AppColors.textInk,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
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

    // Top-left
    canvas.drawPath(
      Path()
        ..moveTo(0, cornerLength)
        ..lineTo(0, radius)
        ..quadraticBezierTo(0, 0, radius, 0)
        ..lineTo(cornerLength, 0),
      paint,
    );
    // Top-right
    canvas.drawPath(
      Path()
        ..moveTo(size.width - cornerLength, 0)
        ..lineTo(size.width - radius, 0)
        ..quadraticBezierTo(size.width, 0, size.width, radius)
        ..lineTo(size.width, cornerLength),
      paint,
    );
    // Bottom-left
    canvas.drawPath(
      Path()
        ..moveTo(0, size.height - cornerLength)
        ..lineTo(0, size.height - radius)
        ..quadraticBezierTo(0, size.height, radius, size.height)
        ..lineTo(cornerLength, size.height),
      paint,
    );
    // Bottom-right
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
