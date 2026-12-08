import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seporsee/app/app.dart';
import 'package:seporsee/core/config/app_env.dart';
import 'package:seporsee/core/constants/app_constants.dart';
import 'package:seporsee/core/error/app_exception.dart';
import 'package:seporsee/core/error/result.dart';
import 'package:seporsee/core/network/api_endpoints.dart';
import 'package:seporsee/core/theme/app_theme.dart';
import 'package:seporsee/features/home/data/health_repository_impl.dart';
import 'package:seporsee/features/home/domain/entities/app_status.dart';
import 'package:seporsee/features/home/domain/repositories/health_repository.dart';
import 'package:seporsee/features/home/presentation/providers/home_providers.dart';
import 'package:seporsee/features/home/presentation/screens/home_placeholder_screen.dart';
import 'package:seporsee/features/home/presentation/screens/home_screen.dart';
import 'package:seporsee/features/splash/domain/entities/splash_startup_outcome.dart';
import 'package:seporsee/features/splash/domain/repositories/splash_startup_repository.dart';
import 'package:seporsee/features/splash/presentation/providers/splash_providers.dart';
import 'package:seporsee/l10n/generated/app_localizations.dart';

final class _DirectHomeSplashRepository implements SplashStartupRepository {
  const _DirectHomeSplashRepository();

  @override
  Future<SplashStartupOutcome> resolveStartup() async {
    return const SplashStartupReady(destination: SplashDestination.home);
  }
}

final class _FakeFailingHealthRepository implements HealthRepository {
  @override
  Future<Result<AppStatus>> getInitialStatus() async {
    return const Failure<AppStatus>(
      NetworkException(message: 'Layanan uji belum tersedia.'),
    );
  }
}

void main() {
  group('Konfigurasi inti dan Result', () {
    test('AppEnv mengarah ke endpoint penanda backend bawaan', () {
      expect(AppEnv.environment, 'development');
      expect(AppEnv.apiBaseUrl, 'http://127.0.0.1:8888');
      expect(AppEnv.healthUri.toString(), 'http://127.0.0.1:8888${ApiEndpoints.health}');
      expect(AppConstants.defaultTimeZone, 'Asia/Jakarta');
    });

    test('Result Success dan Failure mengekspos nilai dengan tipe aman', () {
      const success = Success<int>(42);
      const failure = Failure<int>(ValidationException(message: 'Input tidak valid'));

      expect(success.isSuccess, isTrue);
      expect(success.isFailure, isFalse);
      expect(success.valueOrNull, 42);
      expect(success.errorOrNull, isNull);

      expect(failure.isSuccess, isFalse);
      expect(failure.isFailure, isTrue);
      expect(failure.valueOrNull, isNull);
      expect(failure.errorOrNull?.message, 'Input tidak valid');
    });
  });

  group('HealthRepositoryImpl', () {
    test('mengembalikan status awal seporsee-api yang valid', () async {
      const repository = HealthRepositoryImpl();
      final result = await repository.getInitialStatus();

      expect(result, isA<Success<AppStatus>>());
      final status = result.valueOrNull;
      expect(status, isNotNull);
      expect(status!.serviceName, 'seporsee-api');
      expect(status.timeZone, 'Asia/Jakarta');
      expect(status.isMarkerOnly, isTrue);
      expect(status.apiHealthUrl.path, ApiEndpoints.health);
    });

    test('mengembalikan ValidationException jika URI penanda API tidak valid', () async {
      final repository = HealthRepositoryImpl(healthUri: Uri.parse('tanpa-skema'));
      final result = await repository.getInitialStatus();

      expect(result, isA<Failure<AppStatus>>());
      expect(result.errorOrNull, isA<ValidationException>());
    });
  });

  group('SeporseeApp & HomePlaceholderScreen', () {
    testWidgets('mengarahkan sesi aktif dari SplashScreen ke HomeScreen', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            splashStartupRepositoryProvider.overrideWithValue(
              const _DirectHomeSplashRepository(),
            ),
          ],
          child: const SeporseeApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.text('Ringkasan gizi hari ini'), findsOneWidget);
    });

    testWidgets(
      'HomePlaceholderScreen menampilkan ringkasan fondasi, penanda API, dan daftar fitur',
      (
        tester,
      ) async {
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: AppTheme.light,
              locale: const Locale('id'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              home: const HomePlaceholderScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('seporsee'), findsOneWidget);
        expect(find.text('Pondasi Aplikasi Siap'), findsOneWidget);
        expect(
          find.text('Informasi gizi bersifat edukatif, bukan diagnosis medis.'),
          findsOneWidget,
        );
        expect(find.text('Penanda Backend API'), findsOneWidget);
        expect(find.text('http://127.0.0.1:8888/health'), findsOneWidget);
        expect(find.text('Autentikasi & Verifikasi'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('Pindai Makanan & Label'),
          200,
          scrollable: find.byType(Scrollable),
        );
        expect(find.text('Pindai Makanan & Label'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('Asisten AI Gizi'),
          200,
          scrollable: find.byType(Scrollable),
        );
        expect(find.text('Asisten AI Gizi'), findsOneWidget);
      },
    );

    testWidgets(
      'HomePlaceholderScreen menampilkan kondisi galat dan tombol muat ulang saat repositori gagal',
      (
        tester,
      ) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              healthRepositoryProvider.overrideWithValue(_FakeFailingHealthRepository()),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              locale: const Locale('id'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              home: const HomePlaceholderScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Layanan uji belum tersedia.'), findsOneWidget);
        expect(find.widgetWithText(OutlinedButton, 'Muat ulang'), findsOneWidget);
      },
    );
  });
}
