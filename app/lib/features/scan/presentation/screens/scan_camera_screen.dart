import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../app/router/app_router.dart';
import '../../../../core/network/network_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/seporsee_bottom_nav_bar.dart';
import '../../data/on_device_scan_analyzer.dart';
import '../../domain/entities/scan_models.dart';
import '../providers/scan_providers.dart';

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

      if (_labelMode) {
        ocrLabel = await analyzer.recognizeNutritionLabel(imagePath: picked.path);
        if (!mounted) return;
        if (ocrLabel == null) {
          _showFeedback(
            'Angka label gizi belum terbaca jelas oleh OCR. Anda dapat melengkapi secara manual.',
          );
        }
      } else {
        final gate = await analyzer.checkFoodEligibility(imagePath: picked.path);
        if (!mounted) return;
        detectedFoodLabels = gate.detectedLabels;
        if (!gate.isFood) {
          setState(() => _isPicking = false);
          _showFeedback(
            'Foto tidak terdeteksi sebagai makanan atau minuman. Silakan foto ulang hidangan.',
          );
          return;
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
      unawaited(context.push(_nextRoute));
    } catch (_) {
      if (!mounted) return;
      setState(() => _isPicking = false);
      _showFeedback('Gagal membuka kamera/galeri. Anda tetap dapat mengisi detail manual.');
      unawaited(context.push(_nextRoute));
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
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Column(
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      _CircleTopButton(
                        icon: Icons.chevron_left,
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
                              color: AppColors.textInk,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      _CircleTopButton(
                        icon: _flashEnabled ? Icons.flash_on_rounded : Icons.bolt_rounded,
                        iconColor: _flashEnabled ? AppColors.warning : AppColors.primaryGreen,
                        tooltip: 'Lampu kilat',
                        onTap: _toggleFlash,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(28),
                        gradient: const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: <Color>[
                            Color(0xFFE7E2D8),
                            Color(0xFFD8D0C2),
                          ],
                        ),
                        border: Border.all(color: AppColors.borderSubtle),
                      ),
                      child: Stack(
                        children: <Widget>[
                          Center(
                            child: Container(
                              width: 190,
                              height: 190,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.45),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.7),
                                  width: 2,
                                ),
                              ),
                              child: Icon(
                                Icons.restaurant_rounded,
                                size: 64,
                                color: AppColors.primaryGreen.withValues(alpha: 0.55),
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
                                  color: AppColors.textInk.withValues(alpha: 0.85),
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
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          'Kenali hidangan atau baca label gizi kemasan',
                                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                            color: AppColors.textMuted,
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
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          InkWell(
                            onTap: _isPicking
                                ? null
                                : () => unawaited(_pickPhoto(ImageSource.gallery)),
                            customBorder: const CircleBorder(),
                            child: Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.borderSubtle,
                                ),
                              ),
                              child: const Icon(
                                Icons.photo_library_outlined,
                                color: AppColors.primaryGreen,
                                size: 24,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Galeri',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.textInk,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 44),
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
                                  color: AppColors.primaryGreen,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.camera_alt_outlined,
                                  color: Colors.white,
                                  size: 28,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Jepret',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.textInk,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 24),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          InkWell(
                            key: const Key('scan_mode_label_toggle'),
                            onTap: () => setState(() => _labelMode = !_labelMode),
                            customBorder: const CircleBorder(),
                            child: Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                color: _labelMode ? AppColors.primaryGreen : AppColors.surface,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: _labelMode
                                      ? AppColors.primaryGreen
                                      : AppColors.borderSubtle,
                                ),
                              ),
                              child: Icon(
                                Icons.fact_check_outlined,
                                color: _labelMode ? Colors.white : AppColors.primaryGreen,
                                size: 22,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _labelMode ? 'Label' : 'Hidangan',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.textInk,
                              fontWeight: FontWeight.w500,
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
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.iconColor,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final Color? iconColor;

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
          child: Icon(
            icon,
            color: iconColor ?? AppColors.textInk,
            size: 24,
          ),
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
