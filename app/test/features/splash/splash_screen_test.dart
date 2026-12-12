import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seporsee/app/app.dart';
import 'package:seporsee/core/theme/app_gradients.dart';
import 'package:seporsee/core/widgets/seporsee_brand_mark.dart';
import 'package:seporsee/features/auth/presentation/screens/login_screen.dart';
import 'package:seporsee/features/getting_started/presentation/screens/getting_started_screen.dart';
import 'package:seporsee/features/home/presentation/screens/home_screen.dart';
import 'package:seporsee/features/splash/domain/entities/splash_startup_outcome.dart';
import 'package:seporsee/features/splash/domain/repositories/splash_startup_repository.dart';
import 'package:seporsee/features/splash/presentation/providers/splash_providers.dart';
import 'package:seporsee/features/splash/presentation/screens/splash_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

final class _CompleterSplashRepository implements SplashStartupRepository {
  _CompleterSplashRepository(this.completer);

  final Completer<SplashStartupOutcome> completer;

  @override
  Future<SplashStartupOutcome> resolveStartup() => completer.future;
}

final class _QueuedSplashRepository implements SplashStartupRepository {
  _QueuedSplashRepository(this._responses);

  final List<SplashStartupOutcome> _responses;
  int callCount = 0;

  @override
  Future<SplashStartupOutcome> resolveStartup() async {
    final index = callCount < _responses.length ? callCount : _responses.length - 1;
    callCount++;
    return _responses[index];
  }
}

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues(<String, String>{});
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('SplashScreen (01-splash-screen)', () {
    testWidgets(
      'menampilkan ikon resmi, wordmark, slogan, gradien latar, dan indikator 140x6 saat memuat',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final completer = Completer<SplashStartupOutcome>();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              splashStartupRepositoryProvider.overrideWithValue(
                _CompleterSplashRepository(completer),
              ),
            ],
            child: const SeporseeApp(),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(find.byType(SplashScreen), findsOneWidget);
        expect(find.byType(SeporseeAppIcon), findsOneWidget);
        expect(find.byType(SeporseeWordmark), findsOneWidget);
        expect(find.text('Kenali makananmu, pahami gizimu.'), findsOneWidget);

        final iconWidget = tester.widget<SeporseeAppIcon>(
          find.byType(SeporseeAppIcon),
        );
        expect(iconWidget.size, 96);

        final wordmarkWidget = tester.widget<SeporseeWordmark>(
          find.byType(SeporseeWordmark),
        );
        expect(wordmarkWidget.width, 164);

        // Pastikan ikon, wordmark, dan slogan tepat di tengah horizontal layar 390px.
        expect(tester.getCenter(find.byType(SeporseeAppIcon)).dx, closeTo(195.0, 2.0));
        expect(tester.getCenter(find.byType(SeporseeWordmark)).dx, closeTo(195.0, 2.0));
        expect(
          tester.getCenter(find.text('Kenali makananmu, pahami gizimu.')).dx,
          closeTo(195.0, 2.0),
        );

        final decoratedBackground = find.byWidgetPredicate(
          (widget) =>
              widget is DecoratedBox &&
              widget.decoration is BoxDecoration &&
              (widget.decoration as BoxDecoration).gradient == AppGradients.splashAir,
        );
        expect(decoratedBackground, findsOneWidget);

        final progressTrack = find.byWidgetPredicate(
          (widget) => widget is SizedBox && widget.width == 140 && widget.height == 6,
        );
        expect(progressTrack, findsOneWidget);

        expect(find.bySemanticsLabel('seporsee'), findsOneWidget);
        expect(
          find.bySemanticsLabel('Memuat aplikasi seporsee'),
          findsOneWidget,
        );

        completer.complete(
          const SplashStartupReady(destination: SplashDestination.gettingStarted),
        );
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'bernavigasi otomatis ke beranda awal setelah inisialisasi siap',
      (tester) async {
        final completer = Completer<SplashStartupOutcome>();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              splashStartupRepositoryProvider.overrideWithValue(
                _CompleterSplashRepository(completer),
              ),
            ],
            child: const SeporseeApp(),
          ),
        );
        await tester.pump();

        expect(find.byType(SplashScreen), findsOneWidget);
        expect(find.byType(HomeScreen), findsNothing);

        completer.complete(
          const SplashStartupReady(destination: SplashDestination.home),
        );
        await tester.pumpAndSettle();

        expect(find.byType(HomeScreen), findsOneWidget);
        expect(find.byType(SplashScreen), findsNothing);
      },
    );

    testWidgets(
      'bernavigasi otomatis ke layar Getting Started pada konfigurasi bawaan',
      (tester) async {
        await tester.pumpWidget(
          const ProviderScope(
            child: SeporseeApp(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(GettingStartedScreen), findsOneWidget);
        expect(find.byType(SplashScreen), findsNothing);
      },
    );

    testWidgets(
      'mengarahkan sesi kedaluwarsa ke rute cadangan tanpa menampilkan galat jaringan',
      (tester) async {
        final repository = _QueuedSplashRepository(const <SplashStartupOutcome>[
          SplashSessionExpired(fallbackDestination: SplashDestination.home),
        ]);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              splashStartupRepositoryProvider.overrideWithValue(repository),
            ],
            child: const SeporseeApp(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(HomeScreen), findsOneWidget);
        expect(find.text('Gagal memuat data awal'), findsNothing);
      },
    );

    testWidgets(
      'mengarahkan sesi kedaluwarsa dengan fallback login ke LoginScreen (05-login-masuk)',
      (tester) async {
        final repository = _QueuedSplashRepository(const <SplashStartupOutcome>[
          SplashSessionExpired(fallbackDestination: SplashDestination.login),
        ]);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              splashStartupRepositoryProvider.overrideWithValue(repository),
            ],
            child: const SeporseeApp(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(LoginScreen), findsOneWidget);
        expect(find.text('Masuk dengan Google'), findsOneWidget);
      },
    );

    testWidgets(
      'menampilkan pesan galat jaringan dan tombol Coba lagi yang memulihkan navigasi',
      (tester) async {
        final repository = _QueuedSplashRepository(const <SplashStartupOutcome>[
          SplashNetworkFailure(
            message: 'Periksa koneksi internet Anda, lalu coba lagi.',
          ),
          SplashStartupReady(destination: SplashDestination.home),
        ]);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              splashStartupRepositoryProvider.overrideWithValue(repository),
            ],
            child: const SeporseeApp(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(SplashScreen), findsOneWidget);
        expect(find.text('Gagal memuat data awal'), findsOneWidget);
        expect(
          find.text('Periksa koneksi internet Anda, lalu coba lagi.'),
          findsOneWidget,
        );

        final retryFinder = find.widgetWithText(FilledButton, 'Coba lagi');
        expect(retryFinder, findsOneWidget);
        expect(tester.getSize(retryFinder).height, greaterThanOrEqualTo(48));

        await tester.tap(retryFinder);
        await tester.pumpAndSettle();

        expect(repository.callCount, 2);
        expect(find.byType(HomeScreen), findsOneWidget);
      },
    );

    testWidgets(
      'menghormati preferensi disableAnimations tanpa membocorkan ticker',
      (tester) async {
        final completer = Completer<SplashStartupOutcome>();

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: ProviderScope(
              overrides: [
                splashStartupRepositoryProvider.overrideWithValue(
                  _CompleterSplashRepository(completer),
                ),
              ],
              child: const SeporseeApp(),
            ),
          ),
        );
        await tester.pump();

        final opacityFinder = find.descendant(
          of: find.byType(SplashScreen),
          matching: find.byType(Opacity),
        );
        final opacityWidget = tester.widget<Opacity>(opacityFinder.first);
        expect(opacityWidget.opacity, 1.0);

        completer.complete(
          const SplashStartupReady(destination: SplashDestination.home),
        );
        await tester.pumpAndSettle();

        expect(find.byType(HomeScreen), findsOneWidget);
      },
    );

    testWidgets(
      'tetap responsif tanpa overflow pada ukuran ringkas, lanskap, dan teks 2x',
      (tester) async {
        final viewports = <Size>[
          const Size(390, 844),
          const Size(360, 560),
          const Size(844, 390),
        ];

        for (final size in viewports) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;

          final completer = Completer<SplashStartupOutcome>();

          await tester.pumpWidget(
            MediaQuery(
              data: MediaQueryData(
                size: size,
                textScaler: const TextScaler.linear(2.0),
              ),
              child: ProviderScope(
                key: ValueKey<Size>(size),
                overrides: [
                  splashStartupRepositoryProvider.overrideWithValue(
                    _CompleterSplashRepository(completer),
                  ),
                ],
                child: const SeporseeApp(),
              ),
            ),
          );
          await tester.pump();

          expect(tester.takeException(), isNull);
          expect(find.text('Kenali makananmu, pahami gizimu.'), findsOneWidget);

          completer.complete(
            const SplashStartupReady(
              destination: SplashDestination.gettingStarted,
            ),
          );
          await tester.pumpAndSettle();
        }

        tester.view.reset();
      },
    );
  });
}
