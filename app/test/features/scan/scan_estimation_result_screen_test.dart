import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seporsee/core/theme/app_theme.dart';
import 'package:seporsee/features/history/domain/entities/journal_entry.dart';
import 'package:seporsee/features/scan/presentation/screens/scan_estimation_result_screen.dart';

void main() {
  Widget buildTestApp() {
    return MaterialApp(
      theme: AppTheme.light,
      home: const ScanEstimationResultScreen(),
    );
  }

  testWidgets('menampilkan seluruh elemen Desain 14 dan menu dapat ditekan', (
    tester,
  ) async {
    await tester.pumpWidget(buildTestApp());

    expect(find.text('Hasil estimasi'), findsOneWidget);
    expect(find.text('Edit porsi'), findsOneWidget);
    expect(find.text('Nasi Ayam Goreng & Tumis'), findsOneWidget);
    expect(find.text('Porsi sedang (~260 g) · Digoreng'), findsOneWidget);
    expect(find.text('Energi total'), findsOneWidget);
    expect(find.byType(GridView), findsNothing);
    expect(find.text('Perkiraan 490 sampai 595 kkal'), findsOneWidget);
    expect(find.text('540 kkal'), findsOneWidget);
    expect(find.text('52 g'), findsOneWidget);
    expect(find.text('22 g'), findsOneWidget);
    expect(find.text('28 g'), findsOneWidget);
    expect(find.text('Serat pangan'), findsOneWidget);
    expect(find.text('Natrium'), findsOneWidget);
    final summary = find.text('Ringkasan');
    final advice = find.text('Saran');
    final notes = find.text('Catatan perhitungan');
    expect(tester.getTopLeft(summary).dy, lessThan(tester.getTopLeft(advice).dy));
    expect(tester.getTopLeft(advice).dy, lessThan(tester.getTopLeft(notes).dy));
    expect(find.textContaining('katalog terkurasi'), findsNothing);

    // Ketuk tombol Edit porsi dan ubah ke Porsi besar.
    await tester.tap(find.text('Edit porsi'));
    await tester.pumpAndSettle();

    expect(find.text('Edit porsi & cara olah'), findsOneWidget);
    await tester.tap(find.text('Porsi besar (~360 g)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Terapkan porsi'));
    await tester.pumpAndSettle();

    expect(find.text('Porsi besar (~360 g) · Digoreng'), findsOneWidget);
    expect(find.text('729 kkal'), findsOneWidget);

    // Tutup snackbar sebelum menekan tombol CTA.
    ScaffoldMessenger.of(
      tester.element(find.byType(Scaffold)),
    ).hideCurrentSnackBar();
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Tanya AI tentang makanan ini'));
    await tester.tap(find.text('Tanya AI tentang makanan ini'));
    await tester.pumpAndSettle();
    expect(
      find.text('Membuka Asisten AI untuk Nasi Ayam Goreng & Tumis...'),
      findsOneWidget,
    );

    ScaffoldMessenger.of(
      tester.element(find.byType(Scaffold)),
    ).hideCurrentSnackBar();
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Tambahkan ke Jurnal'));
    await tester.tap(find.text('Tambahkan ke Jurnal'));
    await tester.pumpAndSettle();
    expect(
      find.text('Nasi Ayam Goreng & Tumis ditambahkan ke Jurnal'),
      findsOneWidget,
    );
  });

  testWidgets('hasil jurnal mempertahankan angka tersimpan dan nilai yang belum tersedia', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      const MaterialApp(
        home: ScanEstimationResultScreen(
          journalEntry: JournalEntry(
            id: 'saved',
            title: 'Ayam goreng',
            mealType: JournalMealType.lunch,
            timeLabel: '12:00 WIB',
            portionSummary: 'Porsi sedang',
            caloriesKcal: 0,
            dateGroupLabel: 'Jumat',
            isToday: false,
            proteinGrams: 0,
            carbsGrams: 0,
            fatGrams: 0,
            aiNote: '',
            photoAssetPath: '',
            scanKind: 'meal',
            consumedNutrients: {'energyKcal': '214.5', 'proteinG': '19.3', 'sodiumMg': '0'},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('214,5 kkal'), findsOneWidget);
    expect(find.text('19,3 g'), findsOneWidget);
    expect(find.text('0 mg'), findsOneWidget);
    expect(find.text('Tidak tercatat'), findsNWidgets(3));
    expect(find.textContaining('Perkiraan 0'), findsNothing);
    expect(find.text('Tambahkan ke Jurnal'), findsNothing);
  });
}
