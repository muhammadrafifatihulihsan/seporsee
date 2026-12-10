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

/// Menampilkan lembar rincian hasil analisis nutrisi untuk [entry].
Future<void> showJournalAnalysisSheet(
  BuildContext context, {
  required JournalEntry entry,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.borderStrong,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Hasil Analisis',
              style: Theme.of(sheetContext).textTheme.labelLarge?.copyWith(
                color: AppColors.actionGreen,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              entry.title,
              style: Theme.of(sheetContext).textTheme.titleLarge?.copyWith(
                color: AppColors.textInk,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${entry.dateGroupLabel} · ${entry.timeLabel}',
              style: Theme.of(sheetContext).textTheme.bodySmall?.copyWith(
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: <Widget>[
                Expanded(
                  child: _MacroChip(
                    label: 'Energi',
                    value: '${entry.caloriesKcal} kkal',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _MacroChip(
                    label: 'Protein',
                    value: '${entry.proteinGrams} g',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _MacroChip(
                    label: 'Karbo',
                    value: '${entry.carbsGrams} g',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _MacroChip(
                    label: 'Lemak',
                    value: '${entry.fatGrams} g',
                  ),
                ),
              ],
            ),
            if (_extraNutrientLabels(entry).isNotEmpty) ...<Widget>[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  for (final item in _extraNutrientLabels(entry))
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.canvas,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.borderSubtle),
                      ),
                      child: Text(
                        item,
                        style: Theme.of(sheetContext).textTheme.bodySmall?.copyWith(
                          color: AppColors.textInk,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
            ],
            if (entry.mediaState == JournalMediaState.expired ||
                entry.mediaState == JournalMediaState.deleted) ...<Widget>[
              const SizedBox(height: 12),
              Text(
                entry.mediaState == JournalMediaState.expired
                    ? 'Catatan: Foto di server telah kedaluwarsa (>10 hari), tetapi catatan gizi tetap tersedia.'
                    : 'Catatan: Foto di server telah dihapus, tetapi catatan gizi tetap tersedia.',
                style: Theme.of(sheetContext).textTheme.bodySmall?.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
            ],
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.canvas,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.borderSubtle),
              ),
              child: Text(
                entry.aiNote,
                style: Theme.of(sheetContext).textTheme.bodyMedium?.copyWith(
                  color: AppColors.textInk,
                  height: 1.45,
                ),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => Navigator.of(sheetContext).pop(),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primaryGreen,
                foregroundColor: AppColors.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: const Text('Tutup'),
            ),
          ],
        ),
      ),
    ),
  );
}

final class _MacroChip extends StatelessWidget {
  const _MacroChip({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.limeMist,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.softCardBorder),
      ),
      child: Column(
        children: <Widget>[
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: AppColors.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: AppColors.textInk,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

List<String> _extraNutrientLabels(JournalEntry entry) {
  final nutrients = entry.consumedNutrients;
  if (nutrients.isEmpty) return const <String>[];
  final items = <String>[];
  void addIfPresent(String key, String label, String unit) {
    final raw = nutrients[key];
    if (raw != null && raw.trim().isNotEmpty) {
      items.add('$label: $raw $unit');
    }
  }

  addIfPresent('fibreG', 'Serat', 'g');
  addIfPresent('sugarG', 'Gula', 'g');
  addIfPresent('sodiumMg', 'Natrium', 'mg');
  addIfPresent('saturatedFatG', 'Lemak jenuh', 'g');
  addIfPresent('saltG', 'Garam', 'g');
  return items;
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
