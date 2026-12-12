import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Kontainer efek kilau (*shimmer*) lembut bernuansa mint-alabaster untuk skeleton loading.
///
/// Otomatis menggunakan warna statis tanpa animasi apabila pengguna mengaktifkan
/// pengaturan pengurangan gerak sistem (`disableAnimations`).
final class SeporseeShimmer extends StatefulWidget {
  /// Membuat [SeporseeShimmer] membungkus susunan [child] tulang skeleton.
  const SeporseeShimmer({
    super.key,
    required this.child,
  });

  /// Susunan blok [SkeletonBox] yang diberi efek kilau.
  final Widget child;

  @override
  State<SeporseeShimmer> createState() => _SeporseeShimmerState();
}

final class _SeporseeShimmerState extends State<SeporseeShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1350),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (disableAnimations) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return ExcludeSemantics(child: widget.child);
    }

    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _controller,
        child: widget.child,
        builder: (context, child) {
          final slide = _controller.value * 2.4 - 0.7;
          return ShaderMask(
            blendMode: BlendMode.srcATop,
            shaderCallback: (bounds) {
              return LinearGradient(
                begin: Alignment(-1.0 + slide, -0.2),
                end: Alignment(0.2 + slide, 0.2),
                colors: const <Color>[
                  Color(0x00FFFFFF),
                  Color(0x88FFFFFF),
                  Color(0x00FFFFFF),
                ],
                stops: const <double>[0.1, 0.5, 0.9],
              ).createShader(bounds);
            },
            child: child,
          );
        },
      ),
    );
  }
}

/// Satu blok kerangka skeleton berbentuk persegi panjang tumpul atau lingkaran.
final class SkeletonBox extends StatelessWidget {
  /// Membuat [SkeletonBox] dengan ukuran [width] x [height] dan sudut [radius].
  const SkeletonBox({
    super.key,
    this.width,
    required this.height,
    this.radius = 12,
    this.isCircle = false,
    this.color = const Color(0xFFE3EFE8),
  });

  /// Lebar blok (opsional; mengikuti parent bila `null`).
  final double? width;

  /// Tinggi blok.
  final double height;

  /// Radius sudut blok bila bukan lingkaran.
  final double radius;

  /// Menjadikan blok berbentuk lingkaran penuh.
  final bool isCircle;

  /// Warna dasar blok skeleton.
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color,
        shape: isCircle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: isCircle ? null : BorderRadius.circular(radius),
      ),
    );
  }
}

/// Skeleton loading untuk layar Beranda (`10-beranda`) agar tidak melompat dari data dummy.
final class HomeSkeletonView extends StatelessWidget {
  /// Membuat [HomeSkeletonView].
  const HomeSkeletonView({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Memuat ringkasan beranda',
      child: SeporseeShimmer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            // Kartu hero gizi
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFFD5E9DE),
                borderRadius: BorderRadius.circular(26),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  SkeletonBox(width: 150, height: 14, radius: 7, color: Color(0xFFC1DFCF)),
                  SizedBox(height: 14),
                  SkeletonBox(width: 170, height: 34, radius: 10, color: Color(0xFFC1DFCF)),
                  SizedBox(height: 10),
                  SkeletonBox(width: 240, height: 14, radius: 7, color: Color(0xFFC1DFCF)),
                  SizedBox(height: 20),
                  Row(
                    children: <Widget>[
                      Expanded(
                        flex: 3,
                        child: SkeletonBox(height: 44, radius: 999, color: Color(0xFFB7DAC7)),
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: SkeletonBox(height: 44, radius: 999, color: Color(0xFFC1DFCF)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            // 2 kartu pintasan
            const Row(
              children: <Widget>[
                Expanded(child: _SkeletonShortcutCard()),
                SizedBox(width: 12),
                Expanded(child: _SkeletonShortcutCard()),
              ],
            ),
            const SizedBox(height: 12),
            // Kartu grafik tren mingguan
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppColors.borderSubtle),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      SkeletonBox(width: 150, height: 16, radius: 8),
                      SkeletonBox(width: 68, height: 26, radius: 999),
                    ],
                  ),
                  SizedBox(height: 18),
                  SkeletonBox(height: 92, radius: 16),
                  SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      SkeletonBox(width: 24, height: 10, radius: 5),
                      SkeletonBox(width: 24, height: 10, radius: 5),
                      SkeletonBox(width: 24, height: 10, radius: 5),
                      SkeletonBox(width: 24, height: 10, radius: 5),
                      SkeletonBox(width: 24, height: 10, radius: 5),
                      SkeletonBox(width: 24, height: 10, radius: 5),
                      SkeletonBox(width: 24, height: 10, radius: 5),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            // Kartu entri terbaru
            for (var i = 0; i < 2; i++) ...<Widget>[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: const Row(
                  children: <Widget>[
                    SkeletonBox(width: 44, height: 44, radius: 14),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          SkeletonBox(width: 160, height: 15, radius: 7),
                          SizedBox(height: 8),
                          SkeletonBox(width: 110, height: 12, radius: 6),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
          ],
        ),
      ),
    );
  }
}

