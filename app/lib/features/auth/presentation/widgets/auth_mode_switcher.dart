import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';

/// Mode tab pada pengalih autentikasi antara pendaftaran dan masuk akun.
enum AuthMode {
  /// Mode pendaftaran akun baru (`Buat Akun`).
  register,

  /// Mode masuk akun yang sudah terdaftar (`Masuk`).
  login,
}

/// Pengalih segmen berbentuk kapsul antara tab **Buat Akun** dan **Masuk**.
final class AuthModeSwitcher extends StatelessWidget {
  /// Membuat [AuthModeSwitcher] dengan tab aktif [activeMode].
  const AuthModeSwitcher({
    super.key,
    required this.activeMode,
    required this.registerLabel,
    required this.loginLabel,
    required this.onModeSelected,
  });

  /// Mode tab yang sedang aktif.
  final AuthMode activeMode;

  /// Label tab pendaftaran akun.
  final String registerLabel;

  /// Label tab masuk akun.
  final String loginLabel;

  /// Callback ketika salah satu tab dipilih.
  final ValueChanged<AuthMode> onModeSelected;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.authSegmentTrack,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Row(
          children: <Widget>[
            Expanded(
              child: _SegmentButton(
                label: registerLabel,
                selected: activeMode == AuthMode.register,
                onTap: () => onModeSelected(AuthMode.register),
              ),
            ),
            Expanded(
              child: _SegmentButton(
                label: loginLabel,
                selected: activeMode == AuthMode.login,
                onTap: () => onModeSelected(AuthMode.login),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

final class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.surface : Colors.transparent,
        shape: StadiumBorder(
          side: selected
              ? const BorderSide(color: AppColors.authSegmentActiveBorder)
              : BorderSide.none,
        ),
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 40),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: AppTypography.fontFamily,
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    color: selected ? AppColors.textInk : AppColors.textMuted,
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
