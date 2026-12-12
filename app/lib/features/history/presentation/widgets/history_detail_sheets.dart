import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/flat_food_illustration.dart';
import '../../domain/entities/journal_entry.dart';
import '../providers/history_providers.dart';

/// Menampilkan pratinjau foto makanan yang diperbesar saat thumbnail diketuk.
Future<void> showJournalPhotoZoomDialog(
  BuildContext context, {
  required JournalEntry entry,
}) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => Dialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    entry.title,
                    style: Theme.of(dialogContext).textTheme.titleMedium?.copyWith(
                      color: AppColors.textInk,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  icon: const Icon(Icons.close_rounded, color: AppColors.textMuted),
                  tooltip: 'Tutup pratinjau foto',
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: _ZoomableJournalImage(entry: entry),
            ),
            if (entry.mediaState == JournalMediaState.expired ||
                entry.mediaState == JournalMediaState.deleted) ...<Widget>[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF6DF),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFF3E2B3)),
                ),
                child: Text(
                  entry.mediaState == JournalMediaState.expired
                      ? 'Foto di server sudah melewati batas retensi 10 hari. Data gizi tetap tersimpan.'
                      : 'Foto di server telah dihapus. Data gizi tetap tersimpan.',
                  textAlign: TextAlign.center,
                  style: Theme.of(dialogContext).textTheme.bodySmall?.copyWith(
                    color: AppColors.warning,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Text(
              entry.portionSummary,
              textAlign: TextAlign.center,
              style: Theme.of(dialogContext).textTheme.bodyMedium?.copyWith(
                color: AppColors.textMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

final class _ZoomableJournalImage extends StatelessWidget {
  const _ZoomableJournalImage({required this.entry});

  final JournalEntry entry;

  @override
  Widget build(BuildContext context) {
    Widget fallback() => FlatFoodIllustration(
      title: entry.title,
      seed: entry.id,
      width: double.infinity,
      height: 200,
      borderRadius: 18,
    );

    if (!entry.hasActiveServerMedia) {
      return fallback();
    }

    var hasProviderScope = true;
    try {
      ProviderScope.containerOf(context, listen: false);
    } catch (_) {
      hasProviderScope = false;
    }
    if (!hasProviderScope) {
      return fallback();
    }

    return Consumer(
      builder: (context, ref, _) {
        final bytesAsync = ref.watch(privateMediaBytesProvider(entry.mediaId!));
        final bytes = bytesAsync.asData?.value;
        if (bytes != null && bytes.isNotEmpty) {
          return Image.memory(
            bytes,
            height: 220,
            width: double.infinity,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => fallback(),
          );
        }
        return fallback();
      },
    );
  }
}
