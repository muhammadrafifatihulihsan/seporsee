import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/local_splash_startup_repository.dart';
import '../../domain/entities/splash_startup_outcome.dart';
import '../../domain/repositories/splash_startup_repository.dart';

/// Provider untuk [SplashStartupRepository] aktif aplikasi.
final Provider<SplashStartupRepository> splashStartupRepositoryProvider =
    Provider<SplashStartupRepository>(
      (ref) => const LocalSplashStartupRepository(),
    );

/// Provider asinkron yang menyelesaikan status awal pada layar splash.
final splashStartupProvider = FutureProvider.autoDispose<SplashStartupOutcome>(
  (ref) => ref.watch(splashStartupRepositoryProvider).resolveStartup(),
);
