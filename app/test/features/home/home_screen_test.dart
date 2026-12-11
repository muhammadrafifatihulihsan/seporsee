import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:seporsee/app/router/app_router.dart';
import 'package:seporsee/core/auth/auth_session.dart';
import 'package:seporsee/core/network/network_providers.dart';
import 'package:seporsee/core/theme/app_theme.dart';
import 'package:seporsee/core/widgets/seporsee_brand_mark.dart';
import 'package:seporsee/features/history/domain/entities/journal_entry.dart';
import 'package:seporsee/features/home/domain/entities/home_dashboard.dart';
import 'package:seporsee/features/home/presentation/providers/home_providers.dart';
import 'package:seporsee/features/home/presentation/screens/home_screen.dart';

void main() {
  Widget buildTestApp(GoRouter router) {
    return MaterialApp.router(
      theme: AppTheme.light,
      routerConfig: router,
    );
  }

  testWidgets('menampilkan seluruh elemen Desain 10 dan menu dapat ditekan', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: AppRoutes.home,
      routes: [
        GoRoute(path: AppRoutes.home, builder: (_, _) => const HomeScreen()),
        GoRoute(
          path: AppRoutes.scan,
          builder: (_, state) => Scaffold(
            body: Text(state.uri.toString()),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(buildTestApp(router));

    expect(find.byType(SeporseeHorizontalLockup), findsOneWidget);
    expect(find.bySemanticsLabel('seporsee'), findsOneWidget);
    expect(find.text('Ringkasan gizi hari ini'), findsOneWidget);
    expect(find.text('TKPI Kemenkes'), findsNothing);
    expect(find.text('Scan Makanan'), findsOneWidget);
    expect(find.text('Galeri'), findsOneWidget);
    expect(find.text('Asisten Gizi AI'), findsOneWidget);
    expect(find.text('Label Gizi Kemasan'), findsOneWidget);
    expect(find.text('Tren energi mingguan'), findsOneWidget);
    expect(find.text('7 hari'), findsOneWidget);
    expect(find.text('1.650 kkal'), findsOneWidget);
    expect(find.text('Nasi Ayam Goreng & Tumis'), findsOneWidget);

    // Ketuk tombol Galeri.
    await tester.tap(find.text('Galeri'));
    await tester.pumpAndSettle();
    expect(find.text(AppRoutes.scanGallery), findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Scan Makanan'));
    await tester.pumpAndSettle();
    expect(find.text(AppRoutes.scan), findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Label Gizi Kemasan'));
    await tester.tap(find.text('Label Gizi Kemasan'));
    await tester.pumpAndSettle();
    expect(find.text(AppRoutes.scanLabelCamera), findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();

    // Ketuk pill 7 hari untuk toggle ke 14 hari.
    await tester.ensureVisible(find.text('7 hari'));
    await tester.tap(find.text('7 hari'));
    await tester.pump();
    expect(find.text('14 hari'), findsOneWidget);
  });

  testWidgets(
    'badge Belum ada data pada grafik tren mingguan tidak terpotong margin di layar 360dp',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final emptyTrend = List<HomeDayTotals>.generate(
        7,
        (i) => HomeDayTotals(
          date: '2026-12-0${i + 1}',
          entryCount: 0,
          energyEntryCount: 0,
          proteinEntryCount: 0,
          carbohydrateEntryCount: 0,
          fatEntryCount: 0,
        ),
      );
      final dashboard = HomeDashboardData(
        date: '2026-12-07',
        summary: emptyTrend.last,
        trend: emptyTrend,
        latestEntries: const [],
      );
      final container = ProviderContainer(
        overrides: [
          homeDashboardProvider.overrideWith((ref) async => dashboard),
        ],
      );
      addTearDown(container.dispose);
      container
          .read(authSessionProvider.notifier)
          .syncFromStorage(
            AuthSession(
              accountId: 'acc-test',
              accessToken: 'token',
              refreshToken: 'refresh',
              accessExpiresAt: DateTime.utc(2027),
              refreshExpiresAt: DateTime.utc(2027),
            ),
          );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.light,
            home: const HomeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final badgeFinder = find.text('Belum ada data');
      expect(badgeFinder, findsOneWidget);
      final badgeRect = tester.getRect(badgeFinder);
      expect(badgeRect.left, greaterThanOrEqualTo(32.0));
      expect(badgeRect.right, lessThanOrEqualTo(328.0));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('beranda menampilkan maksimal 4 catatan terbaru dan tautan ke Riwayat', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final fiveEntries = List<JournalEntry>.generate(
      5,
      (i) => JournalEntry(
        id: 'entry-$i',
        title: 'Menu Sampel ${i + 1}',
        mealType: JournalMealType.lunch,
        dateGroupLabel: 'Hari ini',
        isToday: true,
        timeLabel: '12:0$i WIB',
        portionSummary: 'Sedang · ~400 kkal',
        caloriesKcal: 400,
        carbsGrams: 45,
        fatGrams: 12,
        proteinGrams: 24,
        aiNote: 'Catatan gizi sampel.',
        photoAssetPath: '',
        consumedAt: DateTime.utc(2026, 12, 11, 5, i),
      ),
    );
    final dashboard = HomeDashboardData(
      date: '2026-12-11',
      summary: const HomeDayTotals(
        date: '2026-12-11',
        entryCount: 5,
        energyEntryCount: 5,
        proteinEntryCount: 5,
        carbohydrateEntryCount: 5,
        fatEntryCount: 5,
        energyKcal: 1600,
        carbohydrateG: 180,
        fatG: 50,
        proteinG: 90,
      ),
      trend: const [],
      latestEntries: fiveEntries,
    );
    final container = ProviderContainer(
      overrides: [
        homeDashboardProvider.overrideWith((ref) async => dashboard),
      ],
    );
    addTearDown(container.dispose);
    container
        .read(authSessionProvider.notifier)
        .syncFromStorage(
          AuthSession(
            accountId: 'acc-test',
            accessToken: 'token',
            refreshToken: 'refresh',
            accessExpiresAt: DateTime.utc(2027),
            refreshExpiresAt: DateTime.utc(2027),
          ),
        );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light,
          home: const HomeScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Catatan terbaru'), findsOneWidget);
    expect(find.text('Lihat semua'), findsOneWidget);
    expect(find.text('Menu Sampel 1'), findsOneWidget);
    expect(find.text('Menu Sampel 4'), findsOneWidget);
    expect(find.text('Menu Sampel 5'), findsNothing);
    expect(find.text('Lihat selengkapnya di Riwayat'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
