import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../core/error/result.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/flat_food_illustration.dart';
import '../../../../core/widgets/seporsee_bottom_nav_bar.dart';
import '../../../../core/widgets/seporsee_refresh_indicator.dart';
import '../../../../core/widgets/seporsee_skeleton.dart';
import '../../../../core/widgets/seporsee_top_app_bar.dart';
import '../../domain/entities/journal_entry.dart';
import '../providers/history_providers.dart';
import '../widgets/history_detail_sheets.dart';

/// Layar Riwayat Jurnal makanan (Desain 16) dengan linimasa, pagination kursor,
/// edit waktu makan, hapus sementara dengan Urungkan (5 menit), hapus permanen,
/// serta foto privat berotorisasi.
final class HistoryScreen extends ConsumerWidget {
  /// Membuat [HistoryScreen].
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyAsync = ref.watch(historyControllerProvider);

    return Scaffold(
      backgroundColor: AppColors.canvas,
      extendBody: true,
      appBar: const SeporseeTopAppBar(),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: historyAsync.when(
            loading: () => const HistorySkeletonView(),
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
                      onPressed: () => ref.invalidate(historyControllerProvider),
                      child: const Text('Coba lagi'),
                    ),
                  ],
                ),
              ),
            ),
            data: (viewState) => _HistoryTimelineBody(viewState: viewState),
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
      case SeporseeNavTab.assistant:
        context.go(AppRoutes.assistant);
      case SeporseeNavTab.scan:
        context.go(AppRoutes.scan);
      case SeporseeNavTab.history:
        break;
      case SeporseeNavTab.profile:
        context.go(AppRoutes.profile);
    }
  }
}

final class _HistoryTimelineBody extends ConsumerWidget {
  const _HistoryTimelineBody({required this.viewState});

  final HistoryViewState viewState;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final grouped = <String, List<JournalEntry>>{};
    for (final entry in viewState.entries) {
      grouped.putIfAbsent(entry.dateGroupLabel, () => <JournalEntry>[]).add(entry);
    }

