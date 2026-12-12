import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/result.dart';
import '../../../../core/network/network_providers.dart';
import '../../../../core/utils/feature_module.dart';
import '../../data/health_repository_impl.dart';
import '../../data/remote_home_repository.dart';
import '../../domain/entities/app_status.dart';
import '../../domain/entities/home_dashboard.dart';
import '../../domain/repositories/health_repository.dart';

/// Provider repositori data Beranda (`GET /v1/home`).
final Provider<HomeRepository> homeRepositoryProvider = Provider<HomeRepository>(
  (ref) => RemoteHomeRepository(apiClient: ref.watch(apiClientProvider)),
);

/// Provider asinkron yang memuat ringkasan harian, tren 7 hari, dan 5 entri terbaru.
final FutureProvider<HomeDashboardData> homeDashboardProvider = FutureProvider<HomeDashboardData>((
  ref,
) async {
  ref.watch(authSessionProvider.select((session) => session?.accountId));
  final result = await ref.watch(homeRepositoryProvider).getHomeDashboard();
  return switch (result) {
    Success<HomeDashboardData>(:final value) => value,
    Failure<HomeDashboardData>(:final exception) => throw exception,
  };
});

/// Provider untuk repositori status kesiapan awal aplikasi.
final Provider<HealthRepository> healthRepositoryProvider = Provider<HealthRepository>(
  (ref) => const HealthRepositoryImpl(),
);

/// Provider yang memuat status konfigurasi awal aplikasi secara asinkron.
final FutureProvider<Result<AppStatus>> initialAppStatusProvider =
    FutureProvider<Result<AppStatus>>((ref) {
      final repository = ref.watch(healthRepositoryProvider);
      return repository.getInitialStatus();
    });

/// Provider daftar batas modul fitur yang sudah disiapkan dalam struktur proyek.
final Provider<List<FeatureModuleDescriptor>> registeredFeatureModulesProvider =
    Provider<List<FeatureModuleDescriptor>>(
      (ref) => const <FeatureModuleDescriptor>[
        FeatureModuleDescriptor(
          key: 'home',
          title: 'Beranda Persiapan',
          summary: 'Menampilkan status pondasi aplikasi, penanda API, dan daftar modul.',
          status: FeatureLayerStatus.placeholderActive,
        ),
        FeatureModuleDescriptor(
          key: 'auth',
          title: 'Autentikasi & Verifikasi',
          summary: 'Pintu masuk akun, pendaftaran email dengan kode OTP, dan masuk Google.',
          status: FeatureLayerStatus.scaffolded,
        ),
        FeatureModuleDescriptor(
          key: 'onboarding',
          title: 'Preferensi Gizi Awal',
          summary: 'Pengisian profil kebutuhan, preferensi pola makan, dan alergi.',
          status: FeatureLayerStatus.scaffolded,
        ),
        FeatureModuleDescriptor(
          key: 'scan',
          title: 'Pindai Makanan & Label',
          summary: 'Alur kamera/galeri, deteksi isi foto, deskripsi tambahan, dan analisis.',
          status: FeatureLayerStatus.scaffolded,
        ),
        FeatureModuleDescriptor(
          key: 'assistant',
          title: 'Asisten AI Gizi',
          summary: 'Ruang konsultasi interaktif, perbandingan produk, dan edukasi gizi.',
          status: FeatureLayerStatus.scaffolded,
        ),
        FeatureModuleDescriptor(
          key: 'history',
          title: 'Riwayat Jurnal',
          summary: 'Catatan makanan yang disimpan ke jurnal beserta detail analisis.',
          status: FeatureLayerStatus.scaffolded,
        ),
        FeatureModuleDescriptor(
          key: 'profile',
          title: 'Profil Pengguna',
          summary: 'Pengelolaan informasi akun, preferensi alergi, dan pengaturan aplikasi.',
          status: FeatureLayerStatus.placeholderActive,
        ),
      ],
    );
