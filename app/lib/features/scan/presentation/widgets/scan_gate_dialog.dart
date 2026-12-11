import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_gradients.dart';

/// Jenis penolakan saringan keamanan on-device ML Kit sebelum foto dikirim ke AI.
enum ScanGateRejectionKind {
  /// Mode hidangan: objek pada foto tidak terdeteksi sebagai makanan/minuman.
  notFood,

  /// Mode label gizi: kata kunci Informasi Nilai Gizi tidak ditemukan oleh OCR lokal.
  notNutritionLabel,

  /// Berkas hilang, rusak, atau formatnya tidak bisa didekode.
  unreadablePhoto,

  /// Pemeriksaan di perangkat gagal dijalankan.
  checkUnavailable,
}

/// Menampilkan popup peringatan keamanan on-device agar pengguna memotret ulang
/// foto yang bukan makanan/minuman atau bukan tabel Informasi Nilai Gizi.
Future<void> showScanGateRejectionDialog(
  BuildContext context, {
  required ScanGateRejectionKind kind,
  List<String> detectedLabels = const <String>[],
  String? customMessage,
}) async {
  final (title, message) = switch (kind) {
    ScanGateRejectionKind.notFood => (
      'Makanan atau label belum terdeteksi',
      'Coba foto hidangannya lebih dekat, atau pilih foto yang tulisan kemasannya terlihat jelas.',
    ),
    ScanGateRejectionKind.notNutritionLabel => (
      'Tulisan kemasan belum terbaca',
      'Dekatkan kamera ke tabel nilai gizi atau daftar komposisi, lalu coba lagi.',
    ),
    ScanGateRejectionKind.unreadablePhoto => (
      'Berkas foto tidak bisa dibuka',
      'Coba buka fotonya di Galeri. Jika tetap tidak bisa, pilih foto lain atau ambil foto baru.',
    ),
    ScanGateRejectionKind.checkUnavailable => (
      'Pemeriksaan foto belum berhasil',
      'Coba lagi sebentar. Kamu bisa memotret ulang atau memilih foto dari Galeri.',
    ),
  };

  final visibleLabels = detectedLabels
      .map((label) => label.trim())
      .where((label) => label.isNotEmpty)
      .take(3)
      .toList(growable: false);

  await showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (dialogContext) {
      return AlertDialog(
        key: const Key('scan_gate_rejection_dialog'),
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: AppColors.borderSubtle),
        ),
        contentPadding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.warning.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.warning_amber_rounded,
                color: AppColors.warning,
                size: 30,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(dialogContext).textTheme.titleMedium?.copyWith(
                color: AppColors.textInk,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              customMessage ?? message,
              textAlign: TextAlign.center,
              style: Theme.of(dialogContext).textTheme.bodyMedium?.copyWith(
                color: AppColors.textMuted,
                fontSize: 13.5,
                height: 1.45,
              ),
            ),
            if (visibleLabels.isNotEmpty) ...<Widget>[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.canvas,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: Text(
                  'Terdeteksi di foto: ${visibleLabels.join(', ')}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: AppGradients.warmLimeMintCta,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: AppColors.freshMint.withValues(alpha: 0.45),
                  ),
                ),
                child: FilledButton(
                  key: const Key('scan_gate_retake_button'),
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    foregroundColor: AppColors.textInk,
                    minimumSize: const Size.fromHeight(48),
                    shape: const StadiumBorder(),
                  ),
                  child: const Text(
                    'Coba Lagi',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textInk,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}
