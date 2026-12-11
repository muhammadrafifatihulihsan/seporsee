import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

/// Jenis izin perangkat yang dibutuhkan fitur pemindaian, galeri, dan input suara seporsee.
enum SeporseePermissionKind {
  /// Izin kamera untuk pratinjau pemindaian makanan & label gizi di dalam aplikasi.
  camera,

  /// Izin galeri/foto untuk memilih foto makanan atau kemasan dari perangkat.
  gallery,

  /// Izin mikrofon untuk input catatan suara saat melengkapi detail makanan.
  microphone,
}

/// Ringkasan status izin perangkat untuk satu kapabilitas.
final class SeporseePermissionItem {
  /// Membuat [SeporseePermissionItem].
  const SeporseePermissionItem({
    required this.kind,
    required this.title,
    required this.description,
    required this.isGranted,
    required this.isPermanentlyDenied,
  });

  /// Jenis izin.
  final SeporseePermissionKind kind;

  /// Judul ringkas izin dalam Bahasa Indonesia.
  final String title;

  /// Penjelasan manfaat izin secara transparan bagi pengguna.
  final String description;

  /// Bernilai `true` bila izin sudah diberikan (atau terbatas namun dapat dipakai).
  final bool isGranted;

  /// Bernilai `true` bila sistem memblokir dialog ulang sehingga perlu dibuka di Pengaturan.
  final bool isPermanentlyDenied;
}

/// Kontrak layanan pemeriksaan dan permintaan izin perangkat secara terpadu.
abstract interface class AppPermissionsService {
  /// Bernilai `true` pada platform mobile yang memerlukan permintaan izin runtime.
  bool get supportsRuntimePermissions;

  /// Membaca status seluruh izin utama (kamera, galeri, mikrofon).
  Future<List<SeporseePermissionItem>> checkAll();

  /// Meminta satu izin tertentu dan mengembalikan `true` bila disetujui.
  Future<bool> request(SeporseePermissionKind kind);

  /// Memeriksa status izin kamera saja.
  Future<PermissionStatus> cameraStatus();

  /// Memeriksa status izin galeri/foto saja.
  Future<PermissionStatus> galleryStatus();

  /// Mengembalikan `true` jika kamera sudah diizinkan.
  Future<bool> hasCameraAccess();

  /// Mengembalikan `true` jika izin kamera ditolak permanen oleh sistem.
  Future<bool> isCameraPermanentlyDenied();

  /// Mengembalikan `true` jika galeri/foto sudah diizinkan (penuh atau terbatas).
  Future<bool> hasGalleryAccess();

  /// Membuka halaman pengaturan aplikasi di sistem operasi.
  Future<bool> openSettings();
}

/// Implementasi nyata [AppPermissionsService] menggunakan `permission_handler`.
final class DeviceAppPermissionsService implements AppPermissionsService {
  /// Membuat [DeviceAppPermissionsService].
  const DeviceAppPermissionsService();

  @override
  bool get supportsRuntimePermissions =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  bool _isAllowed(PermissionStatus status) =>
      status.isGranted || status.isLimited || status.isProvisional;

  Future<PermissionStatus> _readGalleryStatus() async {
    try {
      final photos = await Permission.photos.status;
      if (_isAllowed(photos) || photos.isPermanentlyDenied || photos.isRestricted) {
        return photos;
      }
      if (defaultTargetPlatform == TargetPlatform.android) {
        final storage = await Permission.storage.status;
        if (_isAllowed(storage)) return storage;
      }
      return photos;
    } catch (_) {
      return PermissionStatus.granted;
    }
  }

  @override
  Future<PermissionStatus> cameraStatus() async {
    if (!supportsRuntimePermissions) return PermissionStatus.granted;
    try {
      return await Permission.camera.status;
    } catch (_) {
      return PermissionStatus.granted;
    }
  }

  @override
  Future<PermissionStatus> galleryStatus() async {
    if (!supportsRuntimePermissions) return PermissionStatus.granted;
    return _readGalleryStatus();
  }

  @override
  Future<bool> hasCameraAccess() async => _isAllowed(await cameraStatus());

