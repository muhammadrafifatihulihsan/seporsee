import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';

/// Pembungkus tarik-untuk-segarkan (*pull-to-refresh*) khas seporsee dengan
/// warna botanis, jarak nyaman di bawah bilah atas, serta umpan balik haptik lembut.
final class SeporseeRefreshWrapper extends StatelessWidget {
  /// Membuat [SeporseeRefreshWrapper] dengan aksi [onRefresh] dan konten [child].
  const SeporseeRefreshWrapper({
    super.key,
    required this.onRefresh,
    required this.child,
    this.edgeOffset = 6,
  });

  /// Callback asinkron saat pengguna menarik layar ke bawah.
  final Future<void> Function() onRefresh;

  /// Konten yang dapat digulir di dalam indikator segarkan.
  final Widget child;

  /// Jarak awal kemunculan indikator dari tepi atas area gulir.
  final double edgeOffset;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: AppColors.actionGreen,
      backgroundColor: AppColors.surface,
      displacement: 28,
      edgeOffset: edgeOffset,
      strokeWidth: 2.6,
      triggerMode: RefreshIndicatorTriggerMode.anywhere,
      onRefresh: () async {
        unawaited(HapticFeedback.lightImpact());
        await onRefresh();
      },
      child: child,
    );
  }
}
