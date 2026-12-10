import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'seporsee_icons.dart';

/// Daftar tab utama pada bilah navigasi bawah seporsee (5 tab ganjil).
enum SeporseeNavTab {
  /// Tab Beranda.
  home('Beranda'),

  /// Tab Asisten Gizi AI.
  assistant('Asisten'),

  /// Tombol tengah Pindai makanan/label gizi.
  scan('Pindai'),

  /// Tab Riwayat jurnal makanan.
  history('Riwayat'),

  /// Tab Profil Saya.
  profile('Profil');

  const SeporseeNavTab(this.label);

  /// Label berbahasa Indonesia untuk tampilan aktif maupun aksesibilitas.
  final String label;
}

/// Bilah navigasi bawah 5 tab bergaya dok mengambang (*organic contour dock*)
/// dengan transisi gradien glow transparan di belakang dok dan tombol tengah
/// Pindai bertema gradien hijau muda Fresh Mint.
///
/// Tab samping yang tidak aktif hanya menampilkan ikon (`22px`), sedangkan tab
/// samping aktif menampilkan pill lembut berisi ikon (`22px`) dan teks label
/// (`11.5px`) dengan ukuran konsisten di seluruh tab tanpa menyusut.
final class SeporseeBottomNavBar extends StatelessWidget {
  /// Membuat [SeporseeBottomNavBar] dengan [activeTab] dan callback [onTabSelected].
  const SeporseeBottomNavBar({
    super.key,
    required this.activeTab,
    required this.onTabSelected,
  });

  /// Tinggi total area dok navigasi mengambang termasuk padding atas-bawah (di luar inset sistem).
  static const double dockHeight = 114.0;

  /// Ruang bawah yang direkomendasikan untuk daftar gulir pada `Scaffold(extendBody: true)`
  /// agar item terakhir tetap dapat digulir melewati dok navigasi mengambang.
  /// Aman dipanggil baik dari dalam maupun dari luar `Scaffold.body`.
  static double scrollBottomPadding(BuildContext context, {double extra = 20}) {
    final bottomPadding = MediaQuery.paddingOf(context).bottom;
    final systemBottom = MediaQuery.viewPaddingOf(context).bottom;
    return math.max(bottomPadding, dockHeight + systemBottom) + extra;
  }

  /// Tab yang sedang aktif saat ini.
  final SeporseeNavTab activeTab;