    return SeporseeRefreshWrapper(
      onRefresh: () => ref.read(historyControllerProvider.notifier).refresh(),
      child: ListView(
        scrollCacheExtent: const ScrollCacheExtent.pixels(600),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          20,
          12,
          20,
          SeporseeBottomNavBar.scrollBottomPadding(context),
        ),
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
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 20),
          if (viewState.entries.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.borderSubtle),
              ),
              child: Column(
                children: <Widget>[
                  const Icon(Icons.book_outlined, color: AppColors.primaryGreen, size: 36),
                  const SizedBox(height: 10),
                  Text(
                    'Belum ada catatan jurnal',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textInk,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Pindai hidangan atau label kemasan lalu simpan untuk mencatat asupan harianmu.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            )
          else ...<Widget>[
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
            if (viewState.hasMore)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: OutlinedButton(
                  onPressed: viewState.isLoadingMore
                      ? null
                      : () async {
                          final error = await ref
                              .read(historyControllerProvider.notifier)
                              .loadMore();
                          if (error != null && context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(error.message),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          }
                        },
                  child: viewState.isLoadingMore
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Muat riwayat lebih lama'),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

enum _EntryMenuAction { editMealType, removeTemp, deletePhoto, deletePermanent }

final class _TimelineEntryRow extends ConsumerWidget {
  const _TimelineEntryRow({
    required this.entry,
    required this.isFirstInGroup,
    required this.hasNextInGroup,
  });

  final JournalEntry entry;
  final bool isFirstInGroup;
  final bool hasNextInGroup;

  Future<void> _handleMenu(BuildContext context, WidgetRef ref, _EntryMenuAction action) async {
    final controller = ref.read(historyControllerProvider.notifier);
    switch (action) {
      case _EntryMenuAction.editMealType:
        final selected = await showDialog<JournalMealType>(
          context: context,
          builder: (dialogContext) => SimpleDialog(
            title: const Text('Ubah waktu makan'),
            children: <Widget>[
              for (final type in JournalMealType.values)
                SimpleDialogOption(
                  onPressed: () => Navigator.of(dialogContext).pop(type),
                  child: Text(type.label),
                ),
            ],
          ),
        );
        if (selected == null || !context.mounted) return;
        final err = await controller.updateMealType(entry: entry, mealType: selected);
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(err?.message ?? 'Waktu makan diubah ke ${selected.label}.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      case _EntryMenuAction.removeTemp:
        final result = await controller.removeTemporarily(entry);
        if (!context.mounted) return;
        switch (result) {
          case Success<JournalEntry>(:final value):
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(
                  content: Text('${entry.title} dihapus dari riwayat.'),
                  behavior: SnackBarBehavior.floating,
                  action: SnackBarAction(
                    label: 'Urungkan',
                    onPressed: () {
                      unawaited(controller.restoreEntry(value));
                    },
                  ),
                ),
              );
          case Failure<JournalEntry>(:final exception):
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(exception.message), behavior: SnackBarBehavior.floating),
            );
        }
      case _EntryMenuAction.deletePhoto:
        final err = await controller.deleteEntryMedia(entry);
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(err?.message ?? 'Foto server dihapus. Data gizi tetap tersimpan.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      case _EntryMenuAction.deletePermanent:
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Hapus permanen catatan?'),
            content: Text(
              'Catatan "${entry.title}" beserta fotonya di server akan dihapus permanen dan tidak dapat dipulihkan.',
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Batal'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('Hapus Permanen'),
              ),
            ],
          ),
        );
        if (confirmed != true || !context.mounted) return;
        final err = await controller.deletePermanently(entry);
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(err?.message ?? 'Catatan jurnal dihapus permanen.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ringColor = entry.isToday ? AppColors.freshMint : const Color(0xFFC3DACB);
    final nodeFill = isFirstInGroup && entry.isToday ? AppColors.limeMist : AppColors.surface;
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
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: <Widget>[
                                  Flexible(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: entry.mealType == JournalMealType.snack
                                            ? AppColors.softMint
                                            : AppColors.limeMist,
                                        borderRadius: BorderRadius.circular(11),
                                      ),
                                      child: Text(
                                        entry.mealType.label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.actionGreen,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    entry.timeLabel,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 7),
                              Row(
                                children: <Widget>[
                                  Expanded(
                                    child: Text(
                                      entry.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textInk,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  PopupMenuButton<_EntryMenuAction>(
                                    padding: EdgeInsets.zero,
                                    tooltip: 'Aksi catatan',
                                    onSelected: (action) =>
                                        unawaited(_handleMenu(context, ref, action)),
                                    itemBuilder: (context) => <PopupMenuEntry<_EntryMenuAction>>[
                                      const PopupMenuItem<_EntryMenuAction>(
                                        value: _EntryMenuAction.editMealType,
                                        child: Text('Ubah waktu makan'),
                                      ),
                                      const PopupMenuItem<_EntryMenuAction>(
                                        value: _EntryMenuAction.removeTemp,
                                        child: Text('Hapus sementara (bisa Urungkan)'),
                                      ),
                                      if (entry.hasActiveServerMedia)
                                        const PopupMenuItem<_EntryMenuAction>(
                                          value: _EntryMenuAction.deletePhoto,
                                          child: Text('Hapus foto di server'),
                                        ),
                                      const PopupMenuItem<_EntryMenuAction>(
                                        value: _EntryMenuAction.deletePermanent,
                                        child: Text(
                                          'Hapus permanen',
                                          style: TextStyle(color: AppColors.danger),
                                        ),
                                      ),
                                    ],
                                    child: const Icon(
                                      Icons.more_vert_rounded,
                                      size: 18,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                entry.portionSummary,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12.5,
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
                              final router = GoRouter.maybeOf(context);
                              if (router != null) {
                                context.go(
                                  Uri(
                                    path: AppRoutes.assistant,
                                    queryParameters: <String, String>{
                                      'journalEntryId': entry.id,
                                      'title': entry.title,
                                    },
                                  ).toString(),
                                );
                                return;
                              }
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Membuka Asisten AI untuk ${entry.title}.'),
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

final class _ClickableFoodThumbnail extends ConsumerWidget {
  const _ClickableFoodThumbnail({
    required this.entry,
    required this.onTap,
  });

  final JournalEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Widget fallbackIllustration() => FlatFoodIllustration(
      title: entry.title,
      seed: entry.id,
      size: 72,
      borderRadius: 14,
    );

    Widget imageWidget = fallbackIllustration();

    if (entry.hasActiveServerMedia && entry.mediaId != null) {
      final bytesAsync = ref.watch(privateMediaBytesProvider(entry.mediaId!));
      final bytes = bytesAsync.asData?.value;
      if (bytes != null && bytes.isNotEmpty) {
        imageWidget = Image.memory(
          bytes,
          width: 72,
          height: 72,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => fallbackIllustration(),
        );
      }
    }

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
                color: AppColors.canvas,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.navBorder),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: imageWidget,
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