final class _SkeletonShortcutCard extends StatelessWidget {
  const _SkeletonShortcutCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SkeletonBox(width: 38, height: 38, radius: 12),
          SizedBox(height: 12),
          SkeletonBox(width: 112, height: 14, radius: 7),
          SizedBox(height: 6),
          SkeletonBox(width: 88, height: 11, radius: 5),
        ],
      ),
    );
  }
}

/// Skeleton loading untuk layar Riwayat Jurnal (`16-riwayat-jurnal`).
final class HistorySkeletonView extends StatelessWidget {
  /// Membuat [HistorySkeletonView].
  const HistorySkeletonView({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Memuat riwayat jurnal',
      child: SeporseeShimmer(
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          children: <Widget>[
            const Align(
              alignment: Alignment.centerLeft,
              child: SkeletonBox(width: 170, height: 24, radius: 8),
            ),
            const SizedBox(height: 8),
            const Align(
              alignment: Alignment.centerLeft,
              child: SkeletonBox(width: 260, height: 13, radius: 6),
            ),
            const SizedBox(height: 22),
            const Align(
              alignment: Alignment.centerLeft,
              child: SkeletonBox(width: 150, height: 14, radius: 6),
            ),
            const SizedBox(height: 14),
            for (var i = 0; i < 3; i++) ...<Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Padding(
                    padding: EdgeInsets.only(top: 16, right: 10),
                    child: SkeletonBox(width: 18, height: 18, isCircle: true),
                  ),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: AppColors.borderSubtle),
                      ),
                      child: const Row(
                        children: <Widget>[
                          SkeletonBox(width: 68, height: 68, radius: 16),
                          SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                SkeletonBox(width: 78, height: 18, radius: 999),
                                SizedBox(height: 8),
                                SkeletonBox(width: 150, height: 15, radius: 7),
                                SizedBox(height: 6),
                                SkeletonBox(width: 115, height: 12, radius: 6),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
            ],
          ],
        ),
      ),
    );
  }
}

/// Skeleton loading untuk layar Profil Saya (`17-profil`).
final class ProfileSkeletonView extends StatelessWidget {
  /// Membuat [ProfileSkeletonView].
  const ProfileSkeletonView({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Memuat profil pengguna',
      child: SeporseeShimmer(
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const Align(
                alignment: Alignment.centerLeft,
                child: SkeletonBox(width: 132, height: 24, radius: 8),
              ),
              const SizedBox(height: 14),
              // Kartu identitas + avatar
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: const Row(
                  children: <Widget>[
                    SkeletonBox(width: 56, height: 56, isCircle: true),
                    SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          SkeletonBox(width: 130, height: 17, radius: 8),
                          SizedBox(height: 8),
                          SkeletonBox(width: 175, height: 13, radius: 6),
                        ],
                      ),
                    ),
                    SkeletonBox(width: 54, height: 32, radius: 999),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // Kartu alergi & preferensi
              for (var i = 0; i < 2; i++) ...<Widget>[
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: AppColors.borderSubtle),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          SkeletonBox(width: 140, height: 16, radius: 8),
                          SkeletonBox(width: 56, height: 14, radius: 7),
                        ],
                      ),
                      SizedBox(height: 14),
                      Row(
                        children: <Widget>[
                          SkeletonBox(width: 88, height: 28, radius: 999),
                          SizedBox(width: 8),
                          SkeletonBox(width: 102, height: 28, radius: 999),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
              // 4 menu profil
              for (var i = 0; i < 4; i++) ...<Widget>[
                Container(
                  height: 54,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.borderSubtle),
                  ),
                  child: const Row(
                    children: <Widget>[
                      SkeletonBox(width: 22, height: 22, radius: 7),
                      SizedBox(width: 12),
                      SkeletonBox(width: 170, height: 14, radius: 7),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Skeleton loading untuk daftar pesan Asisten Gizi AI (`11-asisten`).
final class AssistantSkeletonView extends StatelessWidget {
  /// Membuat [AssistantSkeletonView].
  const AssistantSkeletonView({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Memuat percakapan asisten',
      child: SeporseeShimmer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const Align(
              alignment: Alignment.centerRight,
              child: SkeletonBox(width: 220, height: 52, radius: 18),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppColors.borderSubtle),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  SkeletonBox(width: 140, height: 16, radius: 8),
                  SizedBox(height: 12),
                  SkeletonBox(height: 13, radius: 6),
                  SizedBox(height: 8),
                  SkeletonBox(height: 13, radius: 6),
                  SizedBox(height: 8),
                  SkeletonBox(width: 210, height: 13, radius: 6),
                  SizedBox(height: 14),
                  Row(
                    children: <Widget>[
                      SkeletonBox(width: 108, height: 34, radius: 999),
                      SizedBox(width: 8),
                      SkeletonBox(width: 108, height: 34, radius: 999),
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
