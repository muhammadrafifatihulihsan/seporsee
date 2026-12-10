import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../app/router/app_router.dart';
import '../../../../core/network/network_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/seporsee_bottom_nav_bar.dart';
import '../../../../core/widgets/seporsee_icons.dart';
import '../../../history/domain/entities/journal_entry.dart';
import '../../../history/presentation/widgets/history_detail_sheets.dart';
import '../../../scan/domain/entities/scan_models.dart';
import '../../../scan/presentation/providers/scan_providers.dart';
import '../../domain/entities/home_dashboard.dart';
import '../providers/home_providers.dart';

/// Layar Beranda utama seporsee (Desain 10: `10-beranda`).
///
/// Menampilkan logo `seporsee`, kartu ringkasan gizi hari ini dengan tombol
/// `Scan Makanan` & `Galeri`, kartu pintasan `Asisten Gizi AI` dan
/// `Label Gizi Kemasan`, grafik `Tren energi mingguan`, kartu riwayat pindai
/// terbaru, serta bilah navigasi bawah.
class HomeScreen extends StatefulWidget {
  /// Membuat [HomeScreen].
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _isSevenDays = true;
  final ImagePicker _imagePicker = ImagePicker();

  Future<void> _openGalleryScan() async {
    ProviderContainer? container;
    try {
      container = ProviderScope.containerOf(context, listen: false);
    } catch (_) {
      container = null;
    }
    if (container == null || container.read(authSessionProvider) == null) {
      _showFeedback('Membuka galeri foto');
      return;
    }
    try {
      final picked = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      if (!mounted || picked == null) return;
      final bytes = await picked.readAsBytes();
      final lower = picked.name.toLowerCase();
      container
          .read(scanWorkflowProvider.notifier)
          .setCapturedPhoto(
            ScanCapturedPhoto(
              bytes: bytes,
              contentType: lower.endsWith('.png') ? 'image/png' : 'image/jpeg',
              fileName: picked.name,
            ),
          );
      if (!mounted) return;
      unawaited(context.push(AppRoutes.scanConfirm));
    } catch (_) {
      if (mounted) _showFeedback('Gagal membuka galeri foto.');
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

  void _handleNavTab(SeporseeNavTab tab) {
    switch (tab) {
      case SeporseeNavTab.home:
        break;
      case SeporseeNavTab.assistant:
        context.go(AppRoutes.assistant);
      case SeporseeNavTab.scan:
        context.push(AppRoutes.scan);
      case SeporseeNavTab.history:
        context.go(AppRoutes.history);
      case SeporseeNavTab.profile:
        context.go(AppRoutes.profile);
    }
  }

  @override
  Widget build(BuildContext context) {
    var hasProviderScope = false;
    try {
      ProviderScope.containerOf(context, listen: false);
      hasProviderScope = true;
    } catch (_) {
      hasProviderScope = false;
    }

    if (hasProviderScope) {
      return Consumer(
        builder: (context, ref, _) {
          final hasSession = ref.watch(authSessionProvider) != null;
          if (!hasSession) {
            return _buildScaffold(context);
          }
          final asyncHome = ref.watch(homeDashboardProvider);
          return RefreshIndicator(
            color: AppColors.primaryGreen,
            onRefresh: () => ref.refresh(homeDashboardProvider.future),
            child: _buildScaffold(context, liveDashboard: asyncHome.asData?.value),
          );
        },
      );
    }

    return _buildScaffold(context);
  }

  Widget _buildScaffold(BuildContext context, {HomeDashboardData? liveDashboard}) {
    final summary = liveDashboard?.summary;
    final latestEntries = liveDashboard?.latestEntries ?? const <JournalEntry>[];
    final hideSummaryCards = liveDashboard != null && summary == null;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: <Color>[
                              AppColors.freshLime,
                              AppColors.freshMint,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'S',
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'seporsee',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontSize: 22,
                          color: AppColors.textInk,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _HeroNutritionCard(
                    summary: summary,
                    isSummaryHidden: hideSummaryCards,
                    onScanTap: () => context.push(AppRoutes.scan),
                    onGalleryTap: () => unawaited(_openGalleryScan()),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: _FeatureShortcutCard(
                          icon: const Icon(
                            Icons.chat_bubble_outline_rounded,
                            color: AppColors.primaryGreen,
                            size: 20,
                          ),
                          iconBackground: AppColors.limeMist,
                          title: 'Asisten Gizi AI',
                          subtitle: 'Tanya & bandingkan',
                          onTap: () => context.go(AppRoutes.assistant),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _FeatureShortcutCard(
                          icon: SeporseeIcons.document(size: 20),
                          iconBackground: AppColors.softMint,
                          title: 'Label Gizi Kemasan',
                          subtitle: 'Baca nilai gizi foto',
                          onTap: () => context.push(AppRoutes.scanLabel),
                        ),
                      ),
                    ],
                  ),
                  if (!hideSummaryCards) ...<Widget>[
                    const SizedBox(height: 12),
                    _WeeklyEnergyTrendCard(
                      isSevenDays: _isSevenDays,
                      trend: liveDashboard?.trend,
                      onToggleRange: () => setState(() => _isSevenDays = !_isSevenDays),
                    ),
                  ],
                  const SizedBox(height: 12),
                  if (liveDashboard != null && latestEntries.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.borderSubtle),
                      ),
                      child: const Text(
                        'Belum ada catatan makan hari ini. Ketuk Scan Makanan untuk memulai.',
                        style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                      ),
                    )
                  else if (latestEntries.isNotEmpty)
                    for (final entry in latestEntries.take(5))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _RecentMealCard(
                          title: entry.title,
                          subtitle: '${entry.timeLabel} · ${entry.portionSummary}',
                          onTap: () => showJournalAnalysisSheet(context, entry: entry),
                        ),
                      )
                  else
                    _RecentMealCard(
                      onTap: () => context.push(AppRoutes.scanResult),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: SeporseeBottomNavBar(
        activeTab: SeporseeNavTab.home,
        onTabSelected: _handleNavTab,
      ),
    );
  }
}

