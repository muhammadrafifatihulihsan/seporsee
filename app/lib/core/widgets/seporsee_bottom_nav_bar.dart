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
/// tombol Scan berada di tengah tanpa badge teks, sedangkan tab aktif non-tengah
/// menampilkan ikon dan label di dalam pill lembut bergradien lime-mint.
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
    return SafeArea(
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
                  final centerX = constraints.maxWidth / 2;
                  return Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.bottomCenter,
                    children: <Widget>[
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _NavDockBackgroundPainter(centerX: centerX),
                        ),
                      ),
                      Positioned(
                        left: 10,
                        right: 10,
                        bottom: 10,
                        height: 44,
                        child: Row(
                          children: <Widget>[
                            Expanded(
                              flex: activeTab == SeporseeNavTab.home ? 4 : 3,
                              child: _SideNavItem(
                                tab: SeporseeNavTab.home,
                                active: activeTab == SeporseeNavTab.home,
                                onTap: () => onTabSelected(SeporseeNavTab.home),
                                icon: SeporseeIcons.navHome(
                                  active: activeTab == SeporseeNavTab.home,
                                ),
                              ),
                            ),
                            Expanded(
                              flex: activeTab == SeporseeNavTab.assistant ? 4 : 3,
                              child: _SideNavItem(
                                tab: SeporseeNavTab.assistant,
                                active: activeTab == SeporseeNavTab.assistant,
                                onTap: () => onTabSelected(SeporseeNavTab.assistant),
                                icon: SeporseeIcons.navAssistant(
                                  active: activeTab == SeporseeNavTab.assistant,
                                ),
                              ),
                            ),
                            const SizedBox(width: 60),
                            Expanded(
                              flex: activeTab == SeporseeNavTab.history ? 4 : 3,
                              child: _SideNavItem(
                                tab: SeporseeNavTab.history,
                                active: activeTab == SeporseeNavTab.history,
                                onTap: () => onTabSelected(SeporseeNavTab.history),
                                icon: SeporseeIcons.navHistory(
                                  active: activeTab == SeporseeNavTab.history,
                                ),
                              ),
                            ),
                            Expanded(
                              flex: activeTab == SeporseeNavTab.profile ? 4 : 3,
                              child: _SideNavItem(
                                tab: SeporseeNavTab.profile,
                                active: activeTab == SeporseeNavTab.profile,
                                onTap: () => onTabSelected(SeporseeNavTab.profile),
                                icon: SeporseeIcons.navProfile(
                                  active: activeTab == SeporseeNavTab.profile,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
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
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 44),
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
                        width: 0.8,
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
                              fontSize: 12,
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
          decoration: const BoxDecoration(
            color: AppColors.canvas,
            shape: BoxShape.circle,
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
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: <Color>[
                      AppColors.primaryGreen,
                      AppColors.primaryDark,
                    ],
                  ),
                  border: active ? Border.all(color: AppColors.freshMint, width: 2) : null,
                ),
                child: Center(
                  child: SeporseeIcons.navScan(size: 28),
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
