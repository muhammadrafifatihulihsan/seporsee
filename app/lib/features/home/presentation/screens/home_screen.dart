import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../app/router/app_router.dart';
import '../../../../core/network/network_providers.dart';
import '../../../../core/permissions/app_permissions_service.dart';
import '../../../../core/permissions/app_permissions_sheet.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_gradients.dart';
import '../../../../core/widgets/flat_food_illustration.dart';
import '../../../../core/widgets/seporsee_bottom_nav_bar.dart';
import '../../../../core/widgets/seporsee_feedback.dart';
import '../../../../core/widgets/seporsee_icons.dart';
import '../../../../core/widgets/seporsee_refresh_indicator.dart';
import '../../../../core/widgets/seporsee_skeleton.dart';
import '../../../../core/widgets/seporsee_top_app_bar.dart';
import '../../../history/domain/entities/journal_entry.dart';
import '../../../history/presentation/providers/history_providers.dart';
import '../../../history/presentation/widgets/history_detail_sheets.dart';
import '../../../scan/domain/entities/scan_models.dart';
import '../../../scan/presentation/providers/scan_providers.dart';
import '../../../scan/presentation/widgets/scan_gate_dialog.dart';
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
    final permService = container.read(appPermissionsServiceProvider);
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
      final analyzer = container.read(onDeviceScanAnalyzerProvider);
      final foodFuture = analyzer.checkFoodEligibility(imagePath: picked.path);
      final labelFuture = analyzer.checkNutritionLabelEligibility(imagePath: picked.path);
      final foodGate = await foodFuture;
      final labelGate = await labelFuture;
      if (!mounted) return;

      final isLabelPhoto = !labelGate.skipped && labelGate.isValidLabel;
      final isFoodPhoto = foodGate.isFood;

      if (!isFoodPhoto && !isLabelPhoto) {
        await showScanGateRejectionDialog(
          context,
          kind: ScanGateRejectionKind.notFood,
          detectedLabels: foodGate.detectedLabels,
          customMessage:
              foodGate.errorMessage ??
              'Foto tidak terdeteksi sebagai makanan/minuman maupun tabel Informasi Nilai Gizi. '
                  'Silakan pilih foto hidangan atau label kemasan yang jelas.',
        );
        return;
      }

      final routeToLabel =
          isLabelPhoto &&
          ((labelGate.parsedLabel?.hasReliableEvidence ?? false) ||
              !isFoodPhoto ||
              foodGate.skipped);
      container
          .read(scanWorkflowProvider.notifier)
          .setCapturedPhoto(
            ScanCapturedPhoto(
              bytes: bytes,
              contentType: lower.endsWith('.png') ? 'image/png' : 'image/jpeg',
              fileName: picked.name,
            ),
            detectedFoodLabels: foodGate.detectedLabels,
            prefilledLabelFromOcr: labelGate.parsedLabel,
          );
      if (!mounted) return;
      unawaited(context.push(routeToLabel ? AppRoutes.scanLabel : AppRoutes.scanConfirm));
    } catch (error) {
      debugPrint('Home gallery scan error: $error');
      if (!mounted) return;
      final allowed = await permService.hasGalleryAccess();
      if (!mounted) return;
      if (!allowed && permService.supportsRuntimePermissions) {
        await showAppPermissionsSheet(context: context, service: permService);
      } else {
        _showFeedback('Gagal memuat foto dari galeri. Coba pilih foto lain.');
      }
    }
  }

  void _showFeedback(String message) {
    showSeporseeToast(context, message);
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
                      onGalleryTap: () => unawaited(_openGalleryScan()),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: _FeatureShortcutCard(
                            icon: SeporseeIcons.assistant(
                              size: 22,
                              strokeColor: AppColors.actionGreen,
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
                            icon: SeporseeIcons.document(size: 22),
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
                          'Belum ada catatan makan hari ini. Ketuk Scan Makanan untuk memulai.',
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
                            onTap: () => showJournalAnalysisSheet(context, entry: entry),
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
                                    'Scan Makanan',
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
    var hasEnergyData = liveTrend == null;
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
      hasEnergyData = best >= 0;
      badgeText = hasEnergyData ? _formatKcal(best) : 'Belum ada data';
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
            height: 112,
            child: Stack(
              children: <Widget>[
                Positioned.fill(
                  child: CustomPaint(
                    painter: _WeeklyTrendChartPainter(
                      energyValues: energyPoints,
                      highlightIndex: highlightIndex.clamp(0, days.length - 1),
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment(
                    hasEnergyData && days.length > 1
                        ? (highlightIndex.clamp(0, days.length - 1) / (days.length - 1)) * 2 - 1
                        : 0.0,
                    -1.0,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 4.5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryDark,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        badgeText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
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
                    fontSize: 12,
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
          AppColors.freshLime.withValues(alpha: 0.50),
          AppColors.softMint.withValues(alpha: 0.02),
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