  @override
  Future<bool> isCameraPermanentlyDenied() async => (await cameraStatus()).isPermanentlyDenied;

  @override
  Future<bool> hasGalleryAccess() async => _isAllowed(await galleryStatus());

  @override
  Future<List<SeporseePermissionItem>> checkAll() async {
    if (!supportsRuntimePermissions) {
      return const <SeporseePermissionItem>[
        SeporseePermissionItem(
          kind: SeporseePermissionKind.camera,
          title: 'Kamera',
          description: 'Memotret hidangan & label nilai gizi langsung di dalam aplikasi.',
          isGranted: true,
          isPermanentlyDenied: false,
        ),
        SeporseePermissionItem(
          kind: SeporseePermissionKind.gallery,
          title: 'Galeri & Foto',
          description: 'Memilih foto makanan atau label kemasan dari galeri perangkat.',
          isGranted: true,
          isPermanentlyDenied: false,
        ),
        SeporseePermissionItem(
          kind: SeporseePermissionKind.microphone,
          title: 'Mikrofon',
          description: 'Mendukung catatan suara saat menambahkan detail porsi makanan.',
          isGranted: true,
          isPermanentlyDenied: false,
        ),
      ];
    }

    final cam = await cameraStatus();
    final gal = await galleryStatus();
    PermissionStatus mic;
    try {
      mic = await Permission.microphone.status;
    } catch (_) {
      mic = PermissionStatus.granted;
    }

    return <SeporseePermissionItem>[
      SeporseePermissionItem(
        kind: SeporseePermissionKind.camera,
        title: 'Kamera',
        description: 'Memotret hidangan & label nilai gizi langsung di dalam aplikasi.',
        isGranted: _isAllowed(cam),
        isPermanentlyDenied: cam.isPermanentlyDenied,
      ),
      SeporseePermissionItem(
        kind: SeporseePermissionKind.gallery,
        title: 'Galeri & Foto',
        description: 'Memilih foto makanan atau label kemasan dari galeri perangkat.',
        isGranted: _isAllowed(gal),
        isPermanentlyDenied: gal.isPermanentlyDenied,
      ),
      SeporseePermissionItem(
        kind: SeporseePermissionKind.microphone,
        title: 'Mikrofon',
        description: 'Mendukung catatan suara saat menambahkan detail porsi makanan.',
        isGranted: _isAllowed(mic),
        isPermanentlyDenied: mic.isPermanentlyDenied,
      ),
    ];
  }

  @override
  Future<bool> request(SeporseePermissionKind kind) async {
    if (!supportsRuntimePermissions) return true;
    try {
      switch (kind) {
        case SeporseePermissionKind.camera:
          return _isAllowed(await Permission.camera.request());
        case SeporseePermissionKind.gallery:
          final photos = await Permission.photos.request();
          if (_isAllowed(photos)) return true;
          if (defaultTargetPlatform == TargetPlatform.android) {
            final storage = await Permission.storage.request();
            return _isAllowed(storage);
          }
          return false;
        case SeporseePermissionKind.microphone:
          return _isAllowed(await Permission.microphone.request());
      }
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> openSettings() async {
    if (!supportsRuntimePermissions) return false;
    try {
      return await openAppSettings();
    } catch (_) {
      return false;
    }
  }
}

/// Provider layanan izin perangkat seporsee (dapat di-override pada uji widget).
final Provider<AppPermissionsService> appPermissionsServiceProvider =
    Provider<AppPermissionsService>((ref) => const DeviceAppPermissionsService());

/// Menandai apakah pemeriksaan izin awal pasca-login sudah ditampilkan pada sesi aktif ini.
final NotifierProvider<PermissionsPromptTracker, String?> permissionsPromptTrackerProvider =
    NotifierProvider<PermissionsPromptTracker, String?>(PermissionsPromptTracker.new);

/// Menyimpan `accountId` terakhir yang sudah melewati pemeriksaan izin pasca-login.
final class PermissionsPromptTracker extends Notifier<String?> {
  @override
  String? build() => null;

  /// Menandai bahwa popup izin sudah diperiksa untuk [accountId].
  void markChecked(String accountId) {
    state = accountId;
  }
}
