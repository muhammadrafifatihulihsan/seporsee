import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../core/network/network_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/seporsee_bottom_nav_bar.dart';
import '../../../../core/widgets/seporsee_icons.dart';
import '../../../history/domain/entities/journal_entry.dart';
import '../../../history/presentation/widgets/history_detail_sheets.dart';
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
    HomeDashboardData? liveDashboard;
    var hasActiveSession = false;
    try {
      final container = ProviderScope.containerOf(context, listen: false);
      hasActiveSession = container.read(authSessionProvider) != null;
    } catch (_) {
      hasActiveSession = false;
    }

    if (hasActiveSession) {
      return Consumer(
        builder: (context, ref, _) {
          final asyncHome = ref.watch(homeDashboardProvider);
          liveDashboard = asyncHome.asData?.value;
          return RefreshIndicator(
            color: AppColors.primaryGreen,
            onRefresh: () => ref.refresh(homeDashboardProvider.future),
            child: _buildScaffold(context, liveDashboard: liveDashboard),
          );
        },
      );
    }

    return _buildScaffold(context, liveDashboard: liveDashboard);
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
                    onGalleryTap: () => _showFeedback('Membuka galeri foto'),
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
                    for (final entry in latestEntries.take(3))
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

  @override
  Widget build(BuildContext context) {
    const days = <String>['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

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
                onTap: onToggleRange,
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
                    isSevenDays ? '7 hari' : '14 hari',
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
                    painter: _WeeklyTrendChartPainter(),
                  ),
                ),
                Positioned(
                  right: 48,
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
                      '1.650 kkal',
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
            children: days.map((day) {
              final isJum = day == 'Jum';
              return Text(
                day,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: isJum ? AppColors.textInk : AppColors.textMuted,
                  fontWeight: isJum ? FontWeight.w700 : FontWeight.w500,
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _WeeklyTrendChartPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final points = <Offset>[
      Offset(0, size.height * 0.78),
      Offset(size.width * 0.16, size.height * 0.65),
      Offset(size.width * 0.32, size.height * 0.56),
      Offset(size.width * 0.48, size.height * 0.42),
      Offset(size.width * 0.65, size.height * 0.46),
      Offset(size.width * 0.80, size.height * 0.34),
      Offset(size.width, size.height * 0.30),
    ];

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

    final highlight = points[5];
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
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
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
