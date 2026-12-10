import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seporsee/core/auth/auth_session.dart';
import 'package:seporsee/core/network/network_providers.dart';
import 'package:seporsee/core/theme/app_theme.dart';
import 'package:seporsee/core/widgets/seporsee_brand_mark.dart';
import 'package:seporsee/features/home/domain/entities/home_dashboard.dart';
import 'package:seporsee/features/home/presentation/providers/home_providers.dart';
import 'package:seporsee/features/home/presentation/screens/home_screen.dart';

void main() {
  Widget buildTestApp() {
    return MaterialApp(
      theme: AppTheme.light,
      home: const HomeScreen(),
    );
  }

  testWidgets('menampilkan seluruh elemen Desain 10 dan menu dapat ditekan', (
    tester,
  ) async {
    await tester.pumpWidget(buildTestApp());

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
    expect(find.text('Membuka galeri foto'), findsOneWidget);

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
}
