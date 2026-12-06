import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/seporsee_bottom_nav_bar.dart';
import '../../domain/entities/journal_entry.dart';
import '../providers/history_providers.dart';
import '../widgets/history_detail_sheets.dart';

/// Layar Riwayat Jurnal makanan (Desain 16) dengan linimasa dan foto makanan interaktif.
final class HistoryScreen extends ConsumerWidget {
  /// Membuat [HistoryScreen].
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entriesAsync = ref.watch(journalEntriesProvider);

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: entriesAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(color: AppColors.primaryGreen),
              ),
              error: (error, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        'Gagal memuat riwayat jurnal',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              color: AppColors.textInk,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 8),
                      FilledButton(
                        onPressed: () => ref.invalidate(journalEntriesProvider),
                        child: const Text('Coba lagi'),
                      ),
                    ],
                  ),
                ),
              ),
              data: (entries) => _HistoryTimelineBody(entries: entries),
            ),
          ),
        ),
      ),
      bottomNavigationBar: SeporseeBottomNavBar(
        activeTab: SeporseeNavTab.history,
        onTabSelected: (tab) => _handleNavTap(context, tab),
      ),
    );
  }

  void _handleNavTap(BuildContext context, SeporseeNavTab tab) {
    switch (tab) {
      case SeporseeNavTab.home:
        context.go(AppRoutes.home);
      case SeporseeNavTab.profile:
        context.go(AppRoutes.profile);
      case SeporseeNavTab.history:
        break;
      case SeporseeNavTab.assistant:
      case SeporseeNavTab.scan:
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Halaman ${tab.label} sedang disiapkan.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }
}

final class _HistoryTimelineBody extends StatelessWidget {
  const _HistoryTimelineBody({required this.entries});

  final List<JournalEntry> entries;

  @override
  Widget build(BuildContext context) {
    final grouped = <String, List<JournalEntry>>{};
    for (final entry in entries) {
      grouped.putIfAbsent(entry.dateGroupLabel, () => <JournalEntry>[]).add(entry);
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      children: <Widget>[
        Text(
          'Riwayat Jurnal',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: AppColors.textInk,
                fontSize: 24,
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: 4),
        Text(
          'Ketuk foto untuk memperbesar atau buka hasil analisis',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.textMuted,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
        ),
        const SizedBox(height: 20),
        for (final group in grouped.entries) ...<Widget>[
          Text(
            group.key,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: AppColors.textMuted,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 12),
          for (int i = 0; i < group.value.length; i++)
            _TimelineEntryRow(
              entry: group.value[i],
              isFirstInGroup: i == 0,
              hasNextInGroup: i < group.value.length - 1,
            ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

final class _TimelineEntryRow extends StatelessWidget {
  const _TimelineEntryRow({
    required this.entry,
    required this.isFirstInGroup,
    required this.hasNextInGroup,
  });

  final JournalEntry entry;
  final bool isFirstInGroup;
  final bool hasNextInGroup;

  @override
  Widget build(BuildContext context) {
    final ringColor = entry.isToday ? AppColors.freshMint : const Color(0xFFC3DACB);
    final nodeFill =
        isFirstInGroup && entry.isToday ? AppColors.limeMist : AppColors.surface;
    final dotColor = entry.isToday ? AppColors.actionGreen : AppColors.textMuted;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SizedBox(
              width: 24,
              child: Column(
                children: <Widget>[
                  const SizedBox(height: 15),
                  Container(
                    width: 19,
                    height: 19,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: nodeFill,
                      border: Border.all(color: ringColor, width: 1.5),
                    ),
                    child: Center(
                      child: Container(
                        width: 7.6,
                        height: 7.6,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: dotColor,
                        ),
                      ),
                    ),
                  ),
                  if (hasNextInGroup)
                    Expanded(
                      child: Container(
                        width: 2.5,
                        margin: const EdgeInsets.only(top: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFC3DACB),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        _ClickableFoodThumbnail(
                          entry: entry,
                          onTap: () => showJournalPhotoZoomDialog(
                            context,
                            entry: entry,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  Container(
                                    height: 21,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: entry.mealType == JournalMealType.snack
                                          ? AppColors.softMint
                                          : AppColors.limeMist,
                                      borderRadius: BorderRadius.circular(10.5),
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      entry.mealType.label,
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.actionGreen,
                                      ),
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    entry.timeLabel,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 7),
                              Text(
                                entry.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textInk,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                entry.portionSummary,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: <Widget>[
                        Expanded(
                          flex: 15,
                          child: InkWell(
                            onTap: () => showJournalAnalysisSheet(
                              context,
                              entry: entry,
                            ),
                            borderRadius: BorderRadius.circular(17),
                            child: Container(
                              height: 34,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(17),
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: <Color>[
                                    AppColors.softCardStart,
                                    AppColors.softCardEnd,
                                  ],
                                ),
                                border: Border.all(color: AppColors.avatarRing),
                              ),
                              alignment: Alignment.center,
                              child: const Text(
                                'Lihat hasil analisis',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textInk,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 13,
                          child: InkWell(
                            onTap: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Membuka Asisten AI untuk ${entry.title}.',
                                  ),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            },
                            borderRadius: BorderRadius.circular(17),
                            child: Container(
                              height: 34,
                              decoration: BoxDecoration(
                                color: AppColors.canvas,
                                borderRadius: BorderRadius.circular(17),
                                border: Border.all(color: AppColors.navBorder),
                              ),
                              alignment: Alignment.center,
                              child: const Text(
                                'Tanya AI',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.actionGreen,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

final class _ClickableFoodThumbnail extends StatelessWidget {
  const _ClickableFoodThumbnail({
    required this.entry,
    required this.onTap,
  });

  final JournalEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bgColor = entry.mealType == JournalMealType.snack
        ? AppColors.softMint
        : const Color(0xFFF4F1EA);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        width: 72,
        height: 72,
        child: Stack(
          children: <Widget>[
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.navBorder),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.asset(
                  entry.photoAssetPath,
                  width: 72,
                  height: 72,
                  fit: BoxFit.cover,
                ),
              ),
            ),
            Positioned(
              right: 2,
              bottom: 2,
              child: Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.textInk.withValues(alpha: 0.78),
                  border: Border.all(color: AppColors.surface, width: 1.2),
                ),
                child: const Icon(
                  Icons.open_in_full_rounded,
                  size: 11,
                  color: AppColors.surface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