class _HeroNutritionCard extends StatelessWidget {
  const _HeroNutritionCard({
    required this.onScanTap,
    required this.onGalleryTap,
    this.summary,
    this.isSummaryHidden = false,
  });

  final VoidCallback onScanTap;
  final VoidCallback onGalleryTap;
  final HomeDayTotals? summary;
  final bool isSummaryHidden;

  String _formatMacro(double? value) => value == null ? '—' : '~${value.round()} g';

  @override
  Widget build(BuildContext context) {
    final energyText = isSummaryHidden
        ? 'Tersembunyi'
        : summary == null
        ? '~735'
        : summary!.energyKcal == null
        ? '—'
        : '~${summary!.energyKcal!.round()}';
    final macroLine = isSummaryHidden
        ? 'Ringkasan harian dimatikan di Profil. Riwayat jurnal tetap tersimpan.'
        : summary == null
        ? 'Karbo ~78 g · Lemak ~28 g · Protein ~39 g'
        : 'Karbo ${_formatMacro(summary!.carbohydrateG)} · '
              'Lemak ${_formatMacro(summary!.fatG)} · '
              'Protein ${_formatMacro(summary!.proteinG)}';
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            AppColors.primaryGreen,
            AppColors.primaryDark,
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'Ringkasan gizi hari ini',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'TKPI Kemenkes',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          RichText(
            text: TextSpan(
              text: energyText,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontSize: isSummaryHidden ? 24 : 34,
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
              children: <TextSpan>[
                if (!isSummaryHidden)
                  TextSpan(
                    text: ' kkal',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Colors.white.withValues(alpha: 0.85),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            macroLine,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Colors.white.withValues(alpha: 0.9),
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: <Widget>[
              Expanded(
                flex: 3,
                child: InkWell(
                  onTap: onScanTap,
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    height: 46,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: <Color>[
                          AppColors.freshLime,
                          AppColors.lightMintCta,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        const Icon(
                          Icons.camera_alt_outlined,
                          color: AppColors.textInk,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Scan Makanan',
                          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            color: AppColors.textInk,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: InkWell(
                  onTap: onGalleryTap,
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    height: 46,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        const Icon(
                          Icons.photo_library_outlined,
                          color: Colors.white,
                          size: 19,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Galeri',
                          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FeatureShortcutCard extends StatelessWidget {
  const _FeatureShortcutCard({
    required this.icon,
    required this.iconBackground,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final Widget icon;
  final Color iconBackground;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.borderSubtle),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: iconBackground,
                shape: BoxShape.circle,
              ),
              child: Center(child: icon),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: AppColors.textInk,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Container(
                  width: 24,
                  height: 24,
                  decoration: const BoxDecoration(
                    color: AppColors.softMint,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.chevron_right,
                    size: 16,
                    color: AppColors.primaryGreen,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _WeeklyEnergyTrendCard extends StatelessWidget {
  const _WeeklyEnergyTrendCard({
    required this.isSevenDays,
    required this.onToggleRange,
    this.trend,
  });

  final bool isSevenDays;
  final VoidCallback onToggleRange;
  final List<HomeDayTotals>? trend;

  String _weekdayShort(String isoDate) {
    const names = <String>['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
    final dt = DateTime.tryParse(isoDate);
    if (dt == null) return '-';
    return names[(dt.weekday - 1).clamp(0, 6)];
  }

  String _formatKcal(double value) {
    final rounded = value.round().toString();
    final formatted = rounded.replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]}.',
    );
    return '$formatted kkal';
  }

  @override
  Widget build(BuildContext context) {
    final liveTrend = trend != null && trend!.isNotEmpty ? trend! : null;
    final days = liveTrend != null
        ? liveTrend.map((item) => _weekdayShort(item.date)).toList(growable: false)
        : const <String>['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

    var highlightIndex = liveTrend != null ? liveTrend.length - 1 : 4;
    String badgeText = '1.650 kkal';
    List<double?>? energyPoints;

    if (liveTrend != null) {
      energyPoints = liveTrend.map((item) => item.energyKcal).toList(growable: false);
      double best = -1;
      for (var i = 0; i < liveTrend.length; i++) {
        final v = liveTrend[i].energyKcal;
        if (v != null && v >= best) {
          best = v;
          highlightIndex = i;
        }
      }
      badgeText = best >= 0 ? _formatKcal(best) : 'Belum ada data';
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'Tren energi mingguan',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppColors.textInk,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              InkWell(
                onTap: liveTrend != null ? null : onToggleRange,
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.limeMist,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    liveTrend != null ? '7 hari' : (isSevenDays ? '7 hari' : '14 hari'),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.actionGreen,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 106,
            child: Stack(
              children: <Widget>[
                Positioned.fill(
                  child: CustomPaint(
                    painter: _WeeklyTrendChartPainter(
                      energyValues: energyPoints,
                      highlightIndex: highlightIndex,
                    ),
                  ),
                ),
                Positioned(
                  right: 16,
                  top: 2,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryDark,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      badgeText,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              for (var i = 0; i < days.length; i++)
                Text(
                  days[i],
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: i == highlightIndex ? AppColors.textInk : AppColors.textMuted,
                    fontWeight: i == highlightIndex ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WeeklyTrendChartPainter extends CustomPainter {
  const _WeeklyTrendChartPainter({
    this.energyValues,
    this.highlightIndex = 5,
  });

  final List<double?>? energyValues;
  final int highlightIndex;

  @override
  void paint(Canvas canvas, Size size) {
    final List<Offset> points;
    if (energyValues != null && energyValues!.length >= 2) {
      final nonNull = energyValues!.whereType<double>().toList(growable: false);
      final maxVal = nonNull.isEmpty ? 2000.0 : math.max(500.0, nonNull.reduce(math.max));
      final count = energyValues!.length;
      points = List<Offset>.generate(count, (i) {
        final x = count == 1 ? size.width / 2 : size.width * (i / (count - 1));
        final val = energyValues![i];
        final norm = val == null ? 0.08 : (val / maxVal).clamp(0.08, 1.0);
        final y = size.height * (0.86 - norm * 0.62);
        return Offset(x, y);
      });
    } else {
      points = <Offset>[
        Offset(0, size.height * 0.78),
        Offset(size.width * 0.16, size.height * 0.65),
        Offset(size.width * 0.32, size.height * 0.56),
        Offset(size.width * 0.48, size.height * 0.42),
        Offset(size.width * 0.65, size.height * 0.46),
        Offset(size.width * 0.80, size.height * 0.34),
        Offset(size.width, size.height * 0.30),
      ];
    }

    final linePath = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 0; i < points.length - 1; i++) {
      final midX = (points[i].dx + points[i + 1].dx) / 2;
      linePath.cubicTo(
        midX,
        points[i].dy,
        midX,
        points[i + 1].dy,
        points[i + 1].dx,
        points[i + 1].dy,
      );
    }

    final fillPath = Path.from(linePath)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[
          AppColors.freshMint.withValues(alpha: 0.22),
          AppColors.freshMint.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    canvas.drawPath(fillPath, fillPaint);

    final linePaint = Paint()
      ..color = AppColors.freshMint
      ..strokeWidth = 2.6
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(linePath, linePaint);

    final safeIdx = highlightIndex.clamp(0, points.length - 1);
    final highlight = points[safeIdx];
    canvas.drawCircle(
      highlight,
      6,
      Paint()..color = AppColors.primaryDark,
    );
    canvas.drawCircle(
      highlight,
      3,
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant _WeeklyTrendChartPainter oldDelegate) {
    return oldDelegate.energyValues != energyValues || oldDelegate.highlightIndex != highlightIndex;
  }
}

class _RecentMealCard extends StatelessWidget {
  const _RecentMealCard({
    required this.onTap,
    this.title = 'Nasi Ayam Goreng & Tumis',
    this.subtitle = '12:05 WIB · Estimasi ~540 kkal',
  });

  final VoidCallback onTap;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.borderSubtle),
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.softMint,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.qr_code_scanner_rounded,
                color: AppColors.primaryGreen,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: AppColors.textInk,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right,
              color: AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}
