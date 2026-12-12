import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seporsee/core/theme/app_theme.dart';
import 'package:seporsee/features/history/domain/entities/journal_entry.dart';
import 'package:seporsee/features/scan/presentation/screens/scan_estimation_result_screen.dart';

void main() {
  Finder filledCarbDots() => find.descendant(
    of: find.byType(GridView).first,
    matching: find.byWidgetPredicate(
      (widget) =>
          widget is DecoratedBox &&
          widget.decoration is BoxDecoration &&
          (widget.decoration as BoxDecoration).color == const Color(0xFFD97706),
    ),
  );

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
    expect(find.text('Energi & makro'), findsOneWidget);
    expect(find.byType(GridView), findsNWidgets(3));
    expect(filledCarbDots(), findsNWidgets(13));
    expect(find.text('490–595 kkal'), findsOneWidget);
    expect(find.text('~540'), findsOneWidget);
    expect(find.text('~52 g'), findsOneWidget);
    expect(find.text('~22 g'), findsOneWidget);
    expect(find.text('~28 g'), findsOneWidget);
    expect(find.text('Serat pangan'), findsOneWidget);
    expect(find.text('Natrium'), findsOneWidget);
    expect(find.text('Karbo\n51%'), findsOneWidget);
    expect(find.text('Skala 0–6 g'), findsOneWidget);
    expect(find.text('Skala 0–600 mg'), findsOneWidget);
    expect(find.text('Posisi energi dalam rentang'), findsOneWidget);
    expect(find.text('Ringkasan'), findsOneWidget);
    expect(find.text('Saran'), findsOneWidget);
    expect(find.text('Catatan perhitungan'), findsOneWidget);

    // Ketuk tombol Edit porsi dan ubah ke Porsi besar.
    await tester.tap(find.text('Edit porsi'));
    await tester.pumpAndSettle();

    expect(find.text('Edit porsi & cara olah'), findsOneWidget);
    await tester.tap(find.text('Porsi besar (~360 g)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Terapkan porsi'));
    await tester.pumpAndSettle();

    expect(find.text('Porsi besar (~360 g) · Digoreng'), findsOneWidget);
    expect(find.text('~729'), findsOneWidget);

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
    expect(find.text('~214,5'), findsOneWidget);
    expect(find.text('~19,3 g'), findsOneWidget);
    expect(find.text('~0 mg', findRichText: true), findsOneWidget);
    expect(find.text('-', findRichText: true), findsNWidgets(3));
    expect(find.text('Belum tersedia'), findsOneWidget);
    expect(find.text('Rentang belum tersedia'), findsOneWidget);
    expect(filledCarbDots(), findsNothing);
    expect(find.text('Tambahkan ke Jurnal'), findsNothing);
  });
}
