import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../core/network/network_providers.dart';
import '../../../../core/permissions/app_permissions_service.dart';
import '../../../../core/permissions/app_permissions_sheet.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_gradients.dart';
import '../../../../core/widgets/flat_food_illustration.dart';
import '../../../../core/widgets/seporsee_bottom_nav_bar.dart';
import '../../../../core/widgets/seporsee_icons.dart';
import '../../../../core/widgets/seporsee_refresh_indicator.dart';
import '../../../../core/widgets/seporsee_skeleton.dart';
import '../../../../core/widgets/seporsee_top_app_bar.dart';
import '../../../history/domain/entities/journal_entry.dart';
import '../../../history/presentation/providers/history_providers.dart';
import '../../domain/entities/home_dashboard.dart';
import '../providers/home_providers.dart';

/// Layar Beranda utama seporsee (Desain 10: `10-beranda`).
///
/// Menampilkan logo `seporsee`, kartu ringkasan gizi hari ini dengan tombol
/// `Pindai Foto` & `Galeri`, kartu pintasan `Asisten Gizi AI`,
/// grafik `Tren energi mingguan`, kartu riwayat pindai
/// terbaru, serta bilah navigasi bawah.
class HomeScreen extends StatefulWidget {
  /// Membuat [HomeScreen].
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_checkInitialPermissionsIfNeeded());
    });
  }

  Future<void> _checkInitialPermissionsIfNeeded() async {
    if (!mounted) return;
    ProviderContainer? container;
    try {
      container = ProviderScope.containerOf(context, listen: false);
    } catch (_) {
      return;
    }
    final session = container.read(authSessionProvider);
    if (session == null) return;

    final service = container.read(appPermissionsServiceProvider);
    if (!service.supportsRuntimePermissions) return;

    final checkedAccountId = container.read(permissionsPromptTrackerProvider);
    if (checkedAccountId == session.accountId) return;
    container.read(permissionsPromptTrackerProvider.notifier).markChecked(session.accountId);

    final items = await service.checkAll();
    if (!mounted) return;
    final hasMissing = items.any((item) => !item.isGranted);
    if (!hasMissing) return;

    await showAppPermissionsSheet(
      context: context,
      service: service,
      initialItems: items,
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
          final isInitialLoading = asyncHome.isLoading && !asyncHome.hasValue;
          final hasLoadError = asyncHome.hasError && !asyncHome.hasValue;
          return _buildScaffold(
            context,
            liveDashboard: asyncHome.asData?.value,
            isLoading: isInitialLoading,
            hasError: hasLoadError,
            onRetry: () => ref.invalidate(homeDashboardProvider),
            onRefresh: () async {
              ref
                ..invalidate(historyControllerProvider)
                ..invalidate(homeDashboardProvider);
              await ref.read(homeDashboardProvider.future);
            },
          );
        },
      );
    }

    return _buildScaffold(context);
  }

  Widget _buildScaffold(
    BuildContext context, {
    HomeDashboardData? liveDashboard,
    bool isLoading = false,
    bool hasError = false,
    VoidCallback? onRetry,
    Future<void> Function()? onRefresh,
  }) {
    final summary = liveDashboard?.summary;
    final latestEntries = liveDashboard?.latestEntries ?? const <JournalEntry>[];
    final hideSummaryCards = liveDashboard != null && summary == null;

    final scrollContent = SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        16,
        14,
        16,
        SeporseeBottomNavBar.scrollBottomPadding(context),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: isLoading
              ? const HomeSkeletonView()
              : hasError
              ? Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: AppColors.borderSubtle),
                  ),
                  child: Column(
                    children: <Widget>[
                      const Icon(
                        Icons.cloud_off_rounded,
                        color: AppColors.textMuted,
                        size: 36,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Gagal memuat ringkasan beranda',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: AppColors.textInk,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Tarik ke bawah atau ketuk tombol di bawah untuk memuat ulang data terbaru.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                      ),
                      const SizedBox(height: 14),
                      FilledButton(
                        onPressed: onRetry,
                        child: const Text('Muat ulang'),
                      ),
                    ],
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    _HeroNutritionCard(
                      summary: summary,
                      isSummaryHidden: hideSummaryCards,
                      onScanTap: () => context.push(AppRoutes.scan),
                      onGalleryTap: () => context.push(AppRoutes.scanGallery),
                    ),
                    const SizedBox(height: 12),
                    _FeatureShortcutCard(
                      icon: SeporseeIcons.assistant(size: 22, strokeColor: AppColors.actionGreen),
                      iconBackground: AppColors.limeMist,
                      title: 'Asisten Gizi AI',
                      subtitle: 'Tanya & bandingkan',
                      onTap: () => context.go(AppRoutes.assistant),
                    ),
                    if (!hideSummaryCards) ...<Widget>[
                      const SizedBox(height: 12),
                      _WeeklyEnergyTrendCard(trend: liveDashboard?.trend ?? const []),
                    ],
                    const SizedBox(height: 14),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            'Catatan terbaru',
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              color: AppColors.textInk,
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        InkWell(
                          key: const Key('home_see_all_history_button'),
                          onTap: () => context.go(AppRoutes.history),
                          borderRadius: BorderRadius.circular(999),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                const Text(
                                  'Lihat semua',
                                  style: TextStyle(
                                    color: AppColors.legalLinkGreen,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(width: 2),
                                SeporseeIcons.chevronRight(
                                  size: 16,
                                  color: AppColors.legalLinkGreen,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (liveDashboard != null && latestEntries.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppColors.borderSubtle),
                        ),
                        child: const Text(
                          'Belum ada catatan makan hari ini. Ketuk Pindai Foto untuk memulai.',
                          style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                        ),
                      )
                    else if (latestEntries.isNotEmpty) ...<Widget>[
                      for (final entry in latestEntries.take(4))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: _RecentMealCard(
                            entry: entry,
                            title: entry.title,
                            subtitle: '${entry.timeLabel} · ${entry.portionSummary}',
                            onTap: () => context.push(AppRoutes.scanResult, extra: entry),
                          ),
                        ),
                      if (latestEntries.length > 4)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: OutlinedButton(
                            key: const Key('home_more_history_button'),
                            onPressed: () => context.go(AppRoutes.history),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: AppColors.softMint.withValues(alpha: 0.6),
                              foregroundColor: AppColors.legalLinkGreen,
                              side: const BorderSide(color: AppColors.borderStrong),
                              minimumSize: const Size.fromHeight(44),
                              shape: const StadiumBorder(),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                const Flexible(
                                  child: Text(
                                    'Lihat selengkapnya di Riwayat',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                SeporseeIcons.chevronRight(
                                  size: 16,
                                  color: AppColors.legalLinkGreen,
                                ),
                              ],
                            ),
                          ),
                        ),
                    ] else
                      _RecentMealCard(
                        onTap: () => context.push(AppRoutes.scanResult),
                      ),
                  ],
                ),
        ),
      ),
    );

    return Scaffold(
      backgroundColor: AppColors.canvas,
      extendBody: true,
      appBar: const SeporseeTopAppBar(),
      body: onRefresh != null
          ? SeporseeRefreshWrapper(onRefresh: onRefresh, child: scrollContent)
          : scrollContent,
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
    return ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: AppGradients.botanicalHeroCard,
        ),
        child: Stack(
          children: <Widget>[
            Positioned.fill(
              child: CustomPaint(
                painter: _HeroBotanicalRingsPainter(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Ringkasan gizi hari ini',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.freshLime,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  RichText(
                    text: TextSpan(
                      text: energyText,
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontSize: isSummaryHidden ? 24 : 34,
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                      children: <TextSpan>[
                        if (!isSummaryHidden)
                          TextSpan(
                            text: ' kkal',
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontSize: 15.5,
                              color: const Color(0xFFE3F4EA),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    macroLine,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: const Color(0xFFE3F4EA),
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: <Widget>[
                      Expanded(
                        flex: 3,
                        child: InkWell(
                          onTap: onScanTap,
                          borderRadius: BorderRadius.circular(999),
                          child: Container(
                            height: 44,
                            decoration: BoxDecoration(
                              gradient: AppGradients.warmLimeMintCta,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: <Widget>[
                                SeporseeIcons.camera(
                                  size: 20,
                                  strokeColor: AppColors.textInk,
                                  fillColor: AppColors.surface,
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    'Pindai Foto',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                                      color: AppColors.textInk,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                    ),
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
                            height: 44,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.32),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: <Widget>[
                                SeporseeIcons.gallery(
                                  size: 20,
                                  strokeColor: Colors.white,
                                  duotoneFill: false,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    'Galeri',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                                      color: Colors.white,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                    ),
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
            ),
          ],
        ),
      ),
    );
  }
}

final class _HeroBotanicalRingsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final ringPaint = Paint()
      ..color = AppColors.freshLime.withValues(alpha: 0.14)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 16;
    canvas.drawCircle(Offset(size.width * 0.87, size.height * 0.69), 82, ringPaint);

    final orbPaint = Paint()
      ..color = AppColors.freshLime.withValues(alpha: 0.10)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(size.width * 0.93, size.height * 0.21), 54, orbPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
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
                fontSize: 14.5,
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
                      fontSize: 12.5,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Container(
                  width: 24,
                  height: 24,
                  decoration: const BoxDecoration(
                    color: AppColors.mintControlFill,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: SeporseeIcons.chevronRight(
                      size: 16,
                      color: AppColors.textInk,
                    ),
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
  const _WeeklyEnergyTrendCard({required this.trend});

  final List<HomeDayTotals> trend;

  String _weekdayShort(String isoDate) {
    const names = <String>['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
    final date = DateTime.tryParse(isoDate);
    return date == null ? '-' : names[date.weekday - 1];
  }

  String _formatKcal(double value) => value.round().toString().replaceAllMapped(
    RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
    (match) => '${match[1]}.',
  );

  @override
  Widget build(BuildContext context) {
    final values = [
      for (final day in trend)
        if (day.energyEntryCount > 0) day.energyKcal else null,
    ];
    final hasEnergyData = values.any((value) => value != null);
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Tren energi mingguan',
                  style: textTheme.titleMedium?.copyWith(
                    color: AppColors.textInk,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text('7 hari \u00B7 kkal', style: textTheme.bodySmall),
            ],
          ),
          const SizedBox(height: 12),
          if (hasEnergyData)
            SizedBox(
              height: 84,
              child: CustomPaint(painter: _WeeklyTrendChartPainter(values)),
            )
          else
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Text('Belum ada data', textAlign: TextAlign.center),
            ),
          if (trend.isNotEmpty)
            Row(
              children: [
                for (var index = 0; index < trend.length; index++)
                  Expanded(
                    child: Semantics(
                      label: values[index] == null
                          ? '${trend[index].date}: belum ada data energi'
                          : '${trend[index].date}: ${_formatKcal(values[index]!)} kkal',
                      excludeSemantics: true,
                      child: Column(
                        children: [
                          Text(_weekdayShort(trend[index].date), style: textTheme.bodySmall),
                          Text(
                            values[index] == null ? '-' : _formatKcal(values[index]!),
                            style: textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
                            textAlign: TextAlign.center,
                          ),
                        ],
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

class _WeeklyTrendChartPainter extends CustomPainter {
  const _WeeklyTrendChartPainter(this.values);

  final List<double?> values;

  @override
  void paint(Canvas canvas, Size size) {
    final maximum = values.whereType<double>().fold(1.0, math.max);
    final paint = Paint()
      ..color = AppColors.actionGreen
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    Offset? previous;
    for (var index = 0; index < values.length; index++) {
      final value = values[index];
      if (value == null) {
        previous = null;
        continue;
      }
      final point = Offset(
        size.width * (index + 0.5) / values.length,
        size.height - 6 - (size.height - 14) * (value / maximum),
      );
      if (previous != null) canvas.drawLine(previous, point, paint);
      canvas.drawCircle(point, 4, paint);
      previous = point;
    }
  }

  @override
  bool shouldRepaint(covariant _WeeklyTrendChartPainter oldDelegate) =>
      oldDelegate.values != values;
}

class _RecentMealCard extends StatelessWidget {
  const _RecentMealCard({
    required this.onTap,
    this.entry,
    this.title = 'Nasi Ayam Goreng & Tumis',
    this.subtitle = '12:05 WIB · Estimasi ~540 kkal',
  });

  final VoidCallback onTap;
  final JournalEntry? entry;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    Widget thumbnail = FlatFoodIllustration(
      title: title,
      seed: entry?.id ?? title,
      size: 48,
      borderRadius: 14,
    );

    if (entry != null && entry!.hasActiveServerMedia && entry!.mediaId != null) {
      thumbnail = Consumer(
        builder: (context, ref, _) {
          final bytes = ref.watch(privateMediaBytesProvider(entry!.mediaId!)).asData?.value;
          if (bytes != null && bytes.isNotEmpty) {
            return ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.memory(
                bytes,
                width: 48,
                height: 48,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => FlatFoodIllustration(
                  title: title,
                  seed: entry!.id,
                  size: 48,
                  borderRadius: 14,
                ),
              ),
            );
          }
          return FlatFoodIllustration(
            title: title,
            seed: entry!.id,
            size: 48,
            borderRadius: 14,
          );
        },
      );
    }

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
            thumbnail,
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: AppColors.textInk,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textMuted,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
            SeporseeIcons.chevronRight(
              size: 20,
              color: AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}
