import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:seporsee/app/router/app_router.dart';
import 'package:seporsee/core/auth/auth_session.dart';
import 'package:seporsee/core/error/app_exception.dart';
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
    expect(find.text('Pindai Foto'), findsOneWidget);
    expect(find.text('Galeri'), findsOneWidget);
    expect(find.text('Asisten Gizi AI'), findsOneWidget);
    expect(find.text('Label Gizi Kemasan'), findsNothing);
    expect(find.text('Tren energi mingguan'), findsOneWidget);
    expect(find.text('7 hari · kkal'), findsOneWidget);
    expect(find.text('Belum ada data'), findsOneWidget);
    expect(find.text('Nasi Ayam Goreng & Tumis'), findsNothing);
    expect(find.textContaining('Belum ada catatan makan.'), findsOneWidget);

    // Ketuk tombol Galeri dan Pindai Foto mengarah ke fitur pindai navbar tengah.
    await tester.tap(find.text('Galeri'));
    await tester.pumpAndSettle();
    expect(find.text(AppRoutes.scan), findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Pindai Foto'));
    await tester.pumpAndSettle();
    expect(find.text(AppRoutes.scan), findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();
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
      var dashboard = HomeDashboardData(
        date: '2026-12-07',
        summary: emptyTrend.last,
        trend: emptyTrend,
        latestEntries: const [],
      );
      var failRefresh = false;
      final container = ProviderContainer(
        retry: (_, _) => null,
        overrides: [
          homeDashboardProvider.overrideWith((ref) async {
            if (failRefresh) throw const NetworkException();
            return dashboard;
          }),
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

      final trend = [
        for (final day in emptyTrend)
          if (const ['2026-12-04', '2026-12-05', '2026-12-07'].contains(day.date))
            HomeDayTotals.fromJson({
              'date': day.date,
              'entryCount': 1,
              if (day.date != '2026-12-04') 'energyEntryCount': 1,
              'energyKcal': switch (day.date) {
                '2026-12-04' => '450',
                '2026-12-05' => '620',
                _ => '0',
              },
            })
          else
            day,
      ];
      dashboard = HomeDashboardData(
        date: dashboard.date,
        summary: trend.last,
        trend: trend,
        latestEntries: const [],
      );
      container.invalidate(homeDashboardProvider);
      final semantics = tester.ensureSemantics();
      try {
        await tester.pumpAndSettle();
        expect(find.bySemanticsLabel('2026-12-04: 450 kkal'), findsOneWidget);
        expect(find.bySemanticsLabel('2026-12-05: 620 kkal'), findsOneWidget);
        expect(find.bySemanticsLabel('2026-12-06: belum ada data energi'), findsOneWidget);
        expect(find.bySemanticsLabel('2026-12-07: 0 kkal'), findsOneWidget);

        // Ketuk titik hari bernilai non-nol dan hari bernilai nol untuk menampilkan detail total.
        await tester.ensureVisible(find.byKey(const Key('home_trend_day_3')));
        await tester.tap(find.byKey(const Key('home_trend_day_3')));
        await tester.pump();
        expect(find.byKey(const Key('home_weekly_trend_detail')), findsOneWidget);
        expect(find.text('450 kkal'), findsOneWidget);

        // Pastikan grafik tren memiliki CustomPaint aktif yang menghubungkan seluruh 7 titik.
        final chartPaint = tester.widget<CustomPaint>(
          find.descendant(
            of: find.byKey(const Key('home_weekly_trend_chart')),
            matching: find.byType(CustomPaint),
          ),
        );
        expect(chartPaint.painter, isNotNull);

        // Ketuk hari tanpa data, lalu hari dengan angka nol yang terukur.
        final chartRect = tester.getRect(find.byKey(const Key('home_weekly_trend_chart')));
        await tester.tapAt(
          Offset(chartRect.left + chartRect.width * (5.5 / 7), chartRect.center.dy),
        );
        await tester.pump();
        expect(find.text('Energi belum tersedia'), findsOneWidget);
        expect(find.text('Belum ada catatan makan'), findsOneWidget);
        await tester.tap(find.byKey(const Key('home_trend_day_6')));
        await tester.pump();
        expect(find.text('0 kkal'), findsOneWidget);

        failRefresh = true;
        container.invalidate(homeDashboardProvider);
        await tester.pumpAndSettle();
        expect(find.text('Gagal memuat ringkasan beranda'), findsOneWidget);
        expect(find.text('Nasi Ayam Goreng & Tumis'), findsNothing);
        expect(find.text('Belum ada data'), findsNothing);
      } finally {
        semantics.dispose();
      }
    },
  );

  testWidgets('beranda menampilkan maksimal 4 catatan terbaru dan tautan ke Riwayat', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final router = GoRouter(
      initialLocation: AppRoutes.home,
      routes: [
        GoRoute(path: AppRoutes.home, builder: (_, _) => const HomeScreen()),
        GoRoute(
          path: AppRoutes.scanResult,
          builder: (_, state) => Scaffold(
            body: Text('Detail ${(state.extra! as JournalEntry).id}'),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);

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
        child: MaterialApp.router(
          theme: AppTheme.light,
          routerConfig: router,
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
    await tester.ensureVisible(find.text('Menu Sampel 1'));
    await tester.tap(find.text('Menu Sampel 1'));
    await tester.pumpAndSettle();
    expect(find.text('Detail entry-0'), findsOneWidget);
  });
}