  /// Dipanggil saat pengguna memilih salah satu tab navigasi.
  final ValueChanged<SeporseeNavTab> onTabSelected;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            AppColors.canvas.withValues(alpha: 0.0),
            AppColors.canvas.withValues(alpha: 0.42),
            AppColors.canvas.withValues(alpha: 0.84),
            AppColors.canvas.withValues(alpha: 0.96),
          ],
          stops: const <double>[0.0, 0.28, 0.64, 1.0],
        ),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1.0,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 16, 14, 10),
              child: SizedBox(
                height: 88,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final totalWidth = constraints.maxWidth;
                    final centerX = totalWidth / 2;
                    // Ruang eksklusif tombol tengah (r=28 + margin 5px kiri & kanan)
                    const centerHalfClearance = 33.0;
                    final leftZoneWidth = (centerX - centerHalfClearance - 6).clamp(80.0, 200.0);
                    final rightZoneWidth = (totalWidth - (centerX + centerHalfClearance) - 6).clamp(
                      80.0,
                      200.0,
                    );

                    return Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.bottomCenter,
                      children: <Widget>[
                        Positioned.fill(
                          child: CustomPaint(
                            painter: _NavDockContourPainter(
                              centerX: centerX,
                              scanActive: activeTab == SeporseeNavTab.scan,
                            ),
                          ),
                        ),
                        // Zona kiri: Beranda & Asisten (teks hanya tampil pada tab aktif)
                        Positioned(
                          left: 6,
                          bottom: 10,
                          width: leftZoneWidth,
                          height: 44,
                          child: _NavSideGroup(
                            firstTab: SeporseeNavTab.home,
                            secondTab: SeporseeNavTab.assistant,
                            activeTab: activeTab,
                            firstIcon: SeporseeIcons.navHome(
                              active: activeTab == SeporseeNavTab.home,
                              size: 25,
                            ),
                            secondIcon: SeporseeIcons.navAssistant(
                              active: activeTab == SeporseeNavTab.assistant,
                              size: 25,
                            ),
                            onTabSelected: onTabSelected,
                          ),
                        ),
                        // Zona kanan: Riwayat & Profil (teks hanya tampil pada tab aktif)
                        Positioned(
                          right: 6,
                          bottom: 10,
                          width: rightZoneWidth,
                          height: 44,
                          child: _NavSideGroup(
                            firstTab: SeporseeNavTab.history,
                            secondTab: SeporseeNavTab.profile,
                            activeTab: activeTab,
                            firstIcon: SeporseeIcons.navHistory(
                              active: activeTab == SeporseeNavTab.history,
                              size: 25,
                            ),
                            secondIcon: SeporseeIcons.navProfile(
                              active: activeTab == SeporseeNavTab.profile,
                              size: 25,
                            ),
                            onTabSelected: onTabSelected,
                          ),
                        ),
                        // Tombol tengah Pindai Fresh Mint menonjol mengikuti kontur kubah dok
                        Positioned(
                          top: 7,
                          left: centerX - 28,
                          child: _CenterScanButton(
                            active: activeTab == SeporseeNavTab.scan,
                            onTap: () => onTabSelected(SeporseeNavTab.scan),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final class _NavSideGroup extends StatelessWidget {
  const _NavSideGroup({
    required this.firstTab,
    required this.secondTab,
    required this.activeTab,
    required this.firstIcon,
    required this.secondIcon,
    required this.onTabSelected,
  });

  final SeporseeNavTab firstTab;
  final SeporseeNavTab secondTab;
  final SeporseeNavTab activeTab;
  final Widget firstIcon;
  final Widget secondIcon;
  final ValueChanged<SeporseeNavTab> onTabSelected;

  @override
  Widget build(BuildContext context) {
    final firstActive = activeTab == firstTab;
    final secondActive = activeTab == secondTab;

    return Row(
      children: <Widget>[
        Expanded(
          flex: firstActive ? 74 : (secondActive ? 26 : 50),
          child: _SideNavItem(
            tab: firstTab,
            active: firstActive,
            onTap: () => onTabSelected(firstTab),
            icon: firstIcon,
          ),
        ),
        Expanded(
          flex: secondActive ? 74 : (firstActive ? 26 : 50),
          child: _SideNavItem(
            tab: secondTab,
            active: secondActive,
            onTap: () => onTabSelected(secondTab),
            icon: secondIcon,
          ),
        ),
      ],
    );
  }
}

final class _SideNavItem extends StatelessWidget {
  const _SideNavItem({
    required this.tab,
    required this.active,
    required this.onTap,
    required this.icon,
  });

  final SeporseeNavTab tab;
  final bool active;
  final VoidCallback onTap;
  final Widget icon;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: active,
      label: tab.label,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(22),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            height: 44,
            padding: active ? const EdgeInsets.symmetric(horizontal: 6) : EdgeInsets.zero,
            decoration: active
                ? BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: <Color>[
                        AppColors.softCardStart,
                        AppColors.softCardEnd,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: AppColors.freshMint.withValues(alpha: 0.45),
                      width: 1.0,
                    ),
                  )
                : const BoxDecoration(
                    borderRadius: BorderRadius.all(Radius.circular(22)),
                  ),
            child: active
                ? MediaQuery.withClampedTextScaling(
                    maxScaleFactor: 1.12,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        SizedBox(
                          width: 25,
                          height: 25,
                          child: Center(child: icon),
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            tab.label,
                            maxLines: 1,
                            softWrap: false,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textInk,
                              height: 1.1,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : Center(
                    child: SizedBox(
                      width: 25,
                      height: 25,
                      child: Center(child: icon),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

final class _CenterScanButton extends StatelessWidget {
  const _CenterScanButton({
    required this.active,
    required this.onTap,
  });

  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: active,
      label: 'Pindai makanan atau label gizi',
      child: Tooltip(
        message: 'Pindai makanan',
        child: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: AppColors.freshMint.withValues(alpha: active ? 0.42 : 0.28),
                blurRadius: active ? 16 : 12,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Material(
            color: Colors.transparent,
            shape: const CircleBorder(),
            child: InkWell(
              onTap: onTap,
              customBorder: const CircleBorder(),
              child: Ink(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: <Color>[
                      Color(0xFFD4E7A4),
                      Color(0xFF8CCBA7),
                      Color(0xFF2F9B76),
                    ],
                    stops: <double>[0.0, 0.48, 1.0],
                  ),
                  border: Border.all(
                    color: active ? AppColors.surface : AppColors.surface.withValues(alpha: 0.8),
                    width: active ? 2.2 : 1.5,
                  ),
                ),
                child: Center(
                  child: SeporseeIcons.navScan(size: 27),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Menggambar siluet kontur luar dok melengkung yang membungkus tombol tengah secara organik
/// tanpa garis batas lurus kaku.
final class _NavDockContourPainter extends CustomPainter {
  const _NavDockContourPainter({
    required this.centerX,
    required this.scanActive,
  });

  final double centerX;
  final bool scanActive;

  @override
  void paint(Canvas canvas, Size size) {
    const topY = 24.0;
    const domeTopY = 2.0;
    final bottomY = size.height;
    const cornerRadius = 32.0;
    final leftShoulder = (centerX - 58).clamp(cornerRadius + 6, centerX);
    final rightShoulder = (centerX + 58).clamp(centerX, size.width - cornerRadius - 6);

    final path = Path()
      ..moveTo(cornerRadius, topY)
      ..lineTo(leftShoulder, topY)
      ..cubicTo(
        leftShoulder + 22,
        topY,
        centerX - 34,
        domeTopY,
        centerX,
        domeTopY,
      )
      ..cubicTo(
        centerX + 34,
        domeTopY,
        rightShoulder - 22,
        topY,
        rightShoulder,
        topY,
      )
      ..lineTo(size.width - cornerRadius, topY)
      ..arcToPoint(
        Offset(size.width, topY + cornerRadius),
        radius: const Radius.circular(cornerRadius),
      )
      ..arcToPoint(
        Offset(size.width - cornerRadius, bottomY),
        radius: const Radius.circular(cornerRadius),
      )
      ..lineTo(cornerRadius, bottomY)
      ..arcToPoint(
        Offset(0, topY + cornerRadius),
        radius: const Radius.circular(cornerRadius),
      )
      ..arcToPoint(
        const Offset(cornerRadius, topY),
        radius: const Radius.circular(cornerRadius),
      )
      ..close();

    // Efek glow halus di belakang dok agar transisi konten yang menyentuh navbar terasa lembut
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.freshMint.withValues(alpha: scanActive ? 0.24 : 0.16)
        ..style = PaintingStyle.fill
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
    );
    canvas.save();
    canvas.translate(0, 4);
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.primaryDark.withValues(alpha: 0.09)
        ..style = PaintingStyle.fill
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
    canvas.restore();

    // Latar dok putih bersih
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.surface
        ..style = PaintingStyle.fill,
    );

    // Garis kontur luar (outer stroke) yang menyatu mulus mengelilingi lekuk kubah tombol tengah
    canvas.drawPath(
      path,
      Paint()
        ..color = scanActive ? AppColors.freshMint : const Color(0xFFC5DFD0)
        ..style = PaintingStyle.stroke
        ..strokeWidth = scanActive ? 1.8 : 1.35,
    );
  }

  @override
  bool shouldRepaint(covariant _NavDockContourPainter oldDelegate) {
    return oldDelegate.centerX != centerX || oldDelegate.scanActive != scanActive;
  }
}
