import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seporsee/core/theme/app_theme.dart';
import 'package:seporsee/features/history/data/in_memory_history_repository.dart';
import 'package:seporsee/features/history/presentation/providers/history_providers.dart';
import 'package:seporsee/features/history/presentation/screens/history_screen.dart';

void main() {
  testWidgets('HistoryScreen renders Desain 16 timeline entries and sheets', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          historyRepositoryProvider.overrideWithValue(InMemoryHistoryRepository()),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const HistoryScreen(),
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

    expect(find.text('Hasil Analisis'), findsOneWidget);
    expect(find.text('540 kkal'), findsOneWidget);

    await tester.tap(find.text('Tutup'));
    await tester.pumpAndSettle();

    expect(find.text('Hasil Analisis'), findsNothing);
  });
}
