import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/network_providers.dart';
import '../../data/remote_splash_startup_repository.dart';
import '../../domain/entities/splash_startup_outcome.dart';
import '../../domain/repositories/splash_startup_repository.dart';

/// Provider repositori inisialisasi awal layar splash (`01-splash-screen`).
final Provider<SplashStartupRepository> splashStartupRepositoryProvider =
    Provider<SplashStartupRepository>(
      (ref) => RemoteSplashStartupRepository(
        apiClient: ref.watch(apiClientProvider),
        sessionStorage: ref.watch(sessionStorageProvider),
        preferencesStorage: ref.watch(appPreferencesStorageProvider),
        onSessionRestored: (session) {
          // The HTTP client may already have published a newer session during token rotation.
          if (ref.mounted && ref.read(authSessionProvider) == null) {
            ref.read(authSessionProvider.notifier).syncFromStorage(session);
          }
        },
      ),
    );

/// Provider asinkron yang menjalankan pemeriksaan kesiapan sesi saat aplikasi dibuka.
final FutureProvider<SplashStartupOutcome> splashStartupProvider =
    FutureProvider<SplashStartupOutcome>(
      (ref) => ref.watch(splashStartupRepositoryProvider).resolveStartup(),
    );
