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

/// Bilah navigasi bawah 5 tab bergaya dok mengambang dengan tombol tengah Scan.
///
/// Mengikuti spesifikasi `Component/Navbar-Odd-5Tab` pada sistem desain SVG:
/// tombol Scan berada di tengah tanpa badge teks (dengan cincin fokus emerald
/// pada halo luar saat aktif), sedangkan tab aktif non-tengah menampilkan ikon
/// dan label di dalam pill lembut bergradien lime-mint tanpa pernah menempel
/// ke tombol Scan tengah.
final class SeporseeBottomNavBar extends StatelessWidget {
  /// Membuat [SeporseeBottomNavBar] dengan [activeTab] dan callback [onTabSelected].
  const SeporseeBottomNavBar({
    super.key,
    required this.activeTab,
    required this.onTabSelected,
  });

  /// Tab yang sedang aktif saat ini.
  final SeporseeNavTab activeTab;

  /// Dipanggil saat pengguna memilih salah satu tab navigasi.
  final ValueChanged<SeporseeNavTab> onTabSelected;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.canvas,
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1.0,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: SizedBox(
                height: 88,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final totalWidth = constraints.maxWidth;
                    final centerX = totalWidth / 2;
                    // Ruang eksklusif tombol tengah (r=28 + margin 4px kiri & kanan)
                    const centerHalfClearance = 32.0;
                    final leftZoneWidth = (centerX - centerHalfClearance - 8).clamp(80.0, 200.0);
                    final rightZoneWidth = (totalWidth - (centerX + centerHalfClearance) - 8).clamp(
                      80.0,
                      200.0,
                    );

                    return Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.bottomCenter,
                      children: <Widget>[
                        Positioned.fill(
                          child: CustomPaint(
                            painter: _NavDockBackgroundPainter(centerX: centerX),
                          ),
                        ),
                        // Zona kiri: Beranda & Asisten
                        Positioned(
                          left: 8,
                          bottom: 10,
                          width: leftZoneWidth,
                          height: 44,
                          child: _NavSideGroup(
                            firstTab: SeporseeNavTab.home,
                            secondTab: SeporseeNavTab.assistant,
                            activeTab: activeTab,
                            firstIcon: SeporseeIcons.navHome(
                              active: activeTab == SeporseeNavTab.home,
                              size: 24,
                            ),
                            secondIcon: SeporseeIcons.navAssistant(
                              active: activeTab == SeporseeNavTab.assistant,
                              size: 24,
                            ),
                            onTabSelected: onTabSelected,
                          ),
                        ),
                        // Zona kanan: Riwayat & Profil
                        Positioned(
                          right: 8,
                          bottom: 10,
                          width: rightZoneWidth,
                          height: 44,
                          child: _NavSideGroup(
                            firstTab: SeporseeNavTab.history,
                            secondTab: SeporseeNavTab.profile,
                            activeTab: activeTab,
                            firstIcon: SeporseeIcons.navHistory(
                              active: activeTab == SeporseeNavTab.history,
                              size: 24,
                            ),
                            secondIcon: SeporseeIcons.navProfile(
                              active: activeTab == SeporseeNavTab.profile,
                              size: 24,
                            ),
                            onTabSelected: onTabSelected,
                          ),
                        ),
                        // Tombol tengah Scan menonjol
                        Positioned(
                          top: 6,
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
          flex: firstActive ? 7 : (secondActive ? 3 : 5),
          child: _SideNavItem(
            tab: firstTab,
            active: firstActive,
            onTap: () => onTabSelected(firstTab),
            icon: firstIcon,
          ),
        ),
        Expanded(
          flex: secondActive ? 7 : (firstActive ? 3 : 5),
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
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(22),
          child: SizedBox(
            height: 44,
            child: active
                ? Container(
                    height: 44,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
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
                        color: AppColors.softCardDivider,
                        width: 0.9,
                      ),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          icon,
                          const SizedBox(width: 6),
                          Text(
                            tab.label,
                            maxLines: 1,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textInk,
                              height: 1.1,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : Center(child: icon),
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
            color: AppColors.canvas,
            shape: BoxShape.circle,
            border: active ? Border.all(color: AppColors.freshMint, width: 1.6) : null,
          ),
          alignment: Alignment.center,
          child: Material(
            color: Colors.transparent,
            shape: const CircleBorder(),
            child: InkWell(
              onTap: onTap,
              customBorder: const CircleBorder(),
              child: Ink(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: <Color>[
                      AppColors.primaryGreen,
                      AppColors.primaryDark,
                    ],
                  ),
                ),
                child: Center(
                  child: SeporseeIcons.navScan(size: 26),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final class _NavDockBackgroundPainter extends CustomPainter {
  const _NavDockBackgroundPainter({required this.centerX});

  final double centerX;

  @override
  void paint(Canvas canvas, Size size) {
    const topY = 24.0;
    const bumpTopY = 2.0;
    final bottomY = size.height;
    const radius = 32.0;
    final leftShoulder = (centerX - 53).clamp(radius + 8, centerX);
    final rightShoulder = (centerX + 53).clamp(centerX, size.width - radius - 8);

    final path = Path()
      ..moveTo(radius, topY)
      ..lineTo(leftShoulder, topY)
      ..cubicTo(
        leftShoulder + 18,
        topY,
        centerX - 31,
        bumpTopY,
        centerX,
        bumpTopY,
      )
      ..cubicTo(
        centerX + 31,
        bumpTopY,
        rightShoulder - 18,
        topY,
        rightShoulder,
        topY,
      )
      ..lineTo(size.width - radius, topY)
      ..arcToPoint(
        Offset(size.width, topY + radius),
        radius: const Radius.circular(radius),
      )
      ..arcToPoint(
        Offset(size.width - radius, bottomY),
        radius: const Radius.circular(radius),
      )
      ..lineTo(radius, bottomY)
      ..arcToPoint(
        Offset(0, topY + radius),
        radius: const Radius.circular(radius),
      )
      ..arcToPoint(
        const Offset(radius, topY),
        radius: const Radius.circular(radius),
      )
      ..close();

    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.surface
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.navBorder
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
  }

  @override
  bool shouldRepaint(covariant _NavDockBackgroundPainter oldDelegate) {
    return oldDelegate.centerX != centerX;
  }
}
