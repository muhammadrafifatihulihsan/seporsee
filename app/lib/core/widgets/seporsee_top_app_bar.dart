import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'seporsee_brand_mark.dart';

/// Bilah atas merek `seporsee` yang tetap terpasang di puncak seluruh tab navigasi utama.
///
/// Tidak ikut bergulir saat konten layar digulirkan sehingga identitas aplikasi
/// selalu konsisten dan mudah diakses di Beranda, Asisten, Pindai, Riwayat, dan Profil.
final class SeporseeTopAppBar extends StatelessWidget implements PreferredSizeWidget {
  /// Membuat [SeporseeTopAppBar] dengan opsional [trailing] aksi di sisi kanan.
  const SeporseeTopAppBar({
    super.key,
    this.trailing,
    this.maxContentWidth = 440,
  });

  /// Widget aksi opsional di sisi kanan bilah atas.
  final Widget? trailing;

  /// Lebar maksimum konten agar sejajar dengan isi layar di bawahnya.
  final double maxContentWidth;

  @override
  Size get preferredSize => const Size.fromHeight(56);

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.canvas,
      surfaceTintColor: Colors.transparent,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.canvas,
          border: Border(
            bottom: BorderSide(color: AppColors.borderSubtle, width: 1),
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: SizedBox(
            height: 55,
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxContentWidth),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: <Widget>[
                      const SeporseeHorizontalLockup(
                        semanticLabel: 'seporsee',
                        iconSize: 30,
                        wordmarkWidth: 98,
                        spacing: 8,
                      ),
                      const Spacer(),
                      ?trailing,
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
