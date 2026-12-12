import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_gradients.dart';
import '../theme/app_typography.dart';
import 'app_permissions_service.dart';

/// Menampilkan lembar izin perangkat (Kamera, Galeri & Foto, Mikrofon) agar pengguna
/// dapat mengaktifkan akses langsung dengan satu ketukan atau membuka Pengaturan sistem.
Future<void> showAppPermissionsSheet({
  required BuildContext context,
  required AppPermissionsService service,
  List<SeporseePermissionItem>? initialItems,
}) async {
  final items = initialItems ?? await service.checkAll();
  if (!context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (sheetContext) => _AppPermissionsSheet(
      service: service,
      initialItems: items,
    ),
  );
}

final class _AppPermissionsSheet extends StatefulWidget {
  const _AppPermissionsSheet({
    required this.service,
    required this.initialItems,
  });

  final AppPermissionsService service;
  final List<SeporseePermissionItem> initialItems;

  @override
  State<_AppPermissionsSheet> createState() => _AppPermissionsSheetState();
}

final class _AppPermissionsSheetState extends State<_AppPermissionsSheet>
    with WidgetsBindingObserver {
  late List<SeporseePermissionItem> _items = widget.initialItems;
  bool _isRequesting = false;

  bool get _allGranted => _items.every((item) => item.isGranted);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_refreshStatuses());
    }
  }

  Future<void> _refreshStatuses() async {
    final updated = await widget.service.checkAll();
    if (!mounted) return;
    setState(() => _items = updated);
  }

  Future<void> _requestOne(SeporseePermissionItem item) async {
    if (_isRequesting) return;
    setState(() => _isRequesting = true);
    if (item.isPermanentlyDenied) {
      await widget.service.openSettings();
    } else {
      await widget.service.request(item.kind);
    }
    await _refreshStatuses();
    if (mounted) setState(() => _isRequesting = false);
  }

  Future<void> _requestAllMissing() async {
    if (_isRequesting) return;
    setState(() => _isRequesting = true);
    var hasPermanentlyDeniedOnly = true;
    for (final item in _items) {
      if (item.isGranted) continue;
      if (!item.isPermanentlyDenied) {
        hasPermanentlyDeniedOnly = false;
        await widget.service.request(item.kind);
      }
    }
    await _refreshStatuses();
    if (hasPermanentlyDeniedOnly && !_allGranted) {
      await widget.service.openSettings();
    }
    if (mounted) setState(() => _isRequesting = false);
  }

  IconData _iconFor(SeporseePermissionKind kind) {
    return switch (kind) {
      SeporseePermissionKind.camera => Icons.photo_camera_outlined,
      SeporseePermissionKind.gallery => Icons.photo_library_outlined,
      SeporseePermissionKind.microphone => Icons.mic_none_rounded,
    };
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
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
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: <Widget>[
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    gradient: AppGradients.softLimeMintCard,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.softCardBorder),
                  ),
                  child: const Icon(
                    Icons.verified_user_outlined,
                    color: AppColors.primaryGreen,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Text(
                        'Izin Akses Aplikasi',
                        style: TextStyle(
                          fontFamily: AppTypography.fontFamily,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textInk,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _allGranted
                            ? 'Seluruh izin utama sudah aktif. Semua fitur siap digunakan.'
                            : 'Izinkan akses berikut agar kamera, galeri, dan suara berjalan lancar.',
                        style: const TextStyle(
                          fontFamily: AppTypography.fontFamily,
                          fontSize: 12.5,
                          color: AppColors.textMuted,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            for (var i = 0; i < _items.length; i++) ...<Widget>[
              _PermissionRowCard(
                item: _items[i],
                icon: _iconFor(_items[i].kind),
                busy: _isRequesting,
                onAction: () => unawaited(_requestOne(_items[i])),
              ),
              if (i < _items.length - 1) const SizedBox(height: 10),
            ],
            const SizedBox(height: 18),
            if (!_allGranted)
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: AppGradients.forestCta,
                  borderRadius: BorderRadius.circular(26),
                ),
                child: FilledButton(
                  key: const Key('permissions_grant_all_button'),
                  onPressed: _isRequesting ? null : () => unawaited(_requestAllMissing()),
                  style: const ButtonStyle(
                    backgroundColor: WidgetStatePropertyAll<Color>(Colors.transparent),
                    shadowColor: WidgetStatePropertyAll<Color>(Colors.transparent),
                    foregroundColor: WidgetStatePropertyAll<Color>(Colors.white),
                    minimumSize: WidgetStatePropertyAll<Size>(Size.fromHeight(50)),
                    shape: WidgetStatePropertyAll<OutlinedBorder>(StadiumBorder()),
                  ),
                  child: _isRequesting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
                        )
                      : const Text(
                          'Izinkan Semua',
                          style: TextStyle(
                            fontFamily: AppTypography.fontFamily,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              )
            else
              FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primaryGreen,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(50),
                  shape: const StadiumBorder(),
                ),
                child: const Text(
                  'Lanjut ke Beranda',
                  style: TextStyle(
                    fontFamily: AppTypography.fontFamily,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            if (!_allGranted) ...<Widget>[
              const SizedBox(height: 8),
              TextButton(
                key: const Key('permissions_later_button'),
                onPressed: () => Navigator.of(context).pop(),
                style: TextButton.styleFrom(
                  minimumSize: const Size.fromHeight(44),
                  foregroundColor: AppColors.textMuted,
                ),
                child: const Text(
                  'Nanti saja',
                  style: TextStyle(
                    fontFamily: AppTypography.fontFamily,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

final class _PermissionRowCard extends StatelessWidget {
  const _PermissionRowCard({
    required this.item,
    required this.icon,
    required this.busy,
    required this.onAction,
  });

  final SeporseePermissionItem item;
  final IconData icon;
  final bool busy;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: item.isGranted ? AppColors.softMint.withValues(alpha: 0.45) : AppColors.canvas,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: item.isGranted
              ? AppColors.freshMint.withValues(alpha: 0.6)
              : AppColors.borderSubtle,
        ),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: item.isGranted ? AppColors.softMint : AppColors.surface,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: Icon(
              icon,
              size: 20,
              color: item.isGranted ? AppColors.actionGreen : AppColors.textInk,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  item.title,
                  style: const TextStyle(
                    fontFamily: AppTypography.fontFamily,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textInk,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  item.description,
                  style: const TextStyle(
                    fontFamily: AppTypography.fontFamily,
                    fontSize: 12,
                    color: AppColors.textMuted,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (item.isGranted)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.softMint,
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(Icons.check_circle_rounded, size: 14, color: AppColors.actionGreen),
                  SizedBox(width: 4),
                  Text(
                    'Aktif',
                    style: TextStyle(
                      fontFamily: AppTypography.fontFamily,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.actionGreen,
                    ),
                  ),
                ],
              ),
            )
          else
            OutlinedButton(
              onPressed: busy ? null : onAction,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(76, 36),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                foregroundColor: AppColors.actionGreen,
                side: const BorderSide(color: AppColors.freshMint),
                shape: const StadiumBorder(),
              ),
              child: Text(
                item.isPermanentlyDenied ? 'Pengaturan' : 'Izinkan',
                style: const TextStyle(
                  fontFamily: AppTypography.fontFamily,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
