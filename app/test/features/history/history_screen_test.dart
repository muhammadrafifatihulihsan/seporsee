import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:seporsee/app/router/app_router.dart';
import 'package:seporsee/core/theme/app_theme.dart';
import 'package:seporsee/features/history/data/in_memory_history_repository.dart';
import 'package:seporsee/features/history/domain/entities/journal_entry.dart';
import 'package:seporsee/features/history/presentation/providers/history_providers.dart';
import 'package:seporsee/features/history/presentation/screens/history_screen.dart';
import 'package:seporsee/features/scan/presentation/screens/scan_estimation_result_screen.dart';

void main() {
  testWidgets('HistoryScreen renders Desain 16 timeline entries and sheets', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: AppRoutes.history,
      routes: [
        GoRoute(path: AppRoutes.history, builder: (_, _) => const HistoryScreen()),
        GoRoute(
          path: AppRoutes.scanResult,
          builder: (_, state) =>
              ScanEstimationResultScreen(journalEntry: state.extra! as JournalEntry),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          historyRepositoryProvider.overrideWithValue(InMemoryHistoryRepository()),
        ],
        child: MaterialApp.router(
          theme: AppTheme.light,
          routerConfig: router,
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Riwayat Jurnal'), findsOneWidget);
    expect(find.text('Hari ini, 5 Desember 2026'), findsOneWidget);
    expect(find.text('Nasi Ayam Goreng'), findsOneWidget);
    expect(find.text('Biskuit Gandum Oat'), findsOneWidget);
    expect(find.text('Kemarin, 4 Desember 2026'), findsOneWidget);
    expect(find.text('Tempe Goreng (2 ptg)'), findsOneWidget);

    await tester.tap(find.text('Lihat hasil analisis').first);
    await tester.pumpAndSettle();

    expect(find.text('Hasil estimasi'), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.text('Edit porsi'), findsNothing);

    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();

    expect(find.text('Hasil estimasi'), findsNothing);
  });
}
