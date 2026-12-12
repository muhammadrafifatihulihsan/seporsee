import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:seporsee/core/permissions/app_permissions_service.dart';
import 'package:seporsee/core/permissions/app_permissions_sheet.dart';
import 'package:seporsee/core/theme/app_theme.dart';

final class _FakePermissionsService implements AppPermissionsService {
  final Set<SeporseePermissionKind> granted = <SeporseePermissionKind>{};
  bool openedSettings = false;

  @override
  bool get supportsRuntimePermissions => true;

  @override
  Future<PermissionStatus> cameraStatus() async => granted.contains(SeporseePermissionKind.camera)
      ? PermissionStatus.granted
      : PermissionStatus.denied;

  @override
  Future<PermissionStatus> galleryStatus() async => granted.contains(SeporseePermissionKind.gallery)
      ? PermissionStatus.granted
      : PermissionStatus.denied;

  @override
  Future<bool> hasCameraAccess() async => granted.contains(SeporseePermissionKind.camera);

  @override
  Future<bool> hasGalleryAccess() async => granted.contains(SeporseePermissionKind.gallery);

  @override
  Future<bool> isCameraPermanentlyDenied() async => false;

  @override
  Future<List<SeporseePermissionItem>> checkAll() async {
    return <SeporseePermissionItem>[
      SeporseePermissionItem(
        kind: SeporseePermissionKind.camera,
        title: 'Kamera',
        description: 'Memotret hidangan & label nilai gizi langsung di dalam aplikasi.',
        isGranted: granted.contains(SeporseePermissionKind.camera),
        isPermanentlyDenied: false,
      ),
      SeporseePermissionItem(
        kind: SeporseePermissionKind.gallery,
        title: 'Galeri & Foto',
        description: 'Memilih foto makanan atau label kemasan dari galeri perangkat.',
        isGranted: granted.contains(SeporseePermissionKind.gallery),
        isPermanentlyDenied: false,
      ),
      SeporseePermissionItem(
        kind: SeporseePermissionKind.microphone,
        title: 'Mikrofon',
        description: 'Mendukung catatan suara saat menambahkan detail porsi makanan.',
        isGranted: granted.contains(SeporseePermissionKind.microphone),
        isPermanentlyDenied: false,
      ),
    ];
  }

  @override
  Future<bool> request(SeporseePermissionKind kind) async {
    granted.add(kind);
    return true;
  }

  @override
  Future<bool> openSettings() async {
    openedSettings = true;
    return true;
  }
}

void main() {
  testWidgets('showAppPermissionsSheet menampilkan 3 izin dan dapat mengizinkan semua sekaligus', (
    tester,
  ) async {
    final service = _FakePermissionsService();

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: FilledButton(
                onPressed: () => showAppPermissionsSheet(
                  context: context,
                  service: service,
                ),
                child: const Text('Buka Izin'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka Izin'));
    await tester.pumpAndSettle();

    expect(find.text('Izin Akses Aplikasi'), findsOneWidget);
    expect(find.text('Kamera'), findsOneWidget);
    expect(find.text('Galeri & Foto'), findsOneWidget);
    expect(find.text('Mikrofon'), findsOneWidget);
    expect(find.byKey(const Key('permissions_grant_all_button')), findsOneWidget);

    await tester.tap(find.byKey(const Key('permissions_grant_all_button')));
    await tester.pumpAndSettle();

    expect(service.granted.length, 3);
    expect(find.text('Aktif'), findsNWidgets(3));
    expect(find.text('Lanjut ke Beranda'), findsOneWidget);
  });
}
