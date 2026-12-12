import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seporsee/core/theme/app_theme.dart';
import 'package:seporsee/features/history/domain/entities/journal_entry.dart';
import 'package:seporsee/features/scan/presentation/screens/scan_estimation_result_screen.dart';
import 'package:seporsee/features/scan/presentation/widgets/scan_result_insight.dart';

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
    expect(find.text('Karbo 51%'), findsOneWidget);
    expect(find.text('Protein 27%'), findsOneWidget);
    expect(find.text('Lemak 22%'), findsOneWidget);
    expect(find.text('Serat cukup'), findsOneWidget);
    expect(find.text('Natrium sedang'), findsOneWidget);

    final hero = find.byKey(const Key('scan_result_energy_hero'));
    final summary = find.byKey(const Key('scan_result_summary_spotlight'));
    final advice = find.byKey(const Key('scan_result_advice_card'));
    final notes = find.byKey(const Key('scan_result_calculation_note'));
    expect(hero, findsOneWidget);
    expect(summary, findsOneWidget);
    expect(advice, findsOneWidget);
    expect(notes, findsOneWidget);
    expect(tester.getTopLeft(hero).dy, lessThan(tester.getTopLeft(summary).dy));
    expect(tester.getTopLeft(summary).dy, lessThan(tester.getTopLeft(advice).dy));
    expect(tester.getTopLeft(advice).dy, lessThan(tester.getTopLeft(notes).dy));
    expect(find.text('Ringkasan'), findsOneWidget);
    expect(find.text('Saran'), findsOneWidget);
    expect(find.text('Catatan perhitungan'), findsOneWidget);
    expect(find.textContaining('katalog terkurasi'), findsNothing);

    // Target sentuh tombol Edit porsi memenuhi batas minimal 44 dp.
    final editButtonSize = tester.getSize(
      find.ancestor(of: find.text('Edit porsi'), matching: find.byType(OutlinedButton)),
    );
    expect(editButtonSize.height, greaterThanOrEqualTo(44));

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
    // Rasio makro tidak boleh ditampilkan jika ada nilai makro yang belum tercatat.
    expect(find.textContaining('Karbo '), findsNothing);
    expect(find.text('Tambahkan ke Jurnal'), findsNothing);
  });

  testWidgets('layar tetap rapi tanpa overflow pada lebar 360 dp dan skala teks besar', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(360, 800),
          textScaler: TextScaler.linear(1.4),
        ),
        child: MaterialApp(
          theme: AppTheme.light,
          home: const ScanEstimationResultScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Energi total'), findsOneWidget);
    expect(find.text('540 kkal'), findsOneWidget);
    expect(find.text('Ringkasan'), findsOneWidget);
    expect(find.text('Saran'), findsOneWidget);
    expect(find.text('Catatan perhitungan'), findsOneWidget);
  });

  testWidgets('catatan perhitungan menampilkan peringatan alergen secara terpisah', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(
          body: Padding(
            padding: EdgeInsets.all(16),
            child: ScanResultInsight.calculation(
              'Berat porsi diperkirakan sekitar 260 g.',
              detail: 'Bahan yang perlu dicek jika kamu memiliki alergi: Kacang, Telur.',
            ),
          ),
        ),
      ),
    );

    expect(find.text('Catatan perhitungan'), findsOneWidget);
    expect(find.text('Berat porsi diperkirakan sekitar 260 g.'), findsOneWidget);
    expect(
      find.text('Bahan yang perlu dicek jika kamu memiliki alergi: Kacang, Telur.'),
      findsOneWidget,
    );
  });
}
